package com.meizizi.saas.module.auth.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.meizizi.saas.module.common.entity.TenantBaseEntity;

@TableName("sys_login_log")
public class SysLoginLog extends TenantBaseEntity {

    private Long userId;
    private String username;
    private String ip;
    private Integer status;
    private String message;

    public Long getUserId() {
        return userId;
    }

    public void setUserId(Long userId) {
        this.userId = userId;
    }

    public String getUsername() {
        return username;
    }

    public void setUsername(String username) {
        this.username = username;
    }

    public String getIp() {
        return ip;
    }

    public void setIp(String ip) {
        this.ip = ip;
    }

    public Integer getStatus() {
        return status;
    }

    public void setStatus(Integer status) {
        this.status = status;
    }

    public String getMessage() {
        return message;
    }

    public void setMessage(String message) {
        this.message = message;
    }
}
