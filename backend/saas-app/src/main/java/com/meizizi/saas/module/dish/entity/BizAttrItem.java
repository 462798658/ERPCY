package com.meizizi.saas.module.dish.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.meizizi.saas.module.common.entity.TenantBaseEntity;

import java.math.BigDecimal;

@TableName("biz_attr_item")
public class BizAttrItem extends TenantBaseEntity {

    private Long groupId;
    private String name;
    private BigDecimal priceDelta;
    private Integer defaultFlag;
    private Integer sortNo;
    private Integer status;

    public Long getGroupId() {
        return groupId;
    }

    public void setGroupId(Long groupId) {
        this.groupId = groupId;
    }

    public String getName() {
        return name;
    }

    public void setName(String name) {
        this.name = name;
    }

    public BigDecimal getPriceDelta() {
        return priceDelta;
    }

    public void setPriceDelta(BigDecimal priceDelta) {
        this.priceDelta = priceDelta;
    }

    public Integer getDefaultFlag() {
        return defaultFlag;
    }

    public void setDefaultFlag(Integer defaultFlag) {
        this.defaultFlag = defaultFlag;
    }

    public Integer getSortNo() {
        return sortNo;
    }

    public void setSortNo(Integer sortNo) {
        this.sortNo = sortNo;
    }

    public Integer getStatus() {
        return status;
    }

    public void setStatus(Integer status) {
        this.status = status;
    }
}
