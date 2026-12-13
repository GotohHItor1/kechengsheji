package com.tangyi.config;

import com.tangyi.service.CacheService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.data.redis.connection.jedis.JedisConnectionFactory;
import redis.clients.jedis.Jedis;

/**
 * redis配置
 * Created by GotohHItor1 on 2026/12/13.
 */
@Configuration
public class RedisConfig {

    private static final Logger logger = LoggerFactory.getLogger(RedisConfig.class);

    /** Redis 连接/读取超时（毫秒）。必须短于网关的 Hystrix 超时，否则一次连接失败就会把请求拖成 500。 */
    private static final int REDIS_TIMEOUT_MILLIS = 1000;

    @Value("${spring.redis.host:127.0.0.1}")
    private String host;

    @Value("${spring.redis.port:6379}")
    private int port;

    @Value("${spring.redis.password:}")
    private String password;

    @Bean
    JedisConnectionFactory jedisConnectionFactory() {
        JedisConnectionFactory factory = new JedisConnectionFactory();
        factory.setHostName(host);
        factory.setPort(port);
        factory.setTimeout(REDIS_TIMEOUT_MILLIS);
        if (hasPassword()) {
            factory.setPassword(password.trim());
        }
        return factory;
    }

    @Bean
    public CacheService generateRedisService(){
        CacheService cacheService = new CacheService();
        cacheService.setConnectionFactory(jedisConnectionFactory());

        // 启动时先探测一次：连不上就立刻停用缓存，
        // 保证启动后的第一个请求也不会卡在 Redis 连接超时上。
        if (!probeRedis()) {
            cacheService.disableCache("启动时探测 Redis 失败（" + host + ":" + port + "）");
        }
        return cacheService;
    }

    private boolean hasPassword() {
        return password != null && password.trim().length() > 0;
    }

    /**
     * 探测 Redis 是否可用，并把结果写进启动日志，避免等到登录时才发现连不上。
     */
    private boolean probeRedis() {
        logger.info("Redis 配置：host={}, port={}, password={}", host, port, hasPassword() ? "已配置" : "未配置");

        Jedis jedis = null;
        try {
            jedis = new Jedis(host, port, REDIS_TIMEOUT_MILLIS);
            if (hasPassword()) {
                jedis.auth(password.trim());
            }
            String pong = jedis.ping();
            logger.info("Redis 连接正常：{}:{}（{}）", host, port, pong);
            return true;
        } catch (Exception e) {
            logger.warn("Redis 连接失败（{}:{}）：{}。缓存将自动降级为直连数据库，不影响登录与业务功能。",
                    host, port, e.getMessage());
            return false;
        } finally {
            if (jedis != null) {
                try {
                    jedis.close();
                } catch (Exception ignored) {
                    // 关闭失败无需处理
                }
            }
        }
    }
}
