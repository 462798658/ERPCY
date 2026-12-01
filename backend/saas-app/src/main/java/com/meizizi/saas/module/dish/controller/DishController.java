package com.meizizi.saas.module.dish.controller;

import com.meizizi.saas.common.api.ApiResponse;
import com.meizizi.saas.common.api.PageResult;
import com.meizizi.saas.module.dish.dto.DishCategorySaveRequest;
import com.meizizi.saas.module.dish.dto.DishCategoryVO;
import com.meizizi.saas.module.dish.dto.DishSaveRequest;
import com.meizizi.saas.module.dish.dto.DishStatusRequest;
import com.meizizi.saas.module.dish.dto.DishVO;
import com.meizizi.saas.module.dish.service.DishService;
import jakarta.validation.Valid;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/v1")
public class DishController {

    private final DishService dishService;

    public DishController(DishService dishService) {
        this.dishService = dishService;
    }

    @GetMapping("/dish/categories")
    @PreAuthorize("hasAuthority('dish:category:list')")
    public ApiResponse<List<DishCategoryVO>> categoryTree() {
        return ApiResponse.ok(dishService.categoryTree());
    }

    @PostMapping("/dish/categories")
    @PreAuthorize("hasAuthority('dish:category:create')")
    public ApiResponse<DishCategoryVO> createCategory(
            @Valid @RequestBody DishCategorySaveRequest request) {
        return ApiResponse.ok(dishService.createCategory(request));
    }

    @PutMapping("/dish/categories/{id}")
    @PreAuthorize("hasAuthority('dish:category:update')")
    public ApiResponse<DishCategoryVO> updateCategory(@PathVariable Long id,
                                                      @Valid @RequestBody DishCategorySaveRequest request) {
        return ApiResponse.ok(dishService.updateCategory(id, request));
    }

    @DeleteMapping("/dish/categories/{id}")
    @PreAuthorize("hasAuthority('dish:category:delete')")
    public ApiResponse<Void> deleteCategory(@PathVariable Long id) {
        dishService.deleteCategory(id);
        return ApiResponse.ok();
    }

    @GetMapping("/dishes")
    @PreAuthorize("hasAuthority('dish:list')")
    public ApiResponse<PageResult<DishVO>> page(
            @RequestParam(defaultValue = "1") long pageNum,
            @RequestParam(defaultValue = "10") long pageSize,
            @RequestParam(required = false) Long categoryId,
            @RequestParam(required = false) String keyword,
            @RequestParam(required = false) Integer status,
            @RequestParam(required = false) Integer soldOut) {
        return ApiResponse.ok(dishService.page(pageNum, pageSize, categoryId, keyword, status, soldOut));
    }

    @GetMapping("/dishes/{id}")
    @PreAuthorize("hasAuthority('dish:list')")
    public ApiResponse<DishVO> detail(@PathVariable Long id) {
        return ApiResponse.ok(dishService.detail(id));
    }

    @PostMapping("/dishes")
    @PreAuthorize("hasAuthority('dish:create')")
    public ApiResponse<DishVO> create(@Valid @RequestBody DishSaveRequest request) {
        return ApiResponse.ok(dishService.create(request));
    }

    @PutMapping("/dishes/{id}")
    @PreAuthorize("hasAuthority('dish:update')")
    public ApiResponse<DishVO> update(@PathVariable Long id,
                                      @Valid @RequestBody DishSaveRequest request) {
        return ApiResponse.ok(dishService.update(id, request));
    }

    @PatchMapping("/dishes/{id}/status")
    @PreAuthorize("hasAuthority('dish:status')")
    public ApiResponse<Void> updateStatus(@PathVariable Long id,
                                          @RequestBody DishStatusRequest request) {
        dishService.updateStatus(id, request.status(), request.soldOut());
        return ApiResponse.ok();
    }

    @DeleteMapping("/dishes/{id}")
    @PreAuthorize("hasAuthority('dish:delete')")
    public ApiResponse<Void> delete(@PathVariable Long id) {
        dishService.delete(id);
        return ApiResponse.ok();
    }
}
