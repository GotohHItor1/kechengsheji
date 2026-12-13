package com.tangyi.service;

import com.tangyi.constant.RedisKey;
import com.tangyi.domain.MapperUser;
import com.tangyi.domain.UserAuthority;
import com.tangyi.mapper.UserAuthorityMapper;
import com.tangyi.mapper.UserMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;


/**
 * 用户权限服务层
 * Created by GotohHItor1 on 2026/12/13.
 */

@Service
@Transactional(readOnly = true)
public class UserAuthorityService {

    private static Logger logger = LoggerFactory.getLogger(UserAuthorityService.class);

    @Autowired
    UserAuthorityMapper userAuthorityMapper;

    @Autowired
    UserMapper userMapper;

    @Autowired
    CacheService cacheService;

    public List<UserAuthority> getUserAuthorityList() {
        return userAuthorityMapper.findAll();
    }

    public UserAuthority getUserAuthority(String id) {
        return userAuthorityMapper.findById(id);
    }

    @Transactional(readOnly = false)
    public Integer saveUserAuthority(String userId, List<UserAuthority> userAuthority) {
        //先删除，再新增
        userAuthorityMapper.deleteByUserId(userId);
        int count = 0;
        for(UserAuthority authority : userAuthority) {
            UserAuthority result = userAuthorityMapper.findByUserIdAndAuthorityId(authority);
            if(result == null) {
                authority.setUserId(userId);
                count += userAuthorityMapper.insert(authority);
            }
        }
        cacheService.del(RedisKey.USER_AUTHORITY_ID + userId);
        // 权限变了必须把“带角色信息的用户缓存”一起清掉，
        // 否则用户退出重新登录时仍会读到旧角色（USER_NAME_ 缓存里带着 authorities）。
        clearUserCache(userId);
        return count;
    }

    @Transactional(readOnly = false)
    public void deleteUserAuthority(Long id) {
        userAuthorityMapper.delete(id);
        cacheService.del(RedisKey.USER_AUTHORITY_ID + id);
    }

    /**
     * 清理用户缓存：USER_NAME_<username> 里携带了角色列表，权限变更后必须失效。
     */
    private void clearUserCache(String userId) {
        try {
            MapperUser user = userMapper.findById(userId);
            if (user != null && user.getUsername() != null) {
                cacheService.del(RedisKey.USER_NAME + user.getUsername());
            }
        } catch (Exception e) {
            logger.warn("清理用户权限缓存失败: {}", e.getMessage());
        }
        cacheService.del(RedisKey.USER_ID + userId);
    }


    /**
     * 根据用户id获取权限
     * @param userId
     * @return
     */
    public List<UserAuthority> findByUserId(String userId) {
        List<UserAuthority> userAuthorities = (List<UserAuthority>) cacheService.get(RedisKey.USER_AUTHORITY_ID + userId);
        if(userAuthorities == null) {
            userAuthorities = userAuthorityMapper.findByUserId(userId);
            cacheService.set(RedisKey.USER_AUTHORITY_ID + userId, userAuthorities);
        }
        return userAuthorities;
    }
}
