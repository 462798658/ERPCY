package com.meizizi.saas.module.basic.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;

public record TableSaveRequest(
        @NotNull(message = "所属区域不能为空") Long areaId,
        @NotBlank(message = "桌台编号不能为空") @Size(max = 32, message = "桌台编号过长") String tableNo,
        @NotBlank(message = "桌台名称不能为空") @Size(max = 64, message = "桌台名称过长") String tableName,
        Integer tableType,
        Integer seatCount,
        BigDecimal minConsumeAmount,
        BigDecimal serviceFeeRate,
        Integer sortNo,
        Integer status,
        String remark
) {
}
