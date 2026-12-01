package com.meizizi.saas.module.auth.dto;

import jakarta.validation.constraints.NotBlank;

public record LoginRequest(
        @NotBlank(message = "租户编码不能为空") String tenantCode,
        @NotBlank(message = "账号不能为空") String username,
        @NotBlank(message = "密码不能为空") String password,
        String captchaId,
        String captchaCode
) {
}
