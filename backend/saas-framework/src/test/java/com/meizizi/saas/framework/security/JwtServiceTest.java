package com.meizizi.saas.framework.security;

import org.junit.jupiter.api.Test;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

class JwtServiceTest {

    private final JwtService jwtService = new JwtService(new JwtProperties());

    @Test
    void createsAndParsesToken() {
        String token = jwtService.createToken(1001L, 100101L, "admin",
                List.of("HQ_ADMIN"), true);

        JwtClaims claims = jwtService.parse(token);
        assertEquals(1001L, claims.tenantId());
        assertEquals(100101L, claims.userId());
        assertEquals("admin", claims.username());
        assertEquals(List.of("HQ_ADMIN"), claims.roles());
        assertTrue(claims.platformAdmin());
        assertNotNull(claims.jti());
    }

    @Test
    void parsesNonAdminToken() {
        String token = jwtService.createToken(1001L, 100102L, "manager",
                List.of("STORE_MANAGER"), false);

        JwtClaims claims = jwtService.parse(token);
        assertFalse(claims.platformAdmin());
        assertEquals(List.of("STORE_MANAGER"), claims.roles());
        assertTrue(jwtService.getExpiresInSeconds() > 0);
    }
}
