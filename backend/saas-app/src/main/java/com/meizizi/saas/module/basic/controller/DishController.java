package com.meizizi.saas.module.basic.controller;

import com.meizizi.saas.common.api.ApiResponse;
import com.meizizi.saas.module.basic.dto.DishSaveRequest;
import com.meizizi.saas.module.basic.entity.DishInfo;
import com.meizizi.saas.module.basic.service.DishService;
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
@RequestMapping("/api/v1/basic/dishes")
public class DishController {

    private final DishService dishService;

    public DishController(DishService dishService) {
        this.dishService = dishService;
    }

    @GetMapping
    @PreAuthorize("hasAuthority('basic:dish:list')")
    public ApiResponse<List<DishInfo>> list(@RequestParam(required = false) String keyword,
                                            @RequestParam(required = false) Long categoryId,
                                            @RequestParam(required = false) Integer status) {
        return ApiResponse.ok(dishService.list(keyword, categoryId, status));
    }

    @PostMapping
    @PreAuthorize("hasAuthority('basic:dish:create')")
    public ApiResponse<DishInfo> create(@Valid @RequestBody DishSaveRequest request) {
        return ApiResponse.ok(dishService.create(request));
    }

    @PutMapping("/{id}")
    @PreAuthorize("hasAuthority('basic:dish:update')")
    public ApiResponse<DishInfo> update(@PathVariable Long id,
                                        @Valid @RequestBody DishSaveRequest request) {
        return ApiResponse.ok(dishService.update(id, request));
    }

    @DeleteMapping("/{id}")
    @PreAuthorize("hasAuthority('basic:dish:delete')")
    public ApiResponse<Void> delete(@PathVariable Long id) {
        dishService.delete(id);
        return ApiResponse.ok();
    }
}
