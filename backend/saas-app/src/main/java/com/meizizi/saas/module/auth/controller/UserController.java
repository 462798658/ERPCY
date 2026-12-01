package com.meizizi.saas.module.auth.controller;

import com.meizizi.saas.common.api.ApiResponse;
import com.meizizi.saas.common.api.PageResult;
import com.meizizi.saas.module.auth.dto.ResetPasswordRequest;
import com.meizizi.saas.module.auth.dto.UserCreateRequest;
import com.meizizi.saas.module.auth.dto.UserStatusRequest;
import com.meizizi.saas.module.auth.dto.UserUpdateRequest;
import com.meizizi.saas.module.auth.dto.UserVO;
import com.meizizi.saas.module.auth.service.UserService;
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

@RestController
@RequestMapping("/api/v1/users")
public class UserController {

    private final UserService userService;

    public UserController(UserService userService) {
        this.userService = userService;
    }

    @GetMapping
    @PreAuthorize("hasAuthority('system:user:list')")
    public ApiResponse<PageResult<UserVO>> page(
            @RequestParam(defaultValue = "1") long pageNum,
            @RequestParam(defaultValue = "10") long pageSize,
            @RequestParam(required = false) String keyword,
            @RequestParam(required = false) Integer status) {
        return ApiResponse.ok(userService.page(pageNum, pageSize, keyword, status));
    }

    @PostMapping
    @PreAuthorize("hasAuthority('system:user:create')")
    public ApiResponse<UserVO> create(@Valid @RequestBody UserCreateRequest request) {
        return ApiResponse.ok(userService.create(request));
    }

    @PutMapping("/{id}")
    @PreAuthorize("hasAuthority('system:user:update')")
    public ApiResponse<UserVO> update(@PathVariable Long id,
                                      @RequestBody UserUpdateRequest request) {
        return ApiResponse.ok(userService.update(id, request));
    }

    @DeleteMapping("/{id}")
    @PreAuthorize("hasAuthority('system:user:delete')")
    public ApiResponse<Void> delete(@PathVariable Long id) {
        userService.delete(id);
        return ApiResponse.ok();
    }

    @PatchMapping("/{id}/status")
    @PreAuthorize("hasAuthority('system:user:update')")
    public ApiResponse<Void> updateStatus(@PathVariable Long id,
                                          @Valid @RequestBody UserStatusRequest request) {
        userService.updateStatus(id, request.status());
        return ApiResponse.ok();
    }

    @PostMapping("/{id}/reset-password")
    @PreAuthorize("hasAuthority('system:user:reset')")
    public ApiResponse<Void> resetPassword(@PathVariable Long id,
                                           @RequestBody(required = false) ResetPasswordRequest request) {
        userService.resetPassword(id, request == null ? new ResetPasswordRequest(null) : request);
        return ApiResponse.ok();
    }
}
