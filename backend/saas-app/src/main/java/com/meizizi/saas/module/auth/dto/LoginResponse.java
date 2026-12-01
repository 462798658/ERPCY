package com.meizizi.saas.module.auth.dto;

import com.meizizi.saas.module.store.dto.StoreVO;

import java.util.List;

public record LoginResponse(
        String token,
        long expiresIn,
        UserInfo user,
        List<StoreVO> stores,
        List<MenuVO> menus,
        List<String> permissions,
        Long currentStoreId
) {
}
