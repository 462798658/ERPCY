package com.meizizi.saas.module.basic.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.meizizi.saas.module.common.entity.TenantBaseEntity;

import java.math.BigDecimal;

@TableName("tbl_table")
public class TblTable extends TenantBaseEntity {

    private Long areaId;
    private String tableNo;
    private String tableName;
    private Integer tableType;
    private Integer seatCount;
    private BigDecimal minConsumeAmount;
    private BigDecimal serviceFeeRate;
    private String qrCode;
    private Long currentSessionId;
    private Integer tableStatus;
    private Integer isTempTable;
    private Integer sortNo;
    private Integer status;
    private String remark;

    public Long getAreaId() {
        return areaId;
    }

    public void setAreaId(Long areaId) {
        this.areaId = areaId;
    }

    public String getTableNo() {
        return tableNo;
    }

    public void setTableNo(String tableNo) {
        this.tableNo = tableNo;
    }

    public String getTableName() {
        return tableName;
    }

    public void setTableName(String tableName) {
        this.tableName = tableName;
    }

    public Integer getTableType() {
        return tableType;
    }

    public void setTableType(Integer tableType) {
        this.tableType = tableType;
    }

    public Integer getSeatCount() {
        return seatCount;
    }

    public void setSeatCount(Integer seatCount) {
        this.seatCount = seatCount;
    }

    public BigDecimal getMinConsumeAmount() {
        return minConsumeAmount;
    }

    public void setMinConsumeAmount(BigDecimal minConsumeAmount) {
        this.minConsumeAmount = minConsumeAmount;
    }

    public BigDecimal getServiceFeeRate() {
        return serviceFeeRate;
    }

    public void setServiceFeeRate(BigDecimal serviceFeeRate) {
        this.serviceFeeRate = serviceFeeRate;
    }

    public String getQrCode() {
        return qrCode;
    }

    public void setQrCode(String qrCode) {
        this.qrCode = qrCode;
    }

    public Long getCurrentSessionId() {
        return currentSessionId;
    }

    public void setCurrentSessionId(Long currentSessionId) {
        this.currentSessionId = currentSessionId;
    }

    public Integer getTableStatus() {
        return tableStatus;
    }

    public void setTableStatus(Integer tableStatus) {
        this.tableStatus = tableStatus;
    }

    public Integer getIsTempTable() {
        return isTempTable;
    }

    public void setIsTempTable(Integer isTempTable) {
        this.isTempTable = isTempTable;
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

    public String getRemark() {
        return remark;
    }

    public void setRemark(String remark) {
        this.remark = remark;
    }
}
