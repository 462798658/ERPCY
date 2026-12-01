package com.meizizi.saas.module.auth.service;

import com.meizizi.saas.common.error.BizException;
import com.meizizi.saas.common.error.ErrorCode;
import com.meizizi.saas.config.AuthProperties;
import com.meizizi.saas.framework.cache.TenantRedisKeys;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Service;

import java.time.Duration;

/**
 * 登录失败计数与锁定，基于 Redis 计数实现。
 */
@Service
public class LoginAttemptService {

    private final StringRedisTemplate redisTemplate;
    private final AuthProperties authProperties;

    public LoginAttemptService(StringRedisTemplate redisTemplate, AuthProperties authProperties) {
        this.redisTemplate = redisTemplate;
        this.authProperties = authProperties;
    }

    public void assertNotLocked(Long tenantId, String username) {
        if (!authProperties.isLoginLockEnabled()) {
            return;
        }
        Boolean locked = redisTemplate.hasKey(TenantRedisKeys.loginLock(tenantId, username));
        if (Boolean.TRUE.equals(locked)) {
            throw new BizException(ErrorCode.ACCOUNT_LOCKED);
        }
    }

    public void recordFailure(Long tenantId, String username) {
        if (!authProperties.isLoginLockEnabled()) {
            return;
        }
        String failKey = TenantRedisKeys.loginFail(tenantId, username);
        Long count = redisTemplate.opsForValue().increment(failKey);
        if (count == null) {
            return;
        }
        redisTemplate.expire(failKey, Duration.ofMinutes(authProperties.getLockMinutes()));
        if (count >= authProperties.getMaxLoginFailures()) {
            redisTemplate.opsForValue().set(TenantRedisKeys.loginLock(tenantId, username), "1",
                    Duration.ofMinutes(authProperties.getLockMinutes()));
            redisTemplate.delete(failKey);
            throw new BizException(ErrorCode.ACCOUNT_LOCKED.getCode(),
                    "连续登录失败次数过多，账号已锁定 " + authProperties.getLockMinutes() + " 分钟");
        }
    }

    public void clear(Long tenantId, String username) {
        if (!authProperties.isLoginLockEnabled()) {
            return;
        }
        redisTemplate.delete(TenantRedisKeys.loginFail(tenantId, username));
        redisTemplate.delete(TenantRedisKeys.loginLock(tenantId, username));
    }
}
