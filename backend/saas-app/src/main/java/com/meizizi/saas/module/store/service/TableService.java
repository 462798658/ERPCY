package com.meizizi.saas.module.store.service;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.meizizi.saas.common.api.PageResult;
import com.meizizi.saas.common.error.BizException;
import com.meizizi.saas.common.error.ErrorCode;
import com.meizizi.saas.module.store.dto.TableAreaSaveRequest;
import com.meizizi.saas.module.store.dto.TableAreaVO;
import com.meizizi.saas.module.store.dto.TableBatchRequest;
import com.meizizi.saas.module.store.dto.TableSaveRequest;
import com.meizizi.saas.module.store.dto.TableVO;
import com.meizizi.saas.module.store.entity.BizStore;
import com.meizizi.saas.module.store.entity.BizTable;
import com.meizizi.saas.module.store.entity.BizTableArea;
import com.meizizi.saas.module.store.mapper.BizStoreMapper;
import com.meizizi.saas.module.store.mapper.BizTableAreaMapper;
import com.meizizi.saas.module.store.mapper.BizTableMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

@Service
public class TableService {

    private final BizStoreMapper storeMapper;
    private final BizTableAreaMapper areaMapper;
    private final BizTableMapper tableMapper;
    private final StoreScopeService storeScopeService;

    public TableService(BizStoreMapper storeMapper,
                        BizTableAreaMapper areaMapper,
                        BizTableMapper tableMapper,
                        StoreScopeService storeScopeService) {
        this.storeMapper = storeMapper;
        this.areaMapper = areaMapper;
        this.tableMapper = tableMapper;
        this.storeScopeService = storeScopeService;
    }

    public List<TableAreaVO> listAreas(Long storeId) {
        var query = Wrappers.<BizTableArea>lambdaQuery();
        if (storeId != null) {
            storeScopeService.assertAccess(storeId);
            query.eq(BizTableArea::getStoreId, storeId);
        } else if (!storeScopeService.hasAllScope()) {
            List<Long> storeIds = storeScopeService.visibleStoreIds();
            if (storeIds.isEmpty()) {
                return List.of();
            }
            query.in(BizTableArea::getStoreId, storeIds);
        }
        query.orderByAsc(BizTableArea::getSortNo).orderByAsc(BizTableArea::getId);
        return areaMapper.selectList(query).stream().map(this::toAreaVO).toList();
    }

    @Transactional(rollbackFor = Exception.class)
    public TableAreaVO createArea(TableAreaSaveRequest request) {
        requireStore(request.storeId());
        storeScopeService.assertAccess(request.storeId());
        assertAreaNameAvailable(request.storeId(), request.name().trim(), null);
        BizTableArea area = new BizTableArea();
        area.setStoreId(request.storeId());
        area.setName(request.name().trim());
        area.setSortNo(request.sortNo() == null ? 0 : request.sortNo());
        area.setStatus(request.status() == null ? 1 : request.status());
        areaMapper.insert(area);
        return toAreaVO(area);
    }

    @Transactional(rollbackFor = Exception.class)
    public TableAreaVO updateArea(Long id, TableAreaSaveRequest request) {
        BizTableArea area = requireArea(id);
        storeScopeService.assertAccess(area.getStoreId());
        assertAreaNameAvailable(area.getStoreId(), request.name().trim(), id);
        area.setName(request.name().trim());
        area.setSortNo(request.sortNo() == null ? 0 : request.sortNo());
        if (request.status() != null) {
            area.setStatus(request.status());
        }
        areaMapper.updateById(area);
        return toAreaVO(area);
    }

    @Transactional(rollbackFor = Exception.class)
    public void deleteArea(Long id) {
        BizTableArea area = requireArea(id);
        storeScopeService.assertAccess(area.getStoreId());
        Long count = tableMapper.selectCount(
                Wrappers.<BizTable>lambdaQuery().eq(BizTable::getAreaId, id));
        if (count != null && count > 0) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "区域内存在桌台，请先清理");
        }
        areaMapper.deletePhysically(id);
    }

    public PageResult<TableVO> page(long pageNum, long pageSize, Long storeId, Long areaId,
                                    String keyword, Integer status) {
        long current = Math.max(pageNum, 1);
        long size = Math.min(Math.max(pageSize, 1), 200);
        var query = Wrappers.<BizTable>lambdaQuery();
        if (storeId != null) {
            storeScopeService.assertAccess(storeId);
            query.eq(BizTable::getStoreId, storeId);
        } else if (!storeScopeService.hasAllScope()) {
            List<Long> storeIds = storeScopeService.visibleStoreIds();
            if (storeIds.isEmpty()) {
                return new PageResult<>(current, size, 0, List.of());
            }
            query.in(BizTable::getStoreId, storeIds);
        }
        if (areaId != null) {
            query.eq(BizTable::getAreaId, areaId);
        }
        if (keyword != null && !keyword.isBlank()) {
            String like = keyword.trim();
            query.and(wrapper -> wrapper.like(BizTable::getTableNo, like)
                    .or()
                    .like(BizTable::getName, like));
        }
        if (status != null) {
            query.eq(BizTable::getStatus, status);
        }
        query.orderByAsc(BizTable::getStoreId).orderByAsc(BizTable::getTableNo);
        Page<BizTable> result = tableMapper.selectPage(new Page<>(current, size), query);
        Map<Long, String> areaNames = areaNameMap(result.getRecords().stream()
                .map(BizTable::getAreaId).filter(java.util.Objects::nonNull).distinct().toList());
        return new PageResult<>(result.getCurrent(), result.getSize(), result.getTotal(),
                result.getRecords().stream().map(table -> toVO(table, areaNames)).toList());
    }

    @Transactional(rollbackFor = Exception.class)
    public TableVO create(TableSaveRequest request) {
        requireStore(request.storeId());
        storeScopeService.assertAccess(request.storeId());
        validateArea(request.areaId(), request.storeId());
        String tableNo = request.tableNo().trim();
        assertTableNoAvailable(request.storeId(), tableNo, null);
        BizTable table = new BizTable();
        table.setStoreId(request.storeId());
        table.setAreaId(request.areaId());
        table.setTableNo(tableNo);
        table.setName(request.name());
        table.setSeats(request.seats() == null ? 4 : request.seats());
        table.setQrCode(buildQrCode(request.storeId(), tableNo));
        table.setStatus(request.status() == null ? 1 : request.status());
        tableMapper.insert(table);
        Map<Long, String> areaNames = request.areaId() == null
                ? Map.of() : areaNameMap(List.of(request.areaId()));
        return toVO(table, areaNames);
    }

    @Transactional(rollbackFor = Exception.class)
    public int batchCreate(TableBatchRequest request) {
        requireStore(request.storeId());
        storeScopeService.assertAccess(request.storeId());
        validateArea(request.areaId(), request.storeId());
        int start = request.startNo();
        int count = request.count();
        for (int i = 0; i < count; i++) {
            String tableNo = request.prefix().trim() + (start + i);
            assertTableNoAvailable(request.storeId(), tableNo, null);
        }
        int seats = request.seats() == null ? 4 : request.seats();
        for (int i = 0; i < count; i++) {
            String tableNo = request.prefix().trim() + (start + i);
            BizTable table = new BizTable();
            table.setStoreId(request.storeId());
            table.setAreaId(request.areaId());
            table.setTableNo(tableNo);
            table.setName(tableNo);
            table.setSeats(seats);
            table.setQrCode(buildQrCode(request.storeId(), tableNo));
            table.setStatus(1);
            tableMapper.insert(table);
        }
        return count;
    }

    @Transactional(rollbackFor = Exception.class)
    public TableVO update(Long id, TableSaveRequest request) {
        BizTable table = requireTable(id);
        storeScopeService.assertAccess(table.getStoreId());
        validateArea(request.areaId(), table.getStoreId());
        String tableNo = request.tableNo().trim();
        assertTableNoAvailable(table.getStoreId(), tableNo, id);
        table.setAreaId(request.areaId());
        table.setTableNo(tableNo);
        table.setName(request.name());
        table.setSeats(request.seats() == null ? 4 : request.seats());
        table.setQrCode(buildQrCode(table.getStoreId(), tableNo));
        if (request.status() != null) {
            table.setStatus(request.status());
        }
        tableMapper.updateById(table);
        return toVO(table, areaNameMap(table.getAreaId() == null
                ? List.of() : List.of(table.getAreaId())));
    }

    public void updateStatus(Long id, Integer status) {
        if (status == null) {
            throw new BizException(ErrorCode.PARAM_INVALID.getCode(), "状态不能为空");
        }
        BizTable table = requireTable(id);
        storeScopeService.assertAccess(table.getStoreId());
        table.setStatus(status);
        tableMapper.updateById(table);
    }

    @Transactional(rollbackFor = Exception.class)
    public void delete(Long id) {
        BizTable table = requireTable(id);
        storeScopeService.assertAccess(table.getStoreId());
        tableMapper.deletePhysically(id);
    }

    private void validateArea(Long areaId, Long storeId) {
        if (areaId == null) {
            return;
        }
        BizTableArea area = areaMapper.selectById(areaId);
        if (area == null || !area.getStoreId().equals(storeId)) {
            throw new BizException(ErrorCode.PARAM_INVALID.getCode(), "区域不存在或不属于该门店");
        }
    }

    private void assertAreaNameAvailable(Long storeId, String name, Long excludeId) {
        var query = Wrappers.<BizTableArea>lambdaQuery()
                .eq(BizTableArea::getStoreId, storeId)
                .eq(BizTableArea::getName, name);
        if (excludeId != null) {
            query.ne(BizTableArea::getId, excludeId);
        }
        Long exists = areaMapper.selectCount(query);
        if (exists != null && exists > 0) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "同一门店下区域名称已存在");
        }
    }

    private void assertTableNoAvailable(Long storeId, String tableNo, Long excludeId) {
        var query = Wrappers.<BizTable>lambdaQuery()
                .eq(BizTable::getStoreId, storeId)
                .eq(BizTable::getTableNo, tableNo);
        if (excludeId != null) {
            query.ne(BizTable::getId, excludeId);
        }
        Long exists = tableMapper.selectCount(query);
        if (exists != null && exists > 0) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "桌台号「" + tableNo + "」已存在");
        }
    }

    private void requireStore(Long storeId) {
        BizStore store = storeMapper.selectById(storeId);
        if (store == null) {
            throw new BizException(ErrorCode.NOT_FOUND.getCode(), "门店不存在");
        }
    }

    private BizTableArea requireArea(Long id) {
        BizTableArea area = areaMapper.selectById(id);
        if (area == null) {
            throw new BizException(ErrorCode.NOT_FOUND.getCode(), "桌台区域不存在");
        }
        return area;
    }

    private BizTable requireTable(Long id) {
        BizTable table = tableMapper.selectById(id);
        if (table == null) {
            throw new BizException(ErrorCode.NOT_FOUND.getCode(), "桌台不存在");
        }
        return table;
    }

    private Map<Long, String> areaNameMap(List<Long> areaIds) {
        Map<Long, String> names = new HashMap<>();
        if (areaIds.isEmpty()) {
            return names;
        }
        areaMapper.selectBatchIds(areaIds).forEach(area -> names.put(area.getId(), area.getName()));
        return names;
    }

    private String buildQrCode(Long storeId, String tableNo) {
        return "XL-TABLE:" + storeId + ":" + tableNo;
    }

    private TableAreaVO toAreaVO(BizTableArea area) {
        return new TableAreaVO(area.getId(), area.getStoreId(), area.getName(),
                area.getSortNo(), area.getStatus());
    }

    private TableVO toVO(BizTable table, Map<Long, String> areaNames) {
        return new TableVO(table.getId(), table.getStoreId(), table.getAreaId(),
                table.getAreaId() == null ? null : areaNames.get(table.getAreaId()),
                table.getTableNo(), table.getName(), table.getSeats(), table.getQrCode(),
                table.getStatus());
    }
}
