package com.meizizi.saas.module.basic.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record CategorySaveRequest(
        @NotBlank(message = "分类编码不能为空") @Size(max = 32, message = "分类编码过长") String categoryNo,
        @NotBlank(message = "分类名称不能为空") @Size(max = 64, message = "分类名称过长") String categoryName,
        Long parentId,
        Integer sortNo,
        Integer isShowApp,
        Integer status,
        String remark
) {
}
