package com.meizizi.saas.module.basic.service;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.meizizi.saas.common.error.BizException;
import com.meizizi.saas.common.error.ErrorCode;
import com.meizizi.saas.framework.tenant.TenantContext;
import com.meizizi.saas.module.basic.dto.AreaSaveRequest;
import com.meizizi.saas.module.basic.entity.TblArea;
import com.meizizi.saas.module.basic.entity.TblTable;
import com.meizizi.saas.module.basic.mapper.TblAreaMapper;
import com.meizizi.saas.module.basic.mapper.TblTableMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
public class TableAreaService {

    private final TblAreaMapper areaMapper;
    private final TblTableMapper tableMapper;

    public TableAreaService(TblAreaMapper areaMapper, TblTableMapper tableMapper) {
        this.areaMapper = areaMapper;
        this.tableMapper = tableMapper;
    }

    public List<TblArea> list(String keyword, Integer status) {
        Long storeId = requireStoreId();
        var query = Wrappers.<TblArea>lambdaQuery().eq(TblArea::getStoreId, storeId);
        if (keyword != null && !keyword.isBlank()) {
            String like = keyword.trim();
            query.and(w -> w.like(TblArea::getAreaName, like).or().like(TblArea::getAreaNo, like));
        }
        if (status != null) {
            query.eq(TblArea::getStatus, status);
        }
        query.orderByAsc(TblArea::getSortNo).orderByAsc(TblArea::getId);
        return areaMapper.selectList(query);
    }

    @Transactional(rollbackFor = Exception.class)
    public TblArea create(AreaSaveRequest request) {
        Long storeId = requireStoreId();
        assertAreaNoAvailable(storeId, request.areaNo().trim(), null);
        TblArea area = new TblArea();
        area.setStoreId(storeId);
        apply(area, request);
        areaMapper.insert(area);
        return area;
    }

    @Transactional(rollbackFor = Exception.class)
    public TblArea update(Long id, AreaSaveRequest request) {
        Long storeId = requireStoreId();
        TblArea area = require(id, storeId);
        assertAreaNoAvailable(storeId, request.areaNo().trim(), id);
        apply(area, request);
        areaMapper.updateById(area);
        return area;
    }

    @Transactional(rollbackFor = Exception.class)
    public void delete(Long id) {
        Long storeId = requireStoreId();
        require(id, storeId);
        Long tables = tableMapper.selectCount(Wrappers.<TblTable>lambdaQuery()
                .eq(TblTable::getStoreId, storeId)
                .eq(TblTable::getAreaId, id));
        if (tables != null && tables > 0) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "该区域下仍有桌台，请先删除桌台");
        }
        areaMapper.deleteById(id);
    }

    private void apply(TblArea area, AreaSaveRequest request) {
        area.setAreaNo(request.areaNo().trim());
        area.setAreaName(request.areaName().trim());
        area.setFloorNo(request.floorNo() == null ? "" : request.floorNo().trim());
        area.setAreaType(request.areaType() == null ? 1 : request.areaType());
        area.setSeatCount(request.seatCount() == null ? 0 : request.seatCount());
        area.setIsShowMap(request.isShowMap() == null ? 1 : request.isShowMap());
        area.setSortNo(request.sortNo() == null ? 0 : request.sortNo());
        area.setStatus(request.status() == null ? 1 : request.status());
        area.setRemark(request.remark() == null ? "" : request.remark().trim());
    }

    private void assertAreaNoAvailable(Long storeId, String areaNo, Long excludeId) {
        var query = Wrappers.<TblArea>lambdaQuery()
                .eq(TblArea::getStoreId, storeId)
                .eq(TblArea::getAreaNo, areaNo);
        if (excludeId != null) {
            query.ne(TblArea::getId, excludeId);
        }
        Long exists = areaMapper.selectCount(query);
        if (exists != null && exists > 0) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "区域编码已存在");
        }
    }

    private TblArea require(Long id, Long storeId) {
        TblArea area = areaMapper.selectOne(Wrappers.<TblArea>lambdaQuery()
                .eq(TblArea::getId, id)
                .eq(TblArea::getStoreId, storeId));
        if (area == null) {
            throw new BizException(ErrorCode.NOT_FOUND.getCode(), "桌台区域不存在");
        }
        return area;
    }

    static Long requireStoreId() {
        Long storeId = TenantContext.getCurrentStoreId();
        if (storeId == null) {
            throw new BizException(ErrorCode.PARAM_INVALID.getCode(), "请先在顶部选择门店");
        }
        return storeId;
    }
}
