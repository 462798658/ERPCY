package com.meizizi.saas.module.store.dto;

public record StoreVO(
        Long id,
        String code,
        String name,
        String address,
        String phone,
        Integer status
) {
}
