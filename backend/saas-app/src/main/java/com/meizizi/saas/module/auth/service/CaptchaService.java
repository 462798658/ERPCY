package com.meizizi.saas.module.auth.service;

import com.meizizi.saas.common.error.BizException;
import com.meizizi.saas.common.error.ErrorCode;
import com.meizizi.saas.config.AuthProperties;
import com.meizizi.saas.framework.cache.TenantRedisKeys;
import com.meizizi.saas.module.auth.dto.CaptchaResponse;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Service;

import java.nio.charset.StandardCharsets;
import java.security.SecureRandom;
import java.time.Duration;
import java.util.Base64;
import java.util.UUID;

/**
 * 图形验证码：生成 SVG 并写入 Redis，登录时一次校验后立即失效。
 */
@Service
public class CaptchaService {

    private static final String CHARS = "23456789ABCDEFGHJKLMNPQRSTUVWXYZ";
    private static final int LENGTH = 4;

    private final StringRedisTemplate redisTemplate;
    private final AuthProperties authProperties;
    private final SecureRandom random = new SecureRandom();

    public CaptchaService(StringRedisTemplate redisTemplate, AuthProperties authProperties) {
        this.redisTemplate = redisTemplate;
        this.authProperties = authProperties;
    }

    public boolean isEnabled() {
        return authProperties.isCaptchaEnabled();
    }

    public CaptchaResponse create() {
        if (!isEnabled()) {
            return new CaptchaResponse("", "");
        }
        String code = randomCode();
        String captchaId = UUID.randomUUID().toString().replace("-", "");
        redisTemplate.opsForValue().set(TenantRedisKeys.captcha(captchaId), code,
                Duration.ofSeconds(authProperties.getCaptchaExpireSeconds()));
        String svg = buildSvg(code);
        String image = "data:image/svg+xml;base64,"
                + Base64.getEncoder().encodeToString(svg.getBytes(StandardCharsets.UTF_8));
        return new CaptchaResponse(captchaId, image);
    }

    public void validate(String captchaId, String captchaCode) {
        if (!isEnabled()) {
            return;
        }
        if (captchaId == null || captchaId.isBlank() || captchaCode == null || captchaCode.isBlank()) {
            throw new BizException(ErrorCode.CAPTCHA_INVALID.getCode(), "请输入验证码");
        }
        String key = TenantRedisKeys.captcha(captchaId);
        String expected = redisTemplate.opsForValue().get(key);
        redisTemplate.delete(key);
        if (expected == null || !expected.equalsIgnoreCase(captchaCode.trim())) {
            throw new BizException(ErrorCode.CAPTCHA_INVALID);
        }
    }

    private String randomCode() {
        StringBuilder builder = new StringBuilder(LENGTH);
        for (int i = 0; i < LENGTH; i++) {
            builder.append(CHARS.charAt(random.nextInt(CHARS.length())));
        }
        return builder.toString();
    }

    private String buildSvg(String code) {
        StringBuilder svg = new StringBuilder();
        svg.append("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"120\" height=\"40\" ")
                .append("viewBox=\"0 0 120 40\">")
                .append("<rect width=\"120\" height=\"40\" fill=\"#f2f6fc\"/>");
        for (int i = 0; i < 6; i++) {
            int x1 = random.nextInt(120);
            int y1 = random.nextInt(40);
            int x2 = random.nextInt(120);
            int y2 = random.nextInt(40);
            svg.append("<line x1=\"").append(x1).append("\" y1=\"").append(y1)
                    .append("\" x2=\"").append(x2).append("\" y2=\"").append(y2)
                    .append("\" stroke=\"#c0c4cc\" stroke-width=\"1\"/>");
        }
        for (int i = 0; i < code.length(); i++) {
            int x = 18 + i * 24;
            int y = 27 + random.nextInt(6) - 3;
            int rotate = random.nextInt(30) - 15;
            String color = String.format("#%02x%02x%02x",
                    40 + random.nextInt(120), 40 + random.nextInt(120), 60 + random.nextInt(120));
            svg.append("<text x=\"").append(x).append("\" y=\"").append(y)
                    .append("\" font-size=\"24\" font-family=\"Arial\" font-weight=\"bold\"")
                    .append(" fill=\"").append(color).append("\"")
                    .append(" transform=\"rotate(").append(rotate).append(" ")
                    .append(x).append(" ").append(y).append(")\">")
                    .append(code.charAt(i)).append("</text>");
        }
        svg.append("</svg>");
        return svg.toString();
    }
}
