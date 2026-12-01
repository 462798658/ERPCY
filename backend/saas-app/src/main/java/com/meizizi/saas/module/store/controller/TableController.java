package com.meizizi.saas.module.store.controller;

import com.meizizi.saas.common.api.ApiResponse;
import com.meizizi.saas.common.api.PageResult;
import com.meizizi.saas.module.store.dto.TableAreaSaveRequest;
import com.meizizi.saas.module.store.dto.TableAreaVO;
import com.meizizi.saas.module.store.dto.TableBatchRequest;
import com.meizizi.saas.module.store.dto.TableSaveRequest;
import com.meizizi.saas.module.store.dto.TableStatusRequest;
import com.meizizi.saas.module.store.dto.TableVO;
import com.meizizi.saas.module.store.service.TableService;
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
public class TableController {

    private final TableService tableService;

    public TableController(TableService tableService) {
        this.tableService = tableService;
    }

    @GetMapping("/table-areas")
    @PreAuthorize("hasAuthority('table:list')")
    public ApiResponse<List<TableAreaVO>> listAreas(
            @RequestParam(required = false) Long storeId) {
        return ApiResponse.ok(tableService.listAreas(storeId));
    }

    @PostMapping("/table-areas")
    @PreAuthorize("hasAuthority('table:create')")
    public ApiResponse<TableAreaVO> createArea(@Valid @RequestBody TableAreaSaveRequest request) {
        return ApiResponse.ok(tableService.createArea(request));
    }

    @PutMapping("/table-areas/{id}")
    @PreAuthorize("hasAuthority('table:update')")
    public ApiResponse<TableAreaVO> updateArea(@PathVariable Long id,
                                               @Valid @RequestBody TableAreaSaveRequest request) {
        return ApiResponse.ok(tableService.updateArea(id, request));
    }

    @DeleteMapping("/table-areas/{id}")
    @PreAuthorize("hasAuthority('table:delete')")
    public ApiResponse<Void> deleteArea(@PathVariable Long id) {
        tableService.deleteArea(id);
        return ApiResponse.ok();
    }

    @GetMapping("/tables")
    @PreAuthorize("hasAuthority('table:list')")
    public ApiResponse<PageResult<TableVO>> page(
            @RequestParam(defaultValue = "1") long pageNum,
            @RequestParam(defaultValue = "20") long pageSize,
            @RequestParam(required = false) Long storeId,
            @RequestParam(required = false) Long areaId,
            @RequestParam(required = false) String keyword,
            @RequestParam(required = false) Integer status) {
        return ApiResponse.ok(tableService.page(pageNum, pageSize, storeId, areaId, keyword, status));
    }

    @PostMapping("/tables")
    @PreAuthorize("hasAuthority('table:create')")
    public ApiResponse<TableVO> create(@Valid @RequestBody TableSaveRequest request) {
        return ApiResponse.ok(tableService.create(request));
    }

    @PostMapping("/tables/batch")
    @PreAuthorize("hasAuthority('table:batch')")
    public ApiResponse<Integer> batchCreate(@Valid @RequestBody TableBatchRequest request) {
        return ApiResponse.ok(tableService.batchCreate(request));
    }

    @PutMapping("/tables/{id}")
    @PreAuthorize("hasAuthority('table:update')")
    public ApiResponse<TableVO> update(@PathVariable Long id,
                                       @Valid @RequestBody TableSaveRequest request) {
        return ApiResponse.ok(tableService.update(id, request));
    }

    @PatchMapping("/tables/{id}/status")
    @PreAuthorize("hasAuthority('table:update')")
    public ApiResponse<Void> updateStatus(@PathVariable Long id,
                                          @RequestBody TableStatusRequest request) {
        tableService.updateStatus(id, request.status());
        return ApiResponse.ok();
    }

    @DeleteMapping("/tables/{id}")
    @PreAuthorize("hasAuthority('table:delete')")
    public ApiResponse<Void> delete(@PathVariable Long id) {
        tableService.delete(id);
        return ApiResponse.ok();
    }
}
