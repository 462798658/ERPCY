package com.meizizi.saas.module.basic.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;

public record DishSaveRequest(
        @NotBlank(message = "菜品编码不能为空") @Size(max = 32, message = "菜品编码过长") String dishNo,
        @NotBlank(message = "菜品名称不能为空") @Size(max = 128, message = "菜品名称过长") String dishName,
        Long categoryId,
        Long unitId,
        BigDecimal salePrice,
        BigDecimal memberPrice,
        BigDecimal costPrice,
        String imageUrl,
        String description,
        Integer dishType,
        Integer isWeigh,
        Integer isAllowDiscount,
        Integer sortNo,
        Integer status,
        String remark
) {
}
