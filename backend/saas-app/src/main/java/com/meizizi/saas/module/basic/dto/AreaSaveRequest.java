package com.meizizi.saas.module.basic.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record AreaSaveRequest(
        @NotBlank(message = "区域编码不能为空") @Size(max = 32, message = "区域编码过长") String areaNo,
        @NotBlank(message = "区域名称不能为空") @Size(max = 64, message = "区域名称过长") String areaName,
        String floorNo,
        Integer areaType,
        Integer seatCount,
        Integer isShowMap,
        Integer sortNo,
        Integer status,
        String remark
) {
}
