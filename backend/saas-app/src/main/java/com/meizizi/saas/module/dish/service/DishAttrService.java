package com.meizizi.saas.module.dish.service;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.meizizi.saas.common.error.BizException;
import com.meizizi.saas.common.error.ErrorCode;
import com.meizizi.saas.module.dish.dto.AttrGroupSaveRequest;
import com.meizizi.saas.module.dish.dto.AttrGroupVO;
import com.meizizi.saas.module.dish.dto.AttrItemSaveRequest;
import com.meizizi.saas.module.dish.dto.UnitSaveRequest;
import com.meizizi.saas.module.dish.dto.UnitVO;
import com.meizizi.saas.module.dish.entity.BizAttrGroup;
import com.meizizi.saas.module.dish.entity.BizAttrItem;
import com.meizizi.saas.module.dish.entity.BizDish;
import com.meizizi.saas.module.dish.entity.BizDishAttr;
import com.meizizi.saas.module.dish.entity.BizUnit;
import com.meizizi.saas.module.dish.mapper.BizAttrGroupMapper;
import com.meizizi.saas.module.dish.mapper.BizAttrItemMapper;
import com.meizizi.saas.module.dish.mapper.BizDishAttrMapper;
import com.meizizi.saas.module.dish.mapper.BizDishMapper;
import com.meizizi.saas.module.dish.mapper.BizUnitMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

@Service
public class DishAttrService {

    private static final Set<String> GROUP_TYPES =
            Set.of(BizAttrGroup.TYPE_SPEC, BizAttrGroup.TYPE_METHOD);

    private final BizAttrGroupMapper groupMapper;
    private final BizAttrItemMapper itemMapper;
    private final BizDishAttrMapper dishAttrMapper;
    private final BizUnitMapper unitMapper;
    private final BizDishMapper dishMapper;

    public DishAttrService(BizAttrGroupMapper groupMapper,
                           BizAttrItemMapper itemMapper,
                           BizDishAttrMapper dishAttrMapper,
                           BizUnitMapper unitMapper,
                           BizDishMapper dishMapper) {
        this.groupMapper = groupMapper;
        this.itemMapper = itemMapper;
        this.dishAttrMapper = dishAttrMapper;
        this.unitMapper = unitMapper;
        this.dishMapper = dishMapper;
    }

    public List<AttrGroupVO> listGroups(String type) {
        String normalized = normalizeType(type);
        List<BizAttrGroup> groups = groupMapper.selectList(
                Wrappers.<BizAttrGroup>lambdaQuery()
                        .eq(BizAttrGroup::getType, normalized)
                        .orderByAsc(BizAttrGroup::getSortNo)
                        .orderByAsc(BizAttrGroup::getId));
        if (groups.isEmpty()) {
            return List.of();
        }
        List<Long> groupIds = groups.stream().map(BizAttrGroup::getId).toList();
        Map<Long, List<AttrGroupVO.AttrItemVO>> itemsByGroup = new HashMap<>();
        itemMapper.selectList(Wrappers.<BizAttrItem>lambdaQuery()
                        .in(BizAttrItem::getGroupId, groupIds)
                        .orderByAsc(BizAttrItem::getSortNo)
                        .orderByAsc(BizAttrItem::getId))
                .forEach(item -> itemsByGroup
                        .computeIfAbsent(item.getGroupId(), key -> new ArrayList<>())
                        .add(toItemVO(item)));
        return groups.stream().map(group -> toGroupVO(group,
                        itemsByGroup.getOrDefault(group.getId(), List.of())))
                .toList();
    }

    @Transactional(rollbackFor = Exception.class)
    public AttrGroupVO createGroup(AttrGroupSaveRequest request) {
        String type = normalizeType(request.type());
        assertGroupNameAvailable(type, request.name().trim(), null);
        BizAttrGroup group = new BizAttrGroup();
        group.setType(type);
        applyGroup(group, request);
        groupMapper.insert(group);
        replaceItems(group.getId(), request.items());
        return listGroups(type).stream()
                .filter(item -> item.id().equals(group.getId()))
                .findFirst()
                .orElseGet(() -> toGroupVO(group, List.of()));
    }

    @Transactional(rollbackFor = Exception.class)
    public AttrGroupVO updateGroup(Long id, AttrGroupSaveRequest request) {
        BizAttrGroup group = requireGroup(id);
        assertGroupNameAvailable(group.getType(), request.name().trim(), id);
        applyGroup(group, request);
        groupMapper.updateById(group);
        replaceItems(id, request.items());
        return listGroups(group.getType()).stream()
                .filter(item -> item.id().equals(id))
                .findFirst()
                .orElseGet(() -> toGroupVO(group, List.of()));
    }

    @Transactional(rollbackFor = Exception.class)
    public void deleteGroup(Long id) {
        BizAttrGroup group = requireGroup(id);
        Long used = dishAttrMapper.selectCount(
                Wrappers.<BizDishAttr>lambdaQuery().eq(BizDishAttr::getGroupId, id));
        if (used != null && used > 0) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "该分组已被菜品使用，请先解除");
        }
        itemMapper.deleteByGroupId(id);
        groupMapper.deletePhysically(id);
    }

    public List<UnitVO> listUnits() {
        return unitMapper.selectList(Wrappers.<BizUnit>lambdaQuery()
                        .orderByAsc(BizUnit::getName).orderByAsc(BizUnit::getId))
                .stream().map(this::toUnitVO).toList();
    }

    @Transactional(rollbackFor = Exception.class)
    public UnitVO createUnit(UnitSaveRequest request) {
        String name = request.name().trim();
        assertUnitNameAvailable(name, null);
        validateBaseUnit(request.baseUnitId(), null);
        BizUnit unit = new BizUnit();
        unit.setName(name);
        applyUnit(unit, request);
        unitMapper.insert(unit);
        return toUnitVO(unit);
    }

    @Transactional(rollbackFor = Exception.class)
    public UnitVO updateUnit(Long id, UnitSaveRequest request) {
        BizUnit unit = requireUnit(id);
        String name = request.name().trim();
        assertUnitNameAvailable(name, id);
        validateBaseUnit(request.baseUnitId(), id);
        unit.setName(name);
        applyUnit(unit, request);
        unitMapper.updateById(unit);
        return toUnitVO(unit);
    }

    @Transactional(rollbackFor = Exception.class)
    public void deleteUnit(Long id) {
        requireUnit(id);
        Long used = dishMapper.selectCount(
                Wrappers.<BizDish>lambdaQuery().eq(BizDish::getUnitId, id));
        if (used != null && used > 0) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "单位已被菜品使用，请先解除");
        }
        Long related = unitMapper.selectCount(
                Wrappers.<BizUnit>lambdaQuery().eq(BizUnit::getBaseUnitId, id));
        if (related != null && related > 0) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "该单位被其他单位作为基准单位使用");
        }
        unitMapper.deletePhysically(id);
    }

    private void replaceItems(Long groupId, List<AttrItemSaveRequest> items) {
        itemMapper.deleteByGroupId(groupId);
        if (items == null) {
            return;
        }
        for (AttrItemSaveRequest request : items) {
            BizAttrItem item = new BizAttrItem();
            item.setGroupId(groupId);
            item.setName(request.name().trim());
            item.setPriceDelta(request.priceDelta() == null ? BigDecimal.ZERO : request.priceDelta());
            item.setDefaultFlag(request.defaultFlag() == null ? 0 : request.defaultFlag());
            item.setSortNo(request.sortNo() == null ? 0 : request.sortNo());
            item.setStatus(request.status() == null ? 1 : request.status());
            itemMapper.insert(item);
        }
    }

    private void applyGroup(BizAttrGroup group, AttrGroupSaveRequest request) {
        group.setName(request.name().trim());
        group.setRequiredFlag(request.requiredFlag() == null ? 0 : request.requiredFlag());
        group.setSortNo(request.sortNo() == null ? 0 : request.sortNo());
        group.setStatus(request.status() == null ? 1 : request.status());
    }

    private void applyUnit(BizUnit unit, UnitSaveRequest request) {
        unit.setSymbol(request.symbol());
        unit.setRatio(request.ratio() == null
                ? BigDecimal.ONE : BigDecimal.valueOf(request.ratio()));
        unit.setBaseUnitId(request.baseUnitId());
        unit.setStatus(request.status() == null ? 1 : request.status());
    }

    private void assertGroupNameAvailable(String type, String name, Long excludeId) {
        var query = Wrappers.<BizAttrGroup>lambdaQuery()
                .eq(BizAttrGroup::getType, type)
                .eq(BizAttrGroup::getName, name);
        if (excludeId != null) {
            query.ne(BizAttrGroup::getId, excludeId);
        }
        Long exists = groupMapper.selectCount(query);
        if (exists != null && exists > 0) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "同类型下已存在同名分组");
        }
    }

    private void assertUnitNameAvailable(String name, Long excludeId) {
        var query = Wrappers.<BizUnit>lambdaQuery().eq(BizUnit::getName, name);
        if (excludeId != null) {
            query.ne(BizUnit::getId, excludeId);
        }
        Long exists = unitMapper.selectCount(query);
        if (exists != null && exists > 0) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "单位名称已存在");
        }
    }

    private void validateBaseUnit(Long baseUnitId, Long selfId) {
        if (baseUnitId == null) {
            return;
        }
        if (selfId != null && selfId.equals(baseUnitId)) {
            throw new BizException(ErrorCode.PARAM_INVALID.getCode(), "基准单位不能为自身");
        }
        if (unitMapper.selectById(baseUnitId) == null) {
            throw new BizException(ErrorCode.PARAM_INVALID.getCode(), "基准单位不存在");
        }
    }

    private String normalizeType(String type) {
        String normalized = type == null ? "" : type.trim().toUpperCase();
        if (!GROUP_TYPES.contains(normalized)) {
            throw new BizException(ErrorCode.PARAM_INVALID.getCode(), "分组类型仅支持 SPEC/METHOD");
        }
        return normalized;
    }

    private BizAttrGroup requireGroup(Long id) {
        BizAttrGroup group = groupMapper.selectById(id);
        if (group == null) {
            throw new BizException(ErrorCode.NOT_FOUND.getCode(), "规格或做法分组不存在");
        }
        return group;
    }

    private BizUnit requireUnit(Long id) {
        BizUnit unit = unitMapper.selectById(id);
        if (unit == null) {
            throw new BizException(ErrorCode.NOT_FOUND.getCode(), "单位不存在");
        }
        return unit;
    }

    private AttrGroupVO toGroupVO(BizAttrGroup group, List<AttrGroupVO.AttrItemVO> items) {
        return new AttrGroupVO(group.getId(), group.getType(), group.getName(),
                group.getRequiredFlag(), group.getSortNo(), group.getStatus(), items);
    }

    private AttrGroupVO.AttrItemVO toItemVO(BizAttrItem item) {
        return new AttrGroupVO.AttrItemVO(item.getId(), item.getGroupId(), item.getName(),
                item.getPriceDelta(), item.getDefaultFlag(), item.getSortNo(), item.getStatus());
    }

    private UnitVO toUnitVO(BizUnit unit) {
        return new UnitVO(unit.getId(), unit.getName(), unit.getSymbol(), unit.getRatio(),
                unit.getBaseUnitId(), unit.getStatus());
    }
}
