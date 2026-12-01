package com.meizizi.saas.module.dish.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record DishCategorySaveRequest(
        Long parentId,
        @NotBlank(message = "分类名称不能为空")
        @Size(max = 64, message = "分类名称长度不能超过 64") String name,
        Integer sortNo,
        Integer status
) {
}
