package com.meizizi.saas.module.auth.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

import java.util.List;

public record UserCreateRequest(
        @NotBlank(message = "登录账号不能为空") String username,
        @NotBlank(message = "初始密码不能为空")
        @Size(min = 6, max = 32, message = "密码长度需为 6-32 位") String password,
        String displayName,
        String phone,
        Integer status,
        List<Long> roleIds,
        List<Long> storeIds
) {
}
