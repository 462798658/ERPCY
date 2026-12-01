package com.meizizi.saas.module.auth.dto;

import java.util.List;

public record RoleVO(
        Long id,
        String code,
        String name,
        String dataScope,
        Integer builtIn,
        Integer status,
        List<Long> menuIds
) {
}
