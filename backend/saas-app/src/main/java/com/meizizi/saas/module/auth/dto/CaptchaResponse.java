package com.meizizi.saas.module.auth.dto;

public record CaptchaResponse(
        String captchaId,
        String image
) {
}
