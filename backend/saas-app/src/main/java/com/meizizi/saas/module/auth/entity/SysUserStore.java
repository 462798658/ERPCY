package com.meizizi.saas.module.auth.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.meizizi.saas.module.common.entity.TenantBaseEntity;

/**
 * 用户门店数据范围，对应 emp_user_store；store_id 即授权门店ID。
 */
@TableName("emp_user_store")
public class SysUserStore extends TenantBaseEntity {

    private Long userId;
    private Integer isDefault;

    public Long getUserId() {
        return userId;
    }

    public void setUserId(Long userId) {
        this.userId = userId;
    }

    public Integer getIsDefault() {
        return isDefault;
    }

    public void setIsDefault(Integer isDefault) {
        this.isDefault = isDefault;
    }
}
