package com.meizizi.saas.module.basic.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.meizizi.saas.module.common.entity.TenantBaseEntity;

import java.math.BigDecimal;

@TableName("dish_info")
public class DishInfo extends TenantBaseEntity {

    private String dishNo;
    private String dishName;
    private Long categoryId;
    private Long financeCategoryId;
    private Long unitId;
    private Integer ownerType;
    private Long sourceDishId;
    private Integer dishType;
    private Integer priceMode;
    private BigDecimal salePrice;
    private BigDecimal memberPrice;
    private BigDecimal costPrice;
    private Long packageId;
    private String imageUrl;
    private String description;
    private Integer isWeigh;
    private Integer isSellOut;
    private Integer isAllowDiscount;
    private Integer sortNo;
    private Integer status;
    private Integer auditStatus;
    private String remark;

    public String getDishNo() {
        return dishNo;
    }

    public void setDishNo(String dishNo) {
        this.dishNo = dishNo;
    }

    public String getDishName() {
        return dishName;
    }

    public void setDishName(String dishName) {
        this.dishName = dishName;
    }

    public Long getCategoryId() {
        return categoryId;
    }

    public void setCategoryId(Long categoryId) {
        this.categoryId = categoryId;
    }

    public Long getFinanceCategoryId() {
        return financeCategoryId;
    }

    public void setFinanceCategoryId(Long financeCategoryId) {
        this.financeCategoryId = financeCategoryId;
    }

    public Long getUnitId() {
        return unitId;
    }

    public void setUnitId(Long unitId) {
        this.unitId = unitId;
    }

    public Integer getOwnerType() {
        return ownerType;
    }

    public void setOwnerType(Integer ownerType) {
        this.ownerType = ownerType;
    }

    public Long getSourceDishId() {
        return sourceDishId;
    }

    public void setSourceDishId(Long sourceDishId) {
        this.sourceDishId = sourceDishId;
    }

    public Integer getDishType() {
        return dishType;
    }

    public void setDishType(Integer dishType) {
        this.dishType = dishType;
    }

    public Integer getPriceMode() {
        return priceMode;
    }

    public void setPriceMode(Integer priceMode) {
        this.priceMode = priceMode;
    }

    public BigDecimal getSalePrice() {
        return salePrice;
    }

    public void setSalePrice(BigDecimal salePrice) {
        this.salePrice = salePrice;
    }

    public BigDecimal getMemberPrice() {
        return memberPrice;
    }

    public void setMemberPrice(BigDecimal memberPrice) {
        this.memberPrice = memberPrice;
    }

    public BigDecimal getCostPrice() {
        return costPrice;
    }

    public void setCostPrice(BigDecimal costPrice) {
        this.costPrice = costPrice;
    }

    public Long getPackageId() {
        return packageId;
    }

    public void setPackageId(Long packageId) {
        this.packageId = packageId;
    }

    public String getImageUrl() {
        return imageUrl;
    }

    public void setImageUrl(String imageUrl) {
        this.imageUrl = imageUrl;
    }

    public String getDescription() {
        return description;
    }

    public void setDescription(String description) {
        this.description = description;
    }

    public Integer getIsWeigh() {
        return isWeigh;
    }

    public void setIsWeigh(Integer isWeigh) {
        this.isWeigh = isWeigh;
    }

    public Integer getIsSellOut() {
        return isSellOut;
    }

    public void setIsSellOut(Integer isSellOut) {
        this.isSellOut = isSellOut;
    }

    public Integer getIsAllowDiscount() {
        return isAllowDiscount;
    }

    public void setIsAllowDiscount(Integer isAllowDiscount) {
        this.isAllowDiscount = isAllowDiscount;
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

    public Integer getAuditStatus() {
        return auditStatus;
    }

    public void setAuditStatus(Integer auditStatus) {
        this.auditStatus = auditStatus;
    }

    public String getRemark() {
        return remark;
    }

    public void setRemark(String remark) {
        this.remark = remark;
    }
}
