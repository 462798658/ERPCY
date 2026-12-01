package com.meizizi.saas.module.store.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record StoreSaveRequest(
        @Size(max = 64, message = "门店编码长度不能超过 64") String code,
        @NotBlank(message = "门店名称不能为空")
        @Size(max = 128, message = "门店名称长度不能超过 128") String name,
        @Size(max = 255, message = "地址长度不能超过 255") String address,
        @Size(max = 32, message = "电话长度不能超过 32") String phone,
        String openTime,
        String closeTime,
        String businessDays,
        Integer status
) {
}
