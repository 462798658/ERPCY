package com.meizizi.saas.module.basic.controller;

import com.meizizi.saas.common.api.ApiResponse;
import com.meizizi.saas.module.basic.dto.CategorySaveRequest;
import com.meizizi.saas.module.basic.entity.DishCategory;
import com.meizizi.saas.module.basic.service.DishCategoryService;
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
@RequestMapping("/api/v1/basic/dish-categories")
public class DishCategoryController {

    private final DishCategoryService dishCategoryService;

    public DishCategoryController(DishCategoryService dishCategoryService) {
        this.dishCategoryService = dishCategoryService;
    }

    @GetMapping
    @PreAuthorize("hasAuthority('basic:dishCategory:list')")
    public ApiResponse<List<DishCategory>> list(@RequestParam(required = false) String keyword,
                                                @RequestParam(required = false) Integer status) {
        return ApiResponse.ok(dishCategoryService.list(keyword, status));
    }

    @PostMapping
    @PreAuthorize("hasAuthority('basic:dishCategory:create')")
    public ApiResponse<DishCategory> create(@Valid @RequestBody CategorySaveRequest request) {
        return ApiResponse.ok(dishCategoryService.create(request));
    }

    @PutMapping("/{id}")
    @PreAuthorize("hasAuthority('basic:dishCategory:update')")
    public ApiResponse<DishCategory> update(@PathVariable Long id,
                                            @Valid @RequestBody CategorySaveRequest request) {
        return ApiResponse.ok(dishCategoryService.update(id, request));
    }

    @DeleteMapping("/{id}")
    @PreAuthorize("hasAuthority('basic:dishCategory:delete')")
    public ApiResponse<Void> delete(@PathVariable Long id) {
        dishCategoryService.delete(id);
        return ApiResponse.ok();
    }
}
