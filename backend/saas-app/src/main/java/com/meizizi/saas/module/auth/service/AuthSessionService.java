package com.meizizi.saas.module.auth.service;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.meizizi.saas.config.AuthProperties;
import com.meizizi.saas.framework.cache.TenantRedisKeys;
import com.meizizi.saas.framework.security.JwtClaims;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Service;

import java.time.Duration;

/**
 * 登录会话存储：JWT 本身无状态，Redis 中保留可撤销的会话快照。
 * 关闭 session-store-enabled 时退化为纯 JWT + 回源校验，仅建议本地开发使用。
 */
@Service
public class AuthSessionService {

    private static final Logger log = LoggerFactory.getLogger(AuthSessionService.class);

    private final StringRedisTemplate redisTemplate;
    private final ObjectMapper objectMapper;
    private final AuthProperties authProperties;

    public AuthSessionService(StringRedisTemplate redisTemplate,
                              ObjectMapper objectMapper,
                              AuthProperties authProperties) {
        this.redisTemplate = redisTemplate;
        this.objectMapper = objectMapper;
        this.authProperties = authProperties;
    }

    public boolean isSessionStoreEnabled() {
        return authProperties.isSessionStoreEnabled();
    }

    public void register(JwtClaims claims, AccessSnapshot snapshot, long ttlSeconds) {
        if (!isSessionStoreEnabled()) {
            return;
        }
        try {
            redisTemplate.opsForValue().set(key(claims), objectMapper.writeValueAsString(snapshot),
                    Duration.ofSeconds(ttlSeconds));
        } catch (JsonProcessingException ex) {
            throw new IllegalStateException("写入登录会话失败", ex);
        }
    }

    public AccessSnapshot load(JwtClaims claims) {
        if (!isSessionStoreEnabled()) {
            return null;
        }
        String value = redisTemplate.opsForValue().get(key(claims));
        if (value == null) {
            return null;
        }
        try {
            return objectMapper.readValue(value, AccessSnapshot.class);
        } catch (JsonProcessingException ex) {
            log.warn("登录会话快照解析失败，已清理: jti={}, reason={}", claims.jti(), ex.getMessage());
            redisTemplate.delete(key(claims));
            return null;
        }
    }

    public void revoke(Long tenantId, Long userId, String jti) {
        if (!isSessionStoreEnabled()) {
            return;
        }
        redisTemplate.delete(TenantRedisKeys.token(tenantId, userId, jti));
    }

    /**
     * 刷新会话快照并重置 TTL，用于 /auth/me 时同步最新角色与权限。
     */
    public void refresh(Long tenantId, Long userId, String jti,
                        AccessSnapshot snapshot, long ttlSeconds) {
        if (!isSessionStoreEnabled() || jti == null) {
            return;
        }
        try {
            redisTemplate.opsForValue().set(TenantRedisKeys.token(tenantId, userId, jti),
                    objectMapper.writeValueAsString(snapshot), Duration.ofSeconds(ttlSeconds));
        } catch (JsonProcessingException ex) {
            throw new IllegalStateException("刷新登录会话失败", ex);
        }
    }

    private String key(JwtClaims claims) {
        return TenantRedisKeys.token(claims.tenantId(), claims.userId(), claims.jti());
    }
}
