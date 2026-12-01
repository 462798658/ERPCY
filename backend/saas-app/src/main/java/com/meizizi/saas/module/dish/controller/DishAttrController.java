package com.meizizi.saas.module.dish.controller;

import com.meizizi.saas.common.api.ApiResponse;
import com.meizizi.saas.module.dish.dto.AttrGroupSaveRequest;
import com.meizizi.saas.module.dish.dto.AttrGroupVO;
import com.meizizi.saas.module.dish.dto.UnitSaveRequest;
import com.meizizi.saas.module.dish.dto.UnitVO;
import com.meizizi.saas.module.dish.service.DishAttrService;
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
@RequestMapping("/api/v1")
public class DishAttrController {

    private final DishAttrService dishAttrService;

    public DishAttrController(DishAttrService dishAttrService) {
        this.dishAttrService = dishAttrService;
    }

    @GetMapping("/dish-attr/groups")
    @PreAuthorize("hasAuthority('dish:attr:list')")
    public ApiResponse<List<AttrGroupVO>> listGroups(@RequestParam String type) {
        return ApiResponse.ok(dishAttrService.listGroups(type));
    }

    @PostMapping("/dish-attr/groups")
    @PreAuthorize("hasAuthority('dish:attr:manage')")
    public ApiResponse<AttrGroupVO> createGroup(@Valid @RequestBody AttrGroupSaveRequest request) {
        return ApiResponse.ok(dishAttrService.createGroup(request));
    }

    @PutMapping("/dish-attr/groups/{id}")
    @PreAuthorize("hasAuthority('dish:attr:manage')")
    public ApiResponse<AttrGroupVO> updateGroup(@PathVariable Long id,
                                                @Valid @RequestBody AttrGroupSaveRequest request) {
        return ApiResponse.ok(dishAttrService.updateGroup(id, request));
    }

    @DeleteMapping("/dish-attr/groups/{id}")
    @PreAuthorize("hasAuthority('dish:attr:manage')")
    public ApiResponse<Void> deleteGroup(@PathVariable Long id) {
        dishAttrService.deleteGroup(id);
        return ApiResponse.ok();
    }

    @GetMapping("/units")
    @PreAuthorize("hasAuthority('dish:attr:list')")
    public ApiResponse<List<UnitVO>> listUnits() {
        return ApiResponse.ok(dishAttrService.listUnits());
    }

    @PostMapping("/units")
    @PreAuthorize("hasAuthority('dish:unit:manage')")
    public ApiResponse<UnitVO> createUnit(@Valid @RequestBody UnitSaveRequest request) {
        return ApiResponse.ok(dishAttrService.createUnit(request));
    }

    @PutMapping("/units/{id}")
    @PreAuthorize("hasAuthority('dish:unit:manage')")
    public ApiResponse<UnitVO> updateUnit(@PathVariable Long id,
                                          @Valid @RequestBody UnitSaveRequest request) {
        return ApiResponse.ok(dishAttrService.updateUnit(id, request));
    }

    @DeleteMapping("/units/{id}")
    @PreAuthorize("hasAuthority('dish:unit:manage')")
    public ApiResponse<Void> deleteUnit(@PathVariable Long id) {
        dishAttrService.deleteUnit(id);
        return ApiResponse.ok();
    }
}
