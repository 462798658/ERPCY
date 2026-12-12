package com.meizizi.saas.module.tenant.entity;

import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableName;
import com.meizizi.saas.module.common.entity.BaseEntity;

import java.time.LocalDateTime;

@TableName("sys_tenant")
public class PlatTenant extends BaseEntity {

    @TableField("tenant_no")
    private String tenantNo;

    @TableField("tenant_name")
    private String tenantName;

    private Integer status;
    private LocalDateTime expireAt;

    public String getTenantNo() {
        return tenantNo;
    }

    public void setTenantNo(String tenantNo) {
        this.tenantNo = tenantNo;
    }

    public String getTenantName() {
        return tenantName;
    }

    public void setTenantName(String tenantName) {
        this.tenantName = tenantName;
    }

    public Integer getStatus() {
        return status;
    }

    public void setStatus(Integer status) {
        this.status = status;
    }

    public LocalDateTime getExpireAt() {
        return expireAt;
    }

    public void setExpireAt(LocalDateTime expireAt) {
        this.expireAt = expireAt;
    }
}
