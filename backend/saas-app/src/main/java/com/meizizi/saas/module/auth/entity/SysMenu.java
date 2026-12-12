package com.meizizi.saas.module.auth.entity;

import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableName;
import com.meizizi.saas.module.common.entity.BaseEntity;

@TableName("emp_permission")
public class SysMenu extends BaseEntity {

    private Long parentId;

    @TableField("perm_name")
    private String name;

    /** 权限类型：1目录 2菜单 3按钮 4接口 */
    @TableField("perm_type")
    private Integer type;

    private String path;

    @TableField("perm_code")
    private String permission;

    private String icon;

    @TableField("sort_no")
    private Integer sort;

    private Integer status;

    public Long getParentId() {
        return parentId;
    }

    public void setParentId(Long parentId) {
        this.parentId = parentId;
    }

    public String getName() {
        return name;
    }

    public void setName(String name) {
        this.name = name;
    }

    public Integer getType() {
        return type;
    }

    public void setType(Integer type) {
        this.type = type;
    }

    public String getPath() {
        return path;
    }

    public void setPath(String path) {
        this.path = path;
    }

    public String getPermission() {
        return permission;
    }

    public void setPermission(String permission) {
        this.permission = permission;
    }

    public String getIcon() {
        return icon;
    }

    public void setIcon(String icon) {
        this.icon = icon;
    }

    public Integer getSort() {
        return sort;
    }

    public void setSort(Integer sort) {
        this.sort = sort;
    }

    public Integer getStatus() {
        return status;
    }

    public void setStatus(Integer status) {
        this.status = status;
    }
}
