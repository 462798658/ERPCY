package com.meizizi.saas.module.auth.dto;

import java.util.List;

public record UserUpdateRequest(
        String displayName,
        String phone,
        Integer status,
        List<Long> roleIds,
        List<Long> storeIds
) {
}
