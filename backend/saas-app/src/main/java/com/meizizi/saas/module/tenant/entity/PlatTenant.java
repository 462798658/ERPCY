package com.meizizi.saas.module.tenant.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.meizizi.saas.module.common.entity.BaseEntity;

import java.time.LocalDateTime;

@TableName("plat_tenant")
public class PlatTenant extends BaseEntity {

    private String code;
    private String name;
    private Integer status;
    private LocalDateTime expireAt;

    public String getCode() {
        return code;
    }

    public void setCode(String code) {
        this.code = code;
    }

    public String getName() {
        return name;
    }

    public void setName(String name) {
        this.name = name;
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
