package com.meizizi.saas.module.store.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record TableAreaSaveRequest(
        @NotNull(message = "门店不能为空") Long storeId,
        @NotBlank(message = "区域名称不能为空")
        @Size(max = 64, message = "区域名称长度不能超过 64") String name,
        Integer sortNo,
        Integer status
) {
}
