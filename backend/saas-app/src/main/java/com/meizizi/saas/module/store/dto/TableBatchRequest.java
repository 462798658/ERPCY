package com.meizizi.saas.module.store.dto;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record TableBatchRequest(
        @NotNull(message = "门店不能为空") Long storeId,
        Long areaId,
        @NotBlank(message = "桌台号前缀不能为空")
        @Size(max = 16, message = "桌台号前缀长度不能超过 16") String prefix,
        @NotNull(message = "起始序号不能为空")
        @Min(value = 1, message = "起始序号至少为 1") Integer startNo,
        @NotNull(message = "生成数量不能为空")
        @Min(value = 1, message = "生成数量至少为 1")
        @Max(value = 200, message = "单次最多生成 200 个桌台") Integer count,
        @Min(value = 1, message = "座位数至少为 1") Integer seats
) {
}
