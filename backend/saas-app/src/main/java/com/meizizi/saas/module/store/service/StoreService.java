package com.meizizi.saas.module.store.service;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.meizizi.saas.common.api.PageResult;
import com.meizizi.saas.common.error.BizException;
import com.meizizi.saas.common.error.ErrorCode;
import com.meizizi.saas.framework.tenant.TenantContext;
import com.meizizi.saas.module.auth.entity.SysRole;
import com.meizizi.saas.module.auth.entity.SysUser;
import com.meizizi.saas.module.auth.mapper.SysUserMapper;
import com.meizizi.saas.module.auth.mapper.SysUserStoreMapper;
import com.meizizi.saas.module.auth.service.UserPermissionService;
import com.meizizi.saas.module.store.dto.StoreDetailVO;
import com.meizizi.saas.module.store.dto.StoreSaveRequest;
import com.meizizi.saas.module.store.dto.StoreVO;
import com.meizizi.saas.module.store.entity.BizStore;
import com.meizizi.saas.module.store.entity.BizTable;
import com.meizizi.saas.module.store.entity.BizTableArea;
import com.meizizi.saas.module.store.mapper.BizStoreMapper;
import com.meizizi.saas.module.store.mapper.BizTableAreaMapper;
import com.meizizi.saas.module.store.mapper.BizTableMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.time.format.DateTimeParseException;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;

@Service
public class StoreService {

    private static final DateTimeFormatter TIME_FORMATTER = DateTimeFormatter.ofPattern("HH:mm");

    private final SysUserMapper userMapper;
    private final SysUserStoreMapper userStoreMapper;
    private final UserPermissionService permissionService;
    private final BizStoreMapper storeMapper;
    private final BizTableAreaMapper tableAreaMapper;
    private final BizTableMapper tableMapper;
    private final StoreScopeService storeScopeService;

    public StoreService(SysUserMapper userMapper,
                        SysUserStoreMapper userStoreMapper,
                        UserPermissionService permissionService,
                        BizStoreMapper storeMapper,
                        BizTableAreaMapper tableAreaMapper,
                        BizTableMapper tableMapper,
                        StoreScopeService storeScopeService) {
        this.userMapper = userMapper;
        this.userStoreMapper = userStoreMapper;
        this.permissionService = permissionService;
        this.storeMapper = storeMapper;
        this.tableAreaMapper = tableAreaMapper;
        this.tableMapper = tableMapper;
        this.storeScopeService = storeScopeService;
    }

    public List<StoreVO> listCurrentUserStores() {
        Long userId = TenantContext.getUserId();
        if (userId == null) {
            throw new BizException(ErrorCode.UNAUTHORIZED);
        }
        SysUser user = userMapper.selectById(userId);
        if (user == null) {
            throw new BizException(ErrorCode.UNAUTHORIZED);
        }
        boolean admin = Boolean.TRUE.equals(user.getIsAdmin());
        List<SysRole> roles = permissionService.loadRoles(userId);
        return permissionService.loadStores(userId, admin, roles);
    }

    public PageResult<StoreDetailVO> page(long pageNum, long pageSize, String keyword, Integer status) {
        long current = Math.max(pageNum, 1);
        long size = Math.min(Math.max(pageSize, 1), 100);
        var query = Wrappers.<BizStore>lambdaQuery();
        if (!storeScopeService.hasAllScope()) {
            List<Long> storeIds = storeScopeService.visibleStoreIds();
            if (storeIds.isEmpty()) {
                return new PageResult<>(current, size, 0, List.of());
            }
            query.in(BizStore::getId, storeIds);
        }
        if (keyword != null && !keyword.isBlank()) {
            String like = keyword.trim();
            query.and(wrapper -> wrapper.like(BizStore::getStoreCode, like)
                    .or()
                    .like(BizStore::getName, like));
        }
        if (status != null) {
            query.eq(BizStore::getStatus, status);
        }
        query.orderByAsc(BizStore::getStoreCode).orderByAsc(BizStore::getId);
        Page<BizStore> result = storeMapper.selectPage(new Page<>(current, size), query);
        return new PageResult<>(result.getCurrent(), result.getSize(), result.getTotal(),
                result.getRecords().stream().map(this::toDetailVO).toList());
    }

    public StoreDetailVO detail(Long id) {
        BizStore store = require(id);
        storeScopeService.assertAccess(id);
        return toDetailVO(store);
    }

    @Transactional(rollbackFor = Exception.class)
    public StoreDetailVO create(StoreSaveRequest request) {
        String code = request.code() == null ? "" : request.code().trim();
        if (code.isEmpty()) {
            throw new BizException(ErrorCode.PARAM_INVALID.getCode(), "门店编码不能为空");
        }
        Long exists = storeMapper.selectCount(
                Wrappers.<BizStore>lambdaQuery().eq(BizStore::getStoreCode, code));
        if (exists != null && exists > 0) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "门店编码已存在");
        }
        BizStore store = new BizStore();
        store.setStoreCode(code);
        applyEditable(store, request);
        store.setStatus(request.status() == null ? 1 : request.status());
        storeMapper.insert(store);
        return toDetailVO(store);
    }

    @Transactional(rollbackFor = Exception.class)
    public StoreDetailVO update(Long id, StoreSaveRequest request) {
        BizStore store = require(id);
        storeScopeService.assertAccess(id);
        applyEditable(store, request);
        if (request.status() != null) {
            store.setStatus(request.status());
        }
        storeMapper.updateById(store);
        return toDetailVO(require(id));
    }

    @Transactional(rollbackFor = Exception.class)
    public void delete(Long id) {
        require(id);
        storeScopeService.assertAccess(id);
        Long tableCount = tableMapper.selectCount(
                Wrappers.<BizTable>lambdaQuery().eq(BizTable::getStoreId, id));
        Long areaCount = tableAreaMapper.selectCount(
                Wrappers.<BizTableArea>lambdaQuery().eq(BizTableArea::getStoreId, id));
        if ((tableCount != null && tableCount > 0) || (areaCount != null && areaCount > 0)) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "门店下存在桌台或区域，请先清理");
        }
        userStoreMapper.deleteByStoreId(id);
        storeMapper.deletePhysically(id);
    }

    private void applyEditable(BizStore store, StoreSaveRequest request) {
        store.setName(request.name().trim());
        store.setAddress(request.address());
        store.setPhone(request.phone());
        store.setOpenTime(parseTime(request.openTime(), "营业开始时间"));
        store.setCloseTime(parseTime(request.closeTime(), "营业结束时间"));
        store.setBusinessDays(normalizeBusinessDays(request.businessDays()));
    }

    private LocalTime parseTime(String value, String label) {
        if (value == null || value.isBlank()) {
            return null;
        }
        String text = value.trim();
        try {
            if (text.length() == 5) {
                return LocalTime.parse(text, TIME_FORMATTER);
            }
            return LocalTime.parse(text);
        } catch (DateTimeParseException ex) {
            throw new BizException(ErrorCode.PARAM_INVALID.getCode(), label + "格式应为 HH:mm");
        }
    }

    private String normalizeBusinessDays(String value) {
        if (value == null || value.isBlank()) {
            return null;
        }
        Set<Integer> days = new LinkedHashSet<>();
        for (String part : value.split(",")) {
            String text = part.trim();
            if (text.isEmpty()) {
                continue;
            }
            int day;
            try {
                day = Integer.parseInt(text);
            } catch (NumberFormatException ex) {
                throw new BizException(ErrorCode.PARAM_INVALID.getCode(), "营业日格式无效");
            }
            if (day < 1 || day > 7) {
                throw new BizException(ErrorCode.PARAM_INVALID.getCode(), "营业日仅支持 1-7");
            }
            days.add(day);
        }
        if (days.isEmpty()) {
            return null;
        }
        return days.stream().sorted().map(String::valueOf).reduce((a, b) -> a + "," + b).orElse(null);
    }

    private BizStore require(Long id) {
        BizStore store = storeMapper.selectById(id);
        if (store == null) {
            throw new BizException(ErrorCode.NOT_FOUND.getCode(), "门店不存在");
        }
        return store;
    }

    private StoreDetailVO toDetailVO(BizStore store) {
        return new StoreDetailVO(store.getId(), store.getStoreCode(), store.getName(),
                store.getAddress(), store.getPhone(),
                store.getOpenTime() == null ? null : store.getOpenTime().format(TIME_FORMATTER),
                store.getCloseTime() == null ? null : store.getCloseTime().format(TIME_FORMATTER),
                store.getBusinessDays(), store.getStatus(), store.getCreatedAt());
    }
}
