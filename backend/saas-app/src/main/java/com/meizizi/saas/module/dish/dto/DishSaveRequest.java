package com.meizizi.saas.module.dish.dto;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;
import java.util.List;

public record DishSaveRequest(
        @NotNull(message = "菜品分类不能为空") Long categoryId,
        Long unitId,
        @Size(max = 64, message = "菜品编码长度不能超过 64") String dishCode,
        @NotBlank(message = "菜品名称不能为空")
        @Size(max = 128, message = "菜品名称长度不能超过 128") String name,
        @DecimalMin(value = "0", message = "售价不能为负数") BigDecimal price,
        @DecimalMin(value = "0", message = "成本不能为负数") BigDecimal cost,
        @Size(max = 512, message = "图片地址过长") String imageUrl,
        @Size(max = 512, message = "描述长度不能超过 512") String description,
        @Size(max = 64, message = "财务分类长度不能超过 64") String financeCategory,
        Integer soldOut,
        Integer status,
        Integer sortNo,
        List<Long> specGroupIds,
        List<Long> methodGroupIds
) {
}
