package com.meizizi.saas.module.basic.controller;

import com.meizizi.saas.common.api.ApiResponse;
import com.meizizi.saas.module.basic.crud.GenericCrudService;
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
import java.util.Map;

/**
 * 基础资料配置类资源的统一入口，权限按资源键动态解析，避免为同构表重复编写接口。
 */
@RestController
@RequestMapping("/api/v1/basic")
public class GenericBasicController {

    private final GenericCrudService crudService;

    public GenericBasicController(GenericCrudService crudService) {
        this.crudService = crudService;
    }

    @GetMapping("/resources/{key}")
    @PreAuthorize("hasAuthority(@basicResourceRegistry.perm(#key, 'list'))")
    public ApiResponse<List<Map<String, Object>>> list(@PathVariable String key,
                                                       @RequestParam(required = false) String keyword,
                                                       @RequestParam(required = false) Integer status) {
        return ApiResponse.ok(crudService.list(key, keyword, status));
    }

    @PostMapping("/resources/{key}")
    @PreAuthorize("hasAuthority(@basicResourceRegistry.perm(#key, 'create'))")
    public ApiResponse<Map<String, Object>> create(@PathVariable String key,
                                                   @RequestBody Map<String, Object> body) {
        return ApiResponse.ok(crudService.create(key, body));
    }

    @PutMapping("/resources/{key}/{id}")
    @PreAuthorize("hasAuthority(@basicResourceRegistry.perm(#key, 'update'))")
    public ApiResponse<Map<String, Object>> update(@PathVariable String key, @PathVariable Long id,
                                                   @RequestBody Map<String, Object> body) {
        return ApiResponse.ok(crudService.update(key, id, body));
    }

    @DeleteMapping("/resources/{key}/{id}")
    @PreAuthorize("hasAuthority(@basicResourceRegistry.perm(#key, 'delete'))")
    public ApiResponse<Void> delete(@PathVariable String key, @PathVariable Long id) {
        crudService.delete(key, id);
        return ApiResponse.ok();
    }

    @GetMapping("/forms/{key}")
    @PreAuthorize("hasAuthority(@basicResourceRegistry.perm(#key, 'list'))")
    public ApiResponse<Map<String, Object>> getForm(@PathVariable String key) {
        return ApiResponse.ok(crudService.getForm(key));
    }

    @PutMapping("/forms/{key}")
    @PreAuthorize("hasAuthority(@basicResourceRegistry.perm(#key, 'update'))")
    public ApiResponse<Map<String, Object>> saveForm(@PathVariable String key,
                                                     @RequestBody Map<String, Object> body) {
        return ApiResponse.ok(crudService.saveForm(key, body));
    }
}
