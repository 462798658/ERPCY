package com.meizizi.saas.framework.security;

import org.springframework.boot.context.properties.ConfigurationProperties;

@ConfigurationProperties(prefix = "saas.jwt")
public class JwtProperties {

    /**
     * HS256 密钥，至少 32 字节；生产环境必须通过环境变量覆盖。
     */
    private String secret = "change-me-in-production-please-use-a-32-bytes-secret";
    private long expireMinutes = 120;

    public String getSecret() {
        return secret;
    }

    public void setSecret(String secret) {
        this.secret = secret;
    }

    public long getExpireMinutes() {
        return expireMinutes;
    }

    public void setExpireMinutes(long expireMinutes) {
        this.expireMinutes = expireMinutes;
    }
}
