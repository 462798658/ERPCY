package com.meizizi.saas.module.store.dto;

public record TableAreaVO(
        Long id,
        Long storeId,
        String name,
        Integer sortNo,
        Integer status
) {
}
