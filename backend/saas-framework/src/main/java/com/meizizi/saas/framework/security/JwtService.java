package com.meizizi.saas.framework.security;

import io.jsonwebtoken.Claims;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import org.springframework.stereotype.Component;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.Date;
import java.util.List;
import java.util.UUID;

@Component
public class JwtService {

    private final SecretKey key;
    private final long expireMinutes;

    public JwtService(JwtProperties properties) {
        this.key = Keys.hmacShaKeyFor(properties.getSecret().getBytes(StandardCharsets.UTF_8));
        this.expireMinutes = properties.getExpireMinutes();
    }

    public String createToken(Long tenantId, Long userId, String username,
                              List<String> roles, boolean platformAdmin) {
        Instant now = Instant.now();
        return Jwts.builder()
                .subject(String.valueOf(userId))
                .id(UUID.randomUUID().toString().replace("-", ""))
                .claim("tenantId", tenantId)
                .claim("userId", userId)
                .claim("username", username)
                .claim("roles", roles)
                .claim("platformAdmin", platformAdmin)
                .issuedAt(Date.from(now))
                .expiration(Date.from(now.plusSeconds(expireMinutes * 60)))
                .signWith(key)
                .compact();
    }

    public JwtClaims parse(String token) {
        Claims claims = Jwts.parser()
                .verifyWith(key)
                .build()
                .parseSignedClaims(token)
                .getPayload();

        Long tenantId = number(claims.get("tenantId"));
        Long userId = number(claims.get("userId"));
        @SuppressWarnings("unchecked")
        List<String> roles = claims.get("roles") == null
                ? List.of()
                : (List<String>) claims.get("roles");
        boolean platformAdmin = Boolean.TRUE.equals(claims.get("platformAdmin", Boolean.class));

        return new JwtClaims(
                tenantId,
                userId,
                claims.get("username", String.class),
                roles,
                platformAdmin,
                claims.getId()
        );
    }

    public long getExpiresInSeconds() {
        return expireMinutes * 60;
    }

    private Long number(Object value) {
        if (value == null) {
            return null;
        }
        if (value instanceof Number number) {
            return number.longValue();
        }
        return Long.valueOf(value.toString());
    }
}
