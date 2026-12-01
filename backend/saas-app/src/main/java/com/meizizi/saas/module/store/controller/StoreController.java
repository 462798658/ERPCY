package com.meizizi.saas.module.store.controller;

import com.meizizi.saas.common.api.ApiResponse;
import com.meizizi.saas.module.store.dto.StoreVO;
import com.meizizi.saas.module.store.service.StoreService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/v1/stores")
public class StoreController {

    private final StoreService storeService;

    public StoreController(StoreService storeService) {
        this.storeService = storeService;
    }

    @GetMapping
    public ApiResponse<List<StoreVO>> list() {
        return ApiResponse.ok(storeService.listCurrentUserStores());
    }
}
