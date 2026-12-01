package com.meizizi.saas.module.auth.dto;

import java.util.List;

public record RoleMenuRequest(
        List<Long> menuIds
) {
}
