package com.meizizi.saas.module.dish.service;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.meizizi.saas.common.api.PageResult;
import com.meizizi.saas.common.error.BizException;
import com.meizizi.saas.common.error.ErrorCode;
import com.meizizi.saas.module.dish.dto.DishCategorySaveRequest;
import com.meizizi.saas.module.dish.dto.DishCategoryVO;
import com.meizizi.saas.module.dish.dto.DishSaveRequest;
import com.meizizi.saas.module.dish.dto.DishVO;
import com.meizizi.saas.module.dish.entity.BizAttrGroup;
import com.meizizi.saas.module.dish.entity.BizDish;
import com.meizizi.saas.module.dish.entity.BizDishAttr;
import com.meizizi.saas.module.dish.entity.BizDishCategory;
import com.meizizi.saas.module.dish.entity.BizUnit;
import com.meizizi.saas.module.dish.mapper.BizAttrGroupMapper;
import com.meizizi.saas.module.dish.mapper.BizDishAttrMapper;
import com.meizizi.saas.module.dish.mapper.BizDishCategoryMapper;
import com.meizizi.saas.module.dish.mapper.BizDishMapper;
import com.meizizi.saas.module.dish.mapper.BizUnitMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;

@Service
public class DishService {

    private final BizDishCategoryMapper categoryMapper;
    private final BizDishMapper dishMapper;
    private final BizDishAttrMapper dishAttrMapper;
    private final BizUnitMapper unitMapper;
    private final BizAttrGroupMapper attrGroupMapper;

    public DishService(BizDishCategoryMapper categoryMapper,
                       BizDishMapper dishMapper,
                       BizDishAttrMapper dishAttrMapper,
                       BizUnitMapper unitMapper,
                       BizAttrGroupMapper attrGroupMapper) {
        this.categoryMapper = categoryMapper;
        this.dishMapper = dishMapper;
        this.dishAttrMapper = dishAttrMapper;
        this.unitMapper = unitMapper;
        this.attrGroupMapper = attrGroupMapper;
    }

    public List<DishCategoryVO> categoryTree() {
        List<BizDishCategory> categories = categoryMapper.selectList(
                Wrappers.<BizDishCategory>lambdaQuery()
                        .orderByAsc(BizDishCategory::getSortNo)
                        .orderByAsc(BizDishCategory::getId));
        Map<Long, List<BizDishCategory>> byParent = new HashMap<>();
        for (BizDishCategory category : categories) {
            byParent.computeIfAbsent(category.getParentId() == null ? 0L : category.getParentId(),
                    key -> new ArrayList<>()).add(category);
        }
        return buildChildren(0L, byParent);
    }

    @Transactional(rollbackFor = Exception.class)
    public DishCategoryVO createCategory(DishCategorySaveRequest request) {
        Long parentId = request.parentId() == null ? 0L : request.parentId();
        if (parentId != 0L) {
            requireCategory(parentId);
        }
        assertCategoryNameAvailable(parentId, request.name().trim(), null);
        BizDishCategory category = new BizDishCategory();
        category.setParentId(parentId);
        category.setName(request.name().trim());
        category.setSortNo(request.sortNo() == null ? 0 : request.sortNo());
        category.setStatus(request.status() == null ? 1 : request.status());
        categoryMapper.insert(category);
        return toCategoryVO(category, List.of());
    }

    @Transactional(rollbackFor = Exception.class)
    public DishCategoryVO updateCategory(Long id, DishCategorySaveRequest request) {
        BizDishCategory category = requireCategory(id);
        assertCategoryNameAvailable(category.getParentId(), request.name().trim(), id);
        category.setName(request.name().trim());
        category.setSortNo(request.sortNo() == null ? 0 : request.sortNo());
        if (request.status() != null) {
            category.setStatus(request.status());
        }
        categoryMapper.updateById(category);
        return toCategoryVO(category, List.of());
    }

    @Transactional(rollbackFor = Exception.class)
    public void deleteCategory(Long id) {
        requireCategory(id);
        Long children = categoryMapper.selectCount(
                Wrappers.<BizDishCategory>lambdaQuery().eq(BizDishCategory::getParentId, id));
        if (children != null && children > 0) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "分类下存在子分类，请先清理");
        }
        Long dishes = dishMapper.selectCount(
                Wrappers.<BizDish>lambdaQuery().eq(BizDish::getCategoryId, id));
        if (dishes != null && dishes > 0) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "分类下存在菜品，请先清理");
        }
        categoryMapper.deletePhysically(id);
    }

    public PageResult<DishVO> page(long pageNum, long pageSize, Long categoryId,
                                   String keyword, Integer status, Integer soldOut) {
        long current = Math.max(pageNum, 1);
        long size = Math.min(Math.max(pageSize, 1), 200);
        var query = Wrappers.<BizDish>lambdaQuery();
        if (categoryId != null) {
            query.eq(BizDish::getCategoryId, categoryId);
        }
        if (keyword != null && !keyword.isBlank()) {
            String like = keyword.trim();
            query.and(wrapper -> wrapper.like(BizDish::getName, like)
                    .or()
                    .like(BizDish::getDishCode, like));
        }
        if (status != null) {
            query.eq(BizDish::getStatus, status);
        }
        if (soldOut != null) {
            query.eq(BizDish::getSoldOut, soldOut);
        }
        query.orderByAsc(BizDish::getSortNo).orderByDesc(BizDish::getCreatedAt);
        Page<BizDish> result = dishMapper.selectPage(new Page<>(current, size), query);
        return new PageResult<>(result.getCurrent(), result.getSize(), result.getTotal(),
                toVOs(result.getRecords()));
    }

    public DishVO detail(Long id) {
        return toVOs(List.of(requireDish(id))).get(0);
    }

    @Transactional(rollbackFor = Exception.class)
    public DishVO create(DishSaveRequest request) {
        requireCategory(request.categoryId());
        requireUnit(request.unitId());
        String dishCode = normalizeCode(request.dishCode());
        if (dishCode != null) {
            assertDishCodeAvailable(dishCode, null);
        }
        BizDish dish = new BizDish();
        dish.setCategoryId(request.categoryId());
        applyEditable(dish, request, dishCode);
        dishMapper.insert(dish);
        replaceAttrs(dish.getId(), request.specGroupIds(), request.methodGroupIds());
        return detail(dish.getId());
    }

    @Transactional(rollbackFor = Exception.class)
    public DishVO update(Long id, DishSaveRequest request) {
        BizDish dish = requireDish(id);
        requireCategory(request.categoryId());
        requireUnit(request.unitId());
        String dishCode = normalizeCode(request.dishCode());
        if (dishCode != null) {
            assertDishCodeAvailable(dishCode, id);
        }
        dish.setCategoryId(request.categoryId());
        applyEditable(dish, request, dishCode);
        dishMapper.updateById(dish);
        replaceAttrs(id, request.specGroupIds(), request.methodGroupIds());
        return detail(id);
    }

    public void updateStatus(Long id, Integer status, Integer soldOut) {
        BizDish dish = requireDish(id);
        if (status != null) {
            dish.setStatus(status);
        }
        if (soldOut != null) {
            dish.setSoldOut(soldOut);
        }
        dishMapper.updateById(dish);
    }

    @Transactional(rollbackFor = Exception.class)
    public void delete(Long id) {
        requireDish(id);
        dishAttrMapper.deleteByDishId(id);
        dishMapper.deletePhysically(id);
    }

    private void applyEditable(BizDish dish, DishSaveRequest request, String dishCode) {
        dish.setUnitId(request.unitId());
        dish.setDishCode(dishCode);
        dish.setName(request.name().trim());
        dish.setPrice(request.price() == null ? BigDecimal.ZERO : request.price());
        dish.setCost(request.cost() == null ? BigDecimal.ZERO : request.cost());
        dish.setImageUrl(request.imageUrl());
        dish.setDescription(request.description());
        dish.setFinanceCategory(request.financeCategory());
        dish.setSoldOut(request.soldOut() == null ? 0 : request.soldOut());
        dish.setStatus(request.status() == null ? 1 : request.status());
        dish.setSortNo(request.sortNo() == null ? 0 : request.sortNo());
    }

    private void replaceAttrs(Long dishId, List<Long> specGroupIds, List<Long> methodGroupIds) {
        List<Long> specs = normalizeGroupIds(specGroupIds, BizAttrGroup.TYPE_SPEC, "规格");
        List<Long> methods = normalizeGroupIds(methodGroupIds, BizAttrGroup.TYPE_METHOD, "做法");
        dishAttrMapper.deleteByDishId(dishId);
        for (Long groupId : specs) {
            insertDishAttr(dishId, groupId);
        }
        for (Long groupId : methods) {
            insertDishAttr(dishId, groupId);
        }
    }

    private List<Long> normalizeGroupIds(List<Long> groupIds, String expectedType, String label) {
        if (groupIds == null) {
            return List.of();
        }
        List<Long> distinct = groupIds.stream().filter(Objects::nonNull).distinct().toList();
        if (distinct.isEmpty()) {
            return distinct;
        }
        List<BizAttrGroup> groups = attrGroupMapper.selectBatchIds(distinct);
        if (groups.size() != distinct.size()
                || groups.stream().anyMatch(group -> !expectedType.equals(group.getType()))) {
            throw new BizException(ErrorCode.PARAM_INVALID.getCode(), "存在无效的" + label + "分组");
        }
        return distinct;
    }

    private void insertDishAttr(Long dishId, Long groupId) {
        BizDishAttr relation = new BizDishAttr();
        relation.setDishId(dishId);
        relation.setGroupId(groupId);
        dishAttrMapper.insert(relation);
    }

    private void assertDishCodeAvailable(String dishCode, Long excludeId) {
        var query = Wrappers.<BizDish>lambdaQuery().eq(BizDish::getDishCode, dishCode);
        if (excludeId != null) {
            query.ne(BizDish::getId, excludeId);
        }
        Long exists = dishMapper.selectCount(query);
        if (exists != null && exists > 0) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "菜品编码已存在");
        }
    }

    private void assertCategoryNameAvailable(Long parentId, String name, Long excludeId) {
        var query = Wrappers.<BizDishCategory>lambdaQuery()
                .eq(BizDishCategory::getParentId, parentId)
                .eq(BizDishCategory::getName, name);
        if (excludeId != null) {
            query.ne(BizDishCategory::getId, excludeId);
        }
        Long exists = categoryMapper.selectCount(query);
        if (exists != null && exists > 0) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "同级下已存在同名分类");
        }
    }

    private void requireUnit(Long unitId) {
        if (unitId == null) {
            return;
        }
        BizUnit unit = unitMapper.selectById(unitId);
        if (unit == null) {
            throw new BizException(ErrorCode.PARAM_INVALID.getCode(), "单位不存在");
        }
    }

    private BizDishCategory requireCategory(Long id) {
        BizDishCategory category = categoryMapper.selectById(id);
        if (category == null) {
            throw new BizException(ErrorCode.NOT_FOUND.getCode(), "菜品分类不存在");
        }
        return category;
    }

    private BizDish requireDish(Long id) {
        BizDish dish = dishMapper.selectById(id);
        if (dish == null) {
            throw new BizException(ErrorCode.NOT_FOUND.getCode(), "菜品不存在");
        }
        return dish;
    }

    private String normalizeCode(String code) {
        return code == null || code.isBlank() ? null : code.trim();
    }

    private List<DishVO> toVOs(List<BizDish> dishes) {
        if (dishes.isEmpty()) {
            return List.of();
        }
        Map<Long, String> categoryNames = new HashMap<>();
        List<Long> categoryIds = dishes.stream().map(BizDish::getCategoryId)
                .filter(Objects::nonNull).distinct().toList();
        if (!categoryIds.isEmpty()) {
            categoryMapper.selectBatchIds(categoryIds)
                    .forEach(category -> categoryNames.put(category.getId(), category.getName()));
        }
        Map<Long, String> unitNames = new HashMap<>();
        List<Long> unitIds = dishes.stream().map(BizDish::getUnitId)
                .filter(Objects::nonNull).distinct().toList();
        if (!unitIds.isEmpty()) {
            unitMapper.selectBatchIds(unitIds)
                    .forEach(unit -> unitNames.put(unit.getId(), unit.getName()));
        }
        List<Long> dishIds = dishes.stream().map(BizDish::getId).toList();
        Map<Long, List<Long>> specGroupIds = new HashMap<>();
        Map<Long, List<Long>> methodGroupIds = new HashMap<>();
        List<BizDishAttr> relations = dishAttrMapper.selectList(
                Wrappers.<BizDishAttr>lambdaQuery().in(BizDishAttr::getDishId, dishIds));
        Map<Long, String> groupTypes = new HashMap<>();
        List<Long> groupIds = relations.stream().map(BizDishAttr::getGroupId).distinct().toList();
        if (!groupIds.isEmpty()) {
            attrGroupMapper.selectBatchIds(groupIds)
                    .forEach(group -> groupTypes.put(group.getId(), group.getType()));
        }
        for (BizDishAttr relation : relations) {
            String type = groupTypes.get(relation.getGroupId());
            Map<Long, List<Long>> target = BizAttrGroup.TYPE_SPEC.equals(type)
                    ? specGroupIds : methodGroupIds;
            target.computeIfAbsent(relation.getDishId(), key -> new ArrayList<>())
                    .add(relation.getGroupId());
        }
        return dishes.stream().map(dish -> new DishVO(
                dish.getId(), dish.getCategoryId(), categoryNames.get(dish.getCategoryId()),
                dish.getUnitId(), dish.getUnitId() == null ? null : unitNames.get(dish.getUnitId()),
                dish.getDishCode(), dish.getName(), dish.getPrice(), dish.getCost(),
                dish.getImageUrl(), dish.getDescription(), dish.getFinanceCategory(),
                dish.getSoldOut(), dish.getStatus(), dish.getSortNo(),
                specGroupIds.getOrDefault(dish.getId(), List.of()),
                methodGroupIds.getOrDefault(dish.getId(), List.of()),
                dish.getCreatedAt())).toList();
    }

    private List<DishCategoryVO> buildChildren(Long parentId,
                                               Map<Long, List<BizDishCategory>> byParent) {
        return byParent.getOrDefault(parentId, List.of()).stream()
                .sorted(Comparator.comparing(BizDishCategory::getSortNo,
                                Comparator.nullsLast(Integer::compareTo))
                        .thenComparing(BizDishCategory::getId))
                .map(category -> toCategoryVO(category, buildChildren(category.getId(), byParent)))
                .toList();
    }

    private DishCategoryVO toCategoryVO(BizDishCategory category, List<DishCategoryVO> children) {
        return new DishCategoryVO(category.getId(), category.getParentId(), category.getName(),
                category.getSortNo(), category.getStatus(), children);
    }
}
