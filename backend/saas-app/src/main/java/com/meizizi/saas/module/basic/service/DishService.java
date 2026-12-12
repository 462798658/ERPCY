package com.meizizi.saas.module.basic.service;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.meizizi.saas.common.error.BizException;
import com.meizizi.saas.common.error.ErrorCode;
import com.meizizi.saas.module.basic.dto.DishSaveRequest;
import com.meizizi.saas.module.basic.entity.DishCategory;
import com.meizizi.saas.module.basic.entity.DishInfo;
import com.meizizi.saas.module.basic.mapper.DishCategoryMapper;
import com.meizizi.saas.module.basic.mapper.DishInfoMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.List;

/**
 * 总部统一菜品（owner_type=1，store_id=0）。门店独立菜品后续通过 source_dish_id 派生。
 */
@Service
public class DishService {

    private final DishInfoMapper dishMapper;
    private final DishCategoryMapper categoryMapper;

    public DishService(DishInfoMapper dishMapper, DishCategoryMapper categoryMapper) {
        this.dishMapper = dishMapper;
        this.categoryMapper = categoryMapper;
    }

    public List<DishInfo> list(String keyword, Long categoryId, Integer status) {
        var query = Wrappers.<DishInfo>lambdaQuery();
        if (keyword != null && !keyword.isBlank()) {
            String like = keyword.trim();
            query.and(w -> w.like(DishInfo::getDishName, like).or().like(DishInfo::getDishNo, like));
        }
        if (categoryId != null) {
            query.eq(DishInfo::getCategoryId, categoryId);
        }
        if (status != null) {
            query.eq(DishInfo::getStatus, status);
        }
        query.orderByAsc(DishInfo::getSortNo).orderByDesc(DishInfo::getId);
        return dishMapper.selectList(query);
    }

    @Transactional(rollbackFor = Exception.class)
    public DishInfo create(DishSaveRequest request) {
        assertDishNoAvailable(request.dishNo().trim(), null);
        requireCategory(request.categoryId());
        DishInfo dish = new DishInfo();
        dish.setStoreId(0L);
        dish.setOwnerType(1);
        dish.setPriceMode(1);
        dish.setAuditStatus(2);
        apply(dish, request);
        dishMapper.insert(dish);
        return dish;
    }

    @Transactional(rollbackFor = Exception.class)
    public DishInfo update(Long id, DishSaveRequest request) {
        DishInfo dish = require(id);
        assertDishNoAvailable(request.dishNo().trim(), id);
        requireCategory(request.categoryId());
        apply(dish, request);
        dishMapper.updateById(dish);
        return dish;
    }

    @Transactional(rollbackFor = Exception.class)
    public void delete(Long id) {
        require(id);
        dishMapper.deleteById(id);
    }

    private void apply(DishInfo dish, DishSaveRequest request) {
        dish.setDishNo(request.dishNo().trim());
        dish.setDishName(request.dishName().trim());
        dish.setCategoryId(request.categoryId() == null ? 0L : request.categoryId());
        dish.setUnitId(request.unitId() == null ? 0L : request.unitId());
        dish.setDishType(request.dishType() == null ? 1 : request.dishType());
        dish.setSalePrice(request.salePrice() == null ? BigDecimal.ZERO : request.salePrice());
        dish.setMemberPrice(request.memberPrice() == null ? BigDecimal.ZERO : request.memberPrice());
        dish.setCostPrice(request.costPrice() == null ? BigDecimal.ZERO : request.costPrice());
        dish.setImageUrl(request.imageUrl() == null ? "" : request.imageUrl().trim());
        dish.setDescription(request.description() == null ? "" : request.description().trim());
        dish.setIsWeigh(request.isWeigh() == null ? 0 : request.isWeigh());
        dish.setIsAllowDiscount(request.isAllowDiscount() == null ? 1 : request.isAllowDiscount());
        dish.setSortNo(request.sortNo() == null ? 0 : request.sortNo());
        dish.setStatus(request.status() == null ? 1 : request.status());
        dish.setRemark(request.remark() == null ? "" : request.remark().trim());
        if (dish.getIsSellOut() == null) {
            dish.setIsSellOut(0);
        }
    }

    private void requireCategory(Long categoryId) {
        if (categoryId == null) {
            return;
        }
        Long exists = categoryMapper.selectCount(Wrappers.<DishCategory>lambdaQuery()
                .eq(DishCategory::getId, categoryId));
        if (exists == null || exists == 0) {
            throw new BizException(ErrorCode.PARAM_INVALID.getCode(), "所选菜品分类不存在");
        }
    }

    private void assertDishNoAvailable(String dishNo, Long excludeId) {
        var query = Wrappers.<DishInfo>lambdaQuery().eq(DishInfo::getDishNo, dishNo);
        if (excludeId != null) {
            query.ne(DishInfo::getId, excludeId);
        }
        Long exists = dishMapper.selectCount(query);
        if (exists != null && exists > 0) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "菜品编码已存在");
        }
    }

    private DishInfo require(Long id) {
        DishInfo dish = dishMapper.selectById(id);
        if (dish == null) {
            throw new BizException(ErrorCode.NOT_FOUND.getCode(), "菜品不存在");
        }
        return dish;
    }
}
