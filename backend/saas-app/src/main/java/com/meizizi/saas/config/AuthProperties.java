package com.meizizi.saas.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * 认证相关配置：会话存储、验证码与登录锁定。
 */
@ConfigurationProperties(prefix = "saas.auth")
public class AuthProperties {

    /**
     * 是否将登录会话快照写入 Redis；关闭后退化为每次回源数据库校验。
     */
    private boolean sessionStoreEnabled = true;

    /**
     * 是否开启图形验证码。
     */
    private boolean captchaEnabled = true;

    /**
     * 是否开启登录失败锁定。
     */
    private boolean loginLockEnabled = true;

    /**
     * 连续登录失败次数阈值。
     */
    private int maxLoginFailures = 5;

    /**
     * 锁定时长（分钟）。
     */
    private int lockMinutes = 15;

    /**
     * 验证码有效期（秒）。
     */
    private int captchaExpireSeconds = 120;

    public boolean isSessionStoreEnabled() {
        return sessionStoreEnabled;
    }

    public void setSessionStoreEnabled(boolean sessionStoreEnabled) {
        this.sessionStoreEnabled = sessionStoreEnabled;
    }

    public boolean isCaptchaEnabled() {
        return captchaEnabled;
    }

    public void setCaptchaEnabled(boolean captchaEnabled) {
        this.captchaEnabled = captchaEnabled;
    }

    public boolean isLoginLockEnabled() {
        return loginLockEnabled;
    }

    public void setLoginLockEnabled(boolean loginLockEnabled) {
        this.loginLockEnabled = loginLockEnabled;
    }

    public int getMaxLoginFailures() {
        return maxLoginFailures;
    }

    public void setMaxLoginFailures(int maxLoginFailures) {
        this.maxLoginFailures = maxLoginFailures;
    }

    public int getLockMinutes() {
        return lockMinutes;
    }

    public void setLockMinutes(int lockMinutes) {
        this.lockMinutes = lockMinutes;
    }

    public int getCaptchaExpireSeconds() {
        return captchaExpireSeconds;
    }

    public void setCaptchaExpireSeconds(int captchaExpireSeconds) {
        this.captchaExpireSeconds = captchaExpireSeconds;
    }
}
