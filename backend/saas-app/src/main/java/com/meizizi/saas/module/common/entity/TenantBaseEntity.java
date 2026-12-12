package com.meizizi.saas.module.common.entity;

import com.baomidou.mybatisplus.annotation.FieldFill;
import com.baomidou.mybatisplus.annotation.TableField;

public abstract class TenantBaseEntity extends BaseEntity {

    @TableField(fill = FieldFill.INSERT)
    private Long tenantId;

    /** 门店ID，0=总部/全域 */
    @TableField(fill = FieldFill.INSERT)
    private Long storeId;

    public Long getTenantId() {
        return tenantId;
    }

    public void setTenantId(Long tenantId) {
        this.tenantId = tenantId;
    }

    public Long getStoreId() {
        return storeId;
    }

    public void setStoreId(Long storeId) {
        this.storeId = storeId;
    }
}
