package com.meizizi.saas.module.dish.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

import java.util.List;

public record AttrGroupSaveRequest(
        @NotBlank(message = "分组类型不能为空") String type,
        @NotBlank(message = "分组名称不能为空")
        @Size(max = 64, message = "分组名称长度不能超过 64") String name,
        Integer requiredFlag,
        Integer sortNo,
        Integer status,
        @Valid List<AttrItemSaveRequest> items
) {
}
