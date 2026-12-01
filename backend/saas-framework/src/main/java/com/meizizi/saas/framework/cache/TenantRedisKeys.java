package com.meizizi.saas.framework.cache;

public final class TenantRedisKeys {

    private TenantRedisKeys() {
    }

    public static String token(Long tenantId, Long userId, String jti) {
        return "saas:" + tenantId + ":auth:token:" + userId + ":" + jti;
    }

    public static String permissions(Long tenantId, Long userId) {
        return "saas:" + tenantId + ":auth:perm:" + userId;
    }

    public static String dict(Long tenantId, String type) {
        return "saas:" + tenantId + ":cache:dict:" + type;
    }

    public static String captcha(String captchaId) {
        return "saas:captcha:" + captchaId;
    }

    public static String loginFail(Long tenantId, String username) {
        return "saas:" + tenantId + ":auth:login-fail:" + username;
    }

    public static String loginLock(Long tenantId, String username) {
        return "saas:" + tenantId + ":auth:login-lock:" + username;
    }
}
