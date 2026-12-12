package com.meizizi.saas.module.basic.service;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.meizizi.saas.common.error.BizException;
import com.meizizi.saas.common.error.ErrorCode;
import com.meizizi.saas.module.basic.dto.TableSaveRequest;
import com.meizizi.saas.module.basic.entity.TblArea;
import com.meizizi.saas.module.basic.entity.TblTable;
import com.meizizi.saas.module.basic.mapper.TblAreaMapper;
import com.meizizi.saas.module.basic.mapper.TblTableMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.List;

@Service
public class TableService {

    private final TblTableMapper tableMapper;
    private final TblAreaMapper areaMapper;

    public TableService(TblTableMapper tableMapper, TblAreaMapper areaMapper) {
        this.tableMapper = tableMapper;
        this.areaMapper = areaMapper;
    }

    public List<TblTable> list(String keyword, Long areaId, Integer status) {
        Long storeId = TableAreaService.requireStoreId();
        var query = Wrappers.<TblTable>lambdaQuery().eq(TblTable::getStoreId, storeId);
        if (keyword != null && !keyword.isBlank()) {
            String like = keyword.trim();
            query.and(w -> w.like(TblTable::getTableName, like).or().like(TblTable::getTableNo, like));
        }
        if (areaId != null) {
            query.eq(TblTable::getAreaId, areaId);
        }
        if (status != null) {
            query.eq(TblTable::getStatus, status);
        }
        query.orderByAsc(TblTable::getSortNo).orderByAsc(TblTable::getId);
        return tableMapper.selectList(query);
    }

    @Transactional(rollbackFor = Exception.class)
    public TblTable create(TableSaveRequest request) {
        Long storeId = TableAreaService.requireStoreId();
        requireArea(request.areaId(), storeId);
        assertTableNoAvailable(storeId, request.tableNo().trim(), null);
        TblTable table = new TblTable();
        table.setStoreId(storeId);
        table.setTableStatus(0);
        table.setCurrentSessionId(0L);
        apply(table, request);
        tableMapper.insert(table);
        return table;
    }

    @Transactional(rollbackFor = Exception.class)
    public TblTable update(Long id, TableSaveRequest request) {
        Long storeId = TableAreaService.requireStoreId();
        TblTable table = require(id, storeId);
        requireArea(request.areaId(), storeId);
        assertTableNoAvailable(storeId, request.tableNo().trim(), id);
        apply(table, request);
        tableMapper.updateById(table);
        return table;
    }

    @Transactional(rollbackFor = Exception.class)
    public void delete(Long id) {
        Long storeId = TableAreaService.requireStoreId();
        TblTable table = require(id, storeId);
        if (table.getTableStatus() != null && table.getTableStatus() != 0) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "桌台正在使用中，不能删除");
        }
        tableMapper.deleteById(id);
    }

    private void apply(TblTable table, TableSaveRequest request) {
        table.setAreaId(request.areaId());
        table.setTableNo(request.tableNo().trim());
        table.setTableName(request.tableName().trim());
        table.setTableType(request.tableType() == null ? 1 : request.tableType());
        table.setSeatCount(request.seatCount() == null ? 0 : request.seatCount());
        table.setMinConsumeAmount(request.minConsumeAmount() == null
                ? BigDecimal.ZERO : request.minConsumeAmount());
        table.setServiceFeeRate(request.serviceFeeRate() == null
                ? BigDecimal.ZERO : request.serviceFeeRate());
        table.setQrCode("");
        table.setIsTempTable(0);
        table.setSortNo(request.sortNo() == null ? 0 : request.sortNo());
        table.setStatus(request.status() == null ? 1 : request.status());
        table.setRemark(request.remark() == null ? "" : request.remark().trim());
    }

    private void requireArea(Long areaId, Long storeId) {
        Long exists = areaMapper.selectCount(Wrappers.<TblArea>lambdaQuery()
                .eq(TblArea::getId, areaId)
                .eq(TblArea::getStoreId, storeId));
        if (exists == null || exists == 0) {
            throw new BizException(ErrorCode.PARAM_INVALID.getCode(), "所选桌台区域不存在");
        }
    }

    private void assertTableNoAvailable(Long storeId, String tableNo, Long excludeId) {
        var query = Wrappers.<TblTable>lambdaQuery()
                .eq(TblTable::getStoreId, storeId)
                .eq(TblTable::getTableNo, tableNo);
        if (excludeId != null) {
            query.ne(TblTable::getId, excludeId);
        }
        Long exists = tableMapper.selectCount(query);
        if (exists != null && exists > 0) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "桌台编号已存在");
        }
    }

    private TblTable require(Long id, Long storeId) {
        TblTable table = tableMapper.selectOne(Wrappers.<TblTable>lambdaQuery()
                .eq(TblTable::getId, id)
                .eq(TblTable::getStoreId, storeId));
        if (table == null) {
            throw new BizException(ErrorCode.NOT_FOUND.getCode(), "桌台不存在");
        }
        return table;
    }
}
