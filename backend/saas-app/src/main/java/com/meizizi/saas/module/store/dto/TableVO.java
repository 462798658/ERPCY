package com.meizizi.saas.module.store.dto;

public record TableVO(
        Long id,
        Long storeId,
        Long areaId,
        String areaName,
        String tableNo,
        String name,
        Integer seats,
        String qrCode,
        Integer status
) {
}
