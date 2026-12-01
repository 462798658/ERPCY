package com.meizizi.saas.module.store.dto;

import java.time.LocalDateTime;

public record StoreDetailVO(
        Long id,
        String code,
        String name,
        String address,
        String phone,
        String openTime,
        String closeTime,
        String businessDays,
        Integer status,
        LocalDateTime createdAt
) {
}
