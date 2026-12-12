package com.meizizi.saas.module.basic.controller;

import com.meizizi.saas.common.api.ApiResponse;
import com.meizizi.saas.module.basic.dto.TableSaveRequest;
import com.meizizi.saas.module.basic.entity.TblTable;
import com.meizizi.saas.module.basic.service.TableService;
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
@RequestMapping("/api/v1/basic/tables")
public class TableController {

    private final TableService tableService;

    public TableController(TableService tableService) {
        this.tableService = tableService;
    }

    @GetMapping
    @PreAuthorize("hasAuthority('basic:table:list')")
    public ApiResponse<List<TblTable>> list(@RequestParam(required = false) String keyword,
                                            @RequestParam(required = false) Long areaId,
                                            @RequestParam(required = false) Integer status) {
        return ApiResponse.ok(tableService.list(keyword, areaId, status));
    }

    @PostMapping
    @PreAuthorize("hasAuthority('basic:table:create')")
    public ApiResponse<TblTable> create(@Valid @RequestBody TableSaveRequest request) {
        return ApiResponse.ok(tableService.create(request));
    }

    @PutMapping("/{id}")
    @PreAuthorize("hasAuthority('basic:table:update')")
    public ApiResponse<TblTable> update(@PathVariable Long id,
                                        @Valid @RequestBody TableSaveRequest request) {
        return ApiResponse.ok(tableService.update(id, request));
    }

    @DeleteMapping("/{id}")
    @PreAuthorize("hasAuthority('basic:table:delete')")
    public ApiResponse<Void> delete(@PathVariable Long id) {
        tableService.delete(id);
        return ApiResponse.ok();
    }
}
