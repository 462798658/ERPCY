package com.meizizi.saas.module.dish.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record UnitSaveRequest(
        @NotBlank(message = "单位名称不能为空")
        @Size(max = 32, message = "单位名称长度不能超过 32") String name,
        @Size(max = 16, message = "单位符号长度不能超过 16") String symbol,
        Double ratio,
        Long baseUnitId,
        Integer status
) {
}
