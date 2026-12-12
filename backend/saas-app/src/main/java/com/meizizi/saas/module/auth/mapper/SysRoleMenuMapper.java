package com.meizizi.saas.module.auth.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.meizizi.saas.module.auth.entity.SysRoleMenu;
import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

@Mapper
public interface SysRoleMenuMapper extends BaseMapper<SysRoleMenu> {

    /**
     * 物理删除角色菜单关系，便于重新分配权限。
     */
    @Delete("DELETE FROM emp_role_permission WHERE role_id = #{roleId}")
    int deleteByRoleId(@Param("roleId") Long roleId);
}
