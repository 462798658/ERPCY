package com.meizizi.saas.module.auth.controller;

import com.meizizi.saas.common.api.ApiResponse;
import com.meizizi.saas.module.auth.dto.RoleMenuRequest;
import com.meizizi.saas.module.auth.dto.RoleSaveRequest;
import com.meizizi.saas.module.auth.dto.RoleVO;
import com.meizizi.saas.module.auth.service.RoleService;
import jakarta.validation.Valid;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/v1/roles")
public class RoleController {

    private final RoleService roleService;

    public RoleController(RoleService roleService) {
        this.roleService = roleService;
    }

    @GetMapping
    @PreAuthorize("hasAuthority('system:role:list')")
    public ApiResponse<List<RoleVO>> list() {
        return ApiResponse.ok(roleService.list());
    }

    @PostMapping
    @PreAuthorize("hasAuthority('system:role:create')")
    public ApiResponse<RoleVO> create(@Valid @RequestBody RoleSaveRequest request) {
        return ApiResponse.ok(roleService.create(request));
    }

    @PutMapping("/{id}")
    @PreAuthorize("hasAuthority('system:role:update')")
    public ApiResponse<RoleVO> update(@PathVariable Long id,
                                      @Valid @RequestBody RoleSaveRequest request) {
        return ApiResponse.ok(roleService.update(id, request));
    }

    @DeleteMapping("/{id}")
    @PreAuthorize("hasAuthority('system:role:delete')")
    public ApiResponse<Void> delete(@PathVariable Long id) {
        roleService.delete(id);
        return ApiResponse.ok();
    }

    @GetMapping("/{id}/menus")
    @PreAuthorize("hasAuthority('system:role:list')")
    public ApiResponse<List<Long>> menuIds(@PathVariable Long id) {
        return ApiResponse.ok(roleService.getMenuIds(id));
    }

    @PutMapping("/{id}/menus")
    @PreAuthorize("hasAuthority('system:role:assign')")
    public ApiResponse<Void> assignMenus(@PathVariable Long id,
                                         @RequestBody RoleMenuRequest request) {
        roleService.assignMenus(id, request.menuIds());
        return ApiResponse.ok();
    }
}
