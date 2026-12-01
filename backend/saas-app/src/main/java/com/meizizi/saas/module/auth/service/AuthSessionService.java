package com.meizizi.saas.module.auth.service;

import com.meizizi.saas.framework.cache.TenantRedisKeys;
import com.meizizi.saas.framework.security.JwtClaims;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Service;

import java.time.Duration;

/**
 * 登录会话存储：JWT 本身无状态，Redis 中保留一份可撤销的会话标记。
 * 关闭 session-store-enabled 时退化为纯 JWT 校验，仅建议本地开发使用。
 */
@Service
public class AuthSessionService {

    private final StringRedisTemplate redisTemplate;
    private final boolean enabled;

    public AuthSessionService(StringRedisTemplate redisTemplate,
                              @Value("${saas.auth.session-store-enabled:true}") boolean enabled) {
        this.redisTemplate = redisTemplate;
        this.enabled = enabled;
    }

    public void register(JwtClaims claims, long ttlSeconds) {
        if (!enabled) {
            return;
        }
        redisTemplate.opsForValue().set(key(claims), "1", Duration.ofSeconds(ttlSeconds));
    }

    public boolean isActive(JwtClaims claims) {
        if (!enabled) {
            return true;
        }
        return Boolean.TRUE.equals(redisTemplate.hasKey(key(claims)));
    }

    public void revoke(Long tenantId, Long userId, String jti) {
        if (!enabled) {
            return;
        }
        redisTemplate.delete(TenantRedisKeys.token(tenantId, userId, jti));
    }

    private String key(JwtClaims claims) {
        return TenantRedisKeys.token(claims.tenantId(), claims.userId(), claims.jti());
    }
}
