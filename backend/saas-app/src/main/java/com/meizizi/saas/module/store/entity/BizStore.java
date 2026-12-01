package com.meizizi.saas.module.store.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.meizizi.saas.module.common.entity.TenantBaseEntity;

import java.time.LocalTime;

@TableName("biz_store")
public class BizStore extends TenantBaseEntity {

    private String storeCode;
    private String name;
    private String address;
    private String phone;
    private LocalTime openTime;
    private LocalTime closeTime;
    private String businessDays;
    private Integer status;

    public String getStoreCode() {
        return storeCode;
    }

    public void setStoreCode(String storeCode) {
        this.storeCode = storeCode;
    }

    public String getName() {
        return name;
    }

    public void setName(String name) {
        this.name = name;
    }

    public String getAddress() {
        return address;
    }

    public void setAddress(String address) {
        this.address = address;
    }

    public String getPhone() {
        return phone;
    }

    public void setPhone(String phone) {
        this.phone = phone;
    }

    public Integer getStatus() {
        return status;
    }

    public void setStatus(Integer status) {
        this.status = status;
    }

    public LocalTime getOpenTime() {
        return openTime;
    }

    public void setOpenTime(LocalTime openTime) {
        this.openTime = openTime;
    }

    public LocalTime getCloseTime() {
        return closeTime;
    }

    public void setCloseTime(LocalTime closeTime) {
        this.closeTime = closeTime;
    }

    public String getBusinessDays() {
        return businessDays;
    }

    public void setBusinessDays(String businessDays) {
        this.businessDays = businessDays;
    }
}
