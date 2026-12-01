package com.meizizi.saas.module.auth.dto;

import java.util.List;

public record MenuVO(
        Long id,
        Long parentId,
        String name,
        String type,
        String path,
        String permission,
        String icon,
        Integer sort,
        List<MenuVO> children
) {
}
