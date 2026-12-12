package com.meizizi.saas.module.basic.controller;

import com.meizizi.saas.common.api.ApiResponse;
import com.meizizi.saas.module.basic.dto.AreaSaveRequest;
import com.meizizi.saas.module.basic.entity.TblArea;
import com.meizizi.saas.module.basic.service.TableAreaService;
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
@RequestMapping("/api/v1/basic/table-areas")
public class TableAreaController {

    private final TableAreaService tableAreaService;

    public TableAreaController(TableAreaService tableAreaService) {
        this.tableAreaService = tableAreaService;
    }

    @GetMapping
    @PreAuthorize("hasAuthority('basic:tableArea:list')")
    public ApiResponse<List<TblArea>> list(@RequestParam(required = false) String keyword,
                                           @RequestParam(required = false) Integer status) {
        return ApiResponse.ok(tableAreaService.list(keyword, status));
    }

    @PostMapping
    @PreAuthorize("hasAuthority('basic:tableArea:create')")
    public ApiResponse<TblArea> create(@Valid @RequestBody AreaSaveRequest request) {
        return ApiResponse.ok(tableAreaService.create(request));
    }

    @PutMapping("/{id}")
    @PreAuthorize("hasAuthority('basic:tableArea:update')")
    public ApiResponse<TblArea> update(@PathVariable Long id,
                                       @Valid @RequestBody AreaSaveRequest request) {
        return ApiResponse.ok(tableAreaService.update(id, request));
    }

    @DeleteMapping("/{id}")
    @PreAuthorize("hasAuthority('basic:tableArea:delete')")
    public ApiResponse<Void> delete(@PathVariable Long id) {
        tableAreaService.delete(id);
        return ApiResponse.ok();
    }
}
