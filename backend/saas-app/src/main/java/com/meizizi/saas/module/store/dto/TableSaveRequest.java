package com.meizizi.saas.module.store.dto;

import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record TableSaveRequest(
        @NotNull(message = "门店不能为空") Long storeId,
        Long areaId,
        @NotBlank(message = "桌台号不能为空")
        @Size(max = 32, message = "桌台号长度不能超过 32") String tableNo,
        @Size(max = 64, message = "桌台名称长度不能超过 64") String name,
        @Min(value = 1, message = "座位数至少为 1") Integer seats,
        Integer status
) {
}
