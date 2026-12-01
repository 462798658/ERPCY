package com.meizizi.saas.module.auth.dto;

import java.util.List;

public record UserInfo(
        Long id,
        String username,
        String displayName,
        Long tenantId,
        String tenantName,
        List<String> roles,
        boolean admin
) {
}
