package com.meizizi.saas.module.store.controller;

import com.meizizi.saas.common.api.ApiResponse;
import com.meizizi.saas.common.api.PageResult;
import com.meizizi.saas.module.store.dto.StoreDetailVO;
import com.meizizi.saas.module.store.dto.StoreSaveRequest;
import com.meizizi.saas.module.store.dto.StoreVO;
import com.meizizi.saas.module.store.service.StoreService;
import jakarta.validation.Valid;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/v1/stores")
public class StoreController {

    private final StoreService storeService;

    public StoreController(StoreService storeService) {
        this.storeService = storeService;
    }

    /**
     * 当前用户可见门店，用于门店切换器。
     */
    @GetMapping
    public ApiResponse<List<StoreVO>> list() {
        return ApiResponse.ok(storeService.listCurrentUserStores());
    }

    @GetMapping("/page")
    @PreAuthorize("hasAuthority('store:list')")
    public ApiResponse<PageResult<StoreDetailVO>> page(
            @RequestParam(defaultValue = "1") long pageNum,
            @RequestParam(defaultValue = "10") long pageSize,
            @RequestParam(required = false) String keyword,
            @RequestParam(required = false) Integer status) {
        return ApiResponse.ok(storeService.page(pageNum, pageSize, keyword, status));
    }

    @GetMapping("/{id}")
    @PreAuthorize("hasAuthority('store:view')")
    public ApiResponse<StoreDetailVO> detail(@PathVariable Long id) {
        return ApiResponse.ok(storeService.detail(id));
    }

    @PostMapping
    @PreAuthorize("hasAuthority('store:create')")
    public ApiResponse<StoreDetailVO> create(@Valid @RequestBody StoreSaveRequest request) {
        return ApiResponse.ok(storeService.create(request));
    }

    @PutMapping("/{id}")
    @PreAuthorize("hasAuthority('store:update')")
    public ApiResponse<StoreDetailVO> update(@PathVariable Long id,
                                             @Valid @RequestBody StoreSaveRequest request) {
        return ApiResponse.ok(storeService.update(id, request));
    }

    @DeleteMapping("/{id}")
    @PreAuthorize("hasAuthority('store:delete')")
    public ApiResponse<Void> delete(@PathVariable Long id) {
        storeService.delete(id);
        return ApiResponse.ok();
    }
}
