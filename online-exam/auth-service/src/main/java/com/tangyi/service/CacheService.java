package com.tangyi.service;

import com.tangyi.utils.SerializeUtils;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.dao.DataAccessException;
import org.springframework.data.redis.connection.RedisConnection;
import org.springframework.data.redis.core.RedisCallback;
import org.springframework.data.redis.core.RedisTemplate;

import java.io.Serializable;
import java.util.Collections;
import java.util.HashSet;
import java.util.Set;

/**
 * Created by GotohHItor1 on 2026/12/13.
 *
 * 缓存服务。Redis 只是加速层：连接不上时不能把整个业务打挂，
 * 因此这里对每一次 Redis 操作做了兜底——失败就当作缓存未命中，
 * 并在接下来的一段时间内直接跳过 Redis，避免每个请求都卡在连接超时上。
 */
public class CacheService extends RedisTemplate<Serializable,Serializable> {

    private static final Logger logger = LoggerFactory.getLogger(CacheService.class);

    /** Redis 不可用时，暂停使用缓存的时长（毫秒） */
    private static final long UNAVAILABLE_COOLDOWN = 30 * 1000L;

    private volatile long unavailableUntil = 0L;
    private volatile boolean failureLogged = false;
    private volatile boolean recoveredLogged = false;

    private boolean skipCache() {
        return System.currentTimeMillis() < unavailableUntil;
    }

    private void markUnavailable(String operation, Exception e) {
        unavailableUntil = System.currentTimeMillis() + UNAVAILABLE_COOLDOWN;
        if (!failureLogged) {
            failureLogged = true;
            recoveredLogged = false;
            logger.warn("Redis 不可用，{} 秒内跳过缓存直接读数据库（操作：{}，原因：{}）",
                    UNAVAILABLE_COOLDOWN / 1000, operation, rootMessage(e));
        }
    }

    private void markAvailable() {
        if (failureLogged) {
            failureLogged = false;
            if (!recoveredLogged) {
                recoveredLogged = true;
                logger.info("Redis 已恢复，重新启用缓存。");
            }
        }
    }

    /**
     * 供启动探测使用：探测到 Redis 连不上时直接把缓存关掉一段时间，
     * 这样启动后的第一个请求也不会再去等 Redis 连接超时。
     */
    public void disableCache(String reason) {
        unavailableUntil = System.currentTimeMillis() + UNAVAILABLE_COOLDOWN;
        if (!failureLogged) {
            failureLogged = true;
            recoveredLogged = false;
            logger.warn("缓存已临时停用（{} 秒）：{}", UNAVAILABLE_COOLDOWN / 1000, reason);
        }
    }

    private static String rootMessage(Throwable e) {
        Throwable t = e;
        while (t.getCause() != null) {
            t = t.getCause();
        }
        return t.getClass().getSimpleName() + ": " + t.getMessage();
    }

    /**
     * 设值进缓存，存入redis前先将keys和value序列化
     * @param keys
     * @param value
     */
    public void set(final String keys, final Object value) {

        if (skipCache()) {
            return;
        }

        try {
            this.execute(new RedisCallback<Object>() {

                @Override
                public Object doInRedis(RedisConnection connection) throws DataAccessException {
                    connection.set(CacheService.this.getStringSerializer().serialize(keys), SerializeUtils.serialize(value));
                    return null;
                }
            });
            markAvailable();
        } catch (Exception e) {
            markUnavailable("set", e);
        }

    }


    /**
     * 从缓存重获取内容
     * @param key
     * @return
     */
    public Object get(final String key) {

        if (skipCache()) {
            return null;
        }

        try {
            Object value = this.execute(new RedisCallback<Object>() {

                @Override
                public Object doInRedis(RedisConnection connection) throws DataAccessException {

                    byte[] keySer = CacheService.this.getStringSerializer().serialize(key);

                    if (connection.exists(keySer)) {
                        byte[] value = connection.get(keySer);
                        return SerializeUtils.unserialize(value);
                    } else {
                        return null;
                    }

                }
            });
            markAvailable();
            return value;
        } catch (Exception e) {
            markUnavailable("get", e);
            return null;
        }

    }

    /**
     * 根据key删除value
     * @param key
     */
    public void del(final String key) {
        if (skipCache()) {
            return;
        }
        try {
            this.execute(new RedisCallback<Object>() {
                @Override
                public Object doInRedis(RedisConnection connection) throws DataAccessException {
                    connection.del(CacheService.this.getStringSerializer().serialize(key));
                    return null;
                }
            });
            markAvailable();
        } catch (Exception e) {
            markUnavailable("del", e);
        }
    };


    public Object expire(final String key, final Object value, final long timeout) {

        if (skipCache()) {
            return null;
        }

        try {
            Object result = this.execute(new RedisCallback<Object>() {
                @Override
                public Object doInRedis(RedisConnection redisConnection) throws DataAccessException {
                    redisConnection.pSetEx(CacheService.this.getStringSerializer().serialize(key), timeout, SerializeUtils.serialize(value));
                    return true;
                }
            });
            markAvailable();
            return result;
        } catch (Exception e) {
            markUnavailable("expire", e);
            return null;
        }

    }


    /**
     * 清理缓存
     */
    public void flushAll() {
        if (skipCache()) {
            return;
        }
        try {
            this.execute(new RedisCallback<Object>() {
                @Override
                public Object doInRedis(RedisConnection connection) throws DataAccessException {
                    connection.flushAll();
                    return null;
                }
            });
            markAvailable();
        } catch (Exception e) {
            markUnavailable("flushAll", e);
        }
    }


    /**
     * 获缓存里的所有key
     * @param pattern
     * @return
     */
    public Set<String> keys(final String pattern) {

        if (skipCache()) {
            return Collections.emptySet();
        }

        try {
            Set<String> keys = (Set<String>) this.execute(new RedisCallback<Object>() {
                @Override
                public Set<String> doInRedis(RedisConnection connection) throws DataAccessException {
                    Set<byte[]> set = connection.keys(CacheService.this.getStringSerializer().serialize(pattern));
                    Set<String> rtn = new HashSet<String>();
                    for (byte[] b : set) {
                        rtn.add(new String(b));
                    }
                    return rtn;
                }
            });
            markAvailable();
            return keys == null ? Collections.<String>emptySet() : keys;
        } catch (Exception e) {
            markUnavailable("keys", e);
            return Collections.emptySet();
        }
    }
}
