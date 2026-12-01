package com.meizizi.saas.module.auth.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.meizizi.saas.module.auth.entity.SysUserRole;
import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

@Mapper
public interface SysUserRoleMapper extends BaseMapper<SysUserRole> {

    /**
     * 物理删除用户角色关系，避免逻辑删除后重新分配时唯一键冲突。
     */
    @Delete("DELETE FROM sys_user_role WHERE user_id = #{userId}")
    int deleteByUserId(@Param("userId") Long userId);
}
