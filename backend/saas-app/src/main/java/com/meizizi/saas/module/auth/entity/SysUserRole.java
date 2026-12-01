package com.meizizi.saas.module.auth.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.meizizi.saas.module.common.entity.TenantBaseEntity;

@TableName("sys_user_role")
public class SysUserRole extends TenantBaseEntity {

    private Long userId;
    private Long roleId;

    public Long getUserId() {
        return userId;
    }

    public void setUserId(Long userId) {
        this.userId = userId;
    }

    public Long getRoleId() {
        return roleId;
    }

    public void setRoleId(Long roleId) {
        this.roleId = roleId;
    }
}
