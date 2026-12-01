package com.meizizi.saas.module.dish.dto;

import java.math.BigDecimal;
import java.util.List;

public record AttrGroupVO(
        Long id,
        String type,
        String name,
        Integer requiredFlag,
        Integer sortNo,
        Integer status,
        List<AttrItemVO> items
) {
    public record AttrItemVO(
            Long id,
            Long groupId,
            String name,
            BigDecimal priceDelta,
            Integer defaultFlag,
            Integer sortNo,
            Integer status
    ) {
    }
}
