package com.meizizi.saas.module.auth.entity;

import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableName;
import com.meizizi.saas.module.common.entity.TenantBaseEntity;

@TableName("emp_role")
public class SysRole extends TenantBaseEntity {

    @TableField("role_code")
    private String code;

    @TableField("role_name")
    private String name;

    /** 数据范围：1全部 2本区域 3本门店 4本人 */
    private Integer dataScope;

    @TableField("is_system")
    private Integer builtIn;

    private Integer status;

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

    public Integer getDataScope() {
        return dataScope;
    }

    public void setDataScope(Integer dataScope) {
        this.dataScope = dataScope;
    }

    public Integer getBuiltIn() {
        return builtIn;
    }

    public void setBuiltIn(Integer builtIn) {
        this.builtIn = builtIn;
    }

    public Integer getStatus() {
        return status;
    }

    public void setStatus(Integer status) {
        this.status = status;
    }
}
