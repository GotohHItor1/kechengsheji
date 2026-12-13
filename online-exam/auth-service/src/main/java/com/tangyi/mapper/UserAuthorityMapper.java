package com.tangyi.mapper;

import com.tangyi.domain.UserAuthority;
import org.apache.ibatis.annotations.*;

import java.util.List;

/**
 * Created by GotohHItor1 on 2026/12/13.
 */
@Mapper
public interface UserAuthorityMapper {
    @Select("SELECT * FROM USER_AUTHORITY WHERE USER_ID=#{userId}")
    List<UserAuthority> findByUserId(@Param("userId") String userId);

    @Select("SELECT * FROM USER_AUTHORITY WHERE AUTHORITY_ID=#{authorityId}")
    List<UserAuthority> findByAuthorityId(@Param("authorityId") String authorityId);

    @Select("SELECT * FROM USER_AUTHORITY WHERE USER_ID=#{userId} AND AUTHORITY_ID=#{authorityId}")
    UserAuthority findByUserIdAndAuthorityId(UserAuthority userAuthority);

    @Insert("INSERT INTO USER_AUTHORITY(USER_ID, AUTHORITY_ID) VALUES (#{userId}, #{authorityId})")
    int insert(UserAuthority userAuthority);


    @Delete("DELETE FROM USER_AUTHORITY WHERE ID=#{id}")
    void delete(@Param("id") Long id);

    @Delete("DELETE FROM USER_AUTHORITY WHERE USER_ID=#{userId}")
    void deleteByUserId(@Param("userId") String userId);

    @Delete("DELETE FROM USER_AUTHORITY WHERE USER_ID=#{userId} AND AUTHORITY_ID=#{authorityId}")
    void deleteByUserIdAndAuthorityId(UserAuthority userAuthority);

    @Select("SELECT * FROM USER_AUTHORITY")
    List<UserAuthority> findAll();

    @Select("SELECT * FROM USER_AUTHORITY WHERE ID=#{id}")
    UserAuthority findById(@Param("id") String id);
}
