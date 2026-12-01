package com.meizizi.saas.module.auth.dto;

import java.time.LocalDateTime;
import java.util.List;

public record UserVO(
        Long id,
        String username,
        String displayName,
        String phone,
        Integer status,
        Boolean admin,
        List<Long> roleIds,
        List<Long> storeIds,
        LocalDateTime createdAt
) {
}
