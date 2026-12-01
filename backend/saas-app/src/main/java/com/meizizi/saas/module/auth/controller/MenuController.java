package com.meizizi.saas.module.auth.controller;

import com.meizizi.saas.common.api.ApiResponse;
import com.meizizi.saas.module.auth.dto.MenuVO;
import com.meizizi.saas.module.auth.service.MenuService;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/v1/menus")
public class MenuController {

    private final MenuService menuService;

    public MenuController(MenuService menuService) {
        this.menuService = menuService;
    }

    @GetMapping("/tree")
    @PreAuthorize("hasAuthority('system:role:list')")
    public ApiResponse<List<MenuVO>> tree() {
        return ApiResponse.ok(menuService.treeAll());
    }
}
