package com.meizizi.saas.framework.security;

import java.util.List;

public record JwtClaims(
        Long tenantId,
        Long userId,
        String username,
        List<String> roles,
        boolean platformAdmin,
        String jti
) {
}
