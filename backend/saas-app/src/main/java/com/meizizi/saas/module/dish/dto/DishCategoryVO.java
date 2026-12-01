package com.meizizi.saas.module.dish.dto;

import java.util.List;

public record DishCategoryVO(
        Long id,
        Long parentId,
        String name,
        Integer sortNo,
        Integer status,
        List<DishCategoryVO> children
) {
}
