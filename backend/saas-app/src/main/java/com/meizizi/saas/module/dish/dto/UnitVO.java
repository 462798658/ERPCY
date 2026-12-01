package com.meizizi.saas.module.dish.dto;

import java.math.BigDecimal;

public record UnitVO(
        Long id,
        String name,
        String symbol,
        BigDecimal ratio,
        Long baseUnitId,
        Integer status
) {
}
