package com.meizizi.saas.module.auth.dto;

import jakarta.validation.constraints.NotNull;

public record UserStatusRequest(
        @NotNull(message = "状态不能为空") Integer status
) {
}
