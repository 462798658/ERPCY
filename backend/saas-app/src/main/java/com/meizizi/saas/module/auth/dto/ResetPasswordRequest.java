package com.meizizi.saas.module.auth.dto;

import jakarta.validation.constraints.Size;

public record ResetPasswordRequest(
        @Size(min = 6, max = 32, message = "密码长度需为 6-32 位") String password
) {
}
