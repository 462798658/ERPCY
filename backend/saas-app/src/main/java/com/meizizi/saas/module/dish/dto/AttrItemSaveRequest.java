package com.meizizi.saas.module.dish.dto;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;

public record AttrItemSaveRequest(
        @NotBlank(message = "选项名称不能为空")
        @Size(max = 64, message = "选项名称长度不能超过 64") String name,
        @DecimalMin(value = "0", message = "加价不能为负数") BigDecimal priceDelta,
        Integer defaultFlag,
        Integer sortNo,
        Integer status
) {
}
