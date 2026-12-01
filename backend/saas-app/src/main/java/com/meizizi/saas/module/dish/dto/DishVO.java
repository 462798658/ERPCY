package com.meizizi.saas.module.dish.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

public record DishVO(
        Long id,
        Long categoryId,
        String categoryName,
        Long unitId,
        String unitName,
        String dishCode,
        String name,
        BigDecimal price,
        BigDecimal cost,
        String imageUrl,
        String description,
        String financeCategory,
        Integer soldOut,
        Integer status,
        Integer sortNo,
        List<Long> specGroupIds,
        List<Long> methodGroupIds,
        LocalDateTime createdAt
) {
}
