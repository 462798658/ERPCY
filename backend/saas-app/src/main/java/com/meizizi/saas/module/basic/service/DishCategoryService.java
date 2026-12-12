package com.meizizi.saas.module.basic.service;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.meizizi.saas.common.error.BizException;
import com.meizizi.saas.common.error.ErrorCode;
import com.meizizi.saas.module.basic.dto.CategorySaveRequest;
import com.meizizi.saas.module.basic.entity.DishCategory;
import com.meizizi.saas.module.basic.entity.DishInfo;
import com.meizizi.saas.module.basic.mapper.DishCategoryMapper;
import com.meizizi.saas.module.basic.mapper.DishInfoMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

/**
 * 菜品分类为总部统一维护的主数据，store_id 固定为 0。
 */
@Service
public class DishCategoryService {

    private final DishCategoryMapper categoryMapper;
    private final DishInfoMapper dishMapper;

    public DishCategoryService(DishCategoryMapper categoryMapper, DishInfoMapper dishMapper) {
        this.categoryMapper = categoryMapper;
        this.dishMapper = dishMapper;
    }

    public List<DishCategory> list(String keyword, Integer status) {
        var query = Wrappers.<DishCategory>lambdaQuery();
        if (keyword != null && !keyword.isBlank()) {
            String like = keyword.trim();
            query.and(w -> w.like(DishCategory::getCategoryName, like)
                    .or().like(DishCategory::getCategoryNo, like));
        }
        if (status != null) {
            query.eq(DishCategory::getStatus, status);
        }
        query.orderByAsc(DishCategory::getSortNo).orderByAsc(DishCategory::getId);
        return categoryMapper.selectList(query);
    }

    @Transactional(rollbackFor = Exception.class)
    public DishCategory create(CategorySaveRequest request) {
        assertCategoryNoAvailable(request.categoryNo().trim(), null);
        DishCategory category = new DishCategory();
        category.setStoreId(0L);
        apply(category, request);
        categoryMapper.insert(category);
        return category;
    }

    @Transactional(rollbackFor = Exception.class)
    public DishCategory update(Long id, CategorySaveRequest request) {
        DishCategory category = require(id);
        assertCategoryNoAvailable(request.categoryNo().trim(), id);
        apply(category, request);
        categoryMapper.updateById(category);
        return category;
    }

    @Transactional(rollbackFor = Exception.class)
    public void delete(Long id) {
        require(id);
        Long children = categoryMapper.selectCount(Wrappers.<DishCategory>lambdaQuery()
                .eq(DishCategory::getParentId, id));
        if (children != null && children > 0) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "存在子分类，请先删除子分类");
        }
        Long dishes = dishMapper.selectCount(Wrappers.<DishInfo>lambdaQuery()
                .eq(DishInfo::getCategoryId, id));
        if (dishes != null && dishes > 0) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "分类下仍有菜品，不能删除");
        }
        categoryMapper.deleteById(id);
    }

    private void apply(DishCategory category, CategorySaveRequest request) {
        Long parentId = request.parentId() == null ? 0L : request.parentId();
        int level = 1;
        if (parentId != 0L) {
            DishCategory parent = require(parentId);
            level = (parent.getLevel() == null ? 1 : parent.getLevel()) + 1;
        }
        category.setParentId(parentId);
        category.setLevel(level);
        category.setCategoryNo(request.categoryNo().trim());
        category.setCategoryName(request.categoryName().trim());
        category.setSortNo(request.sortNo() == null ? 0 : request.sortNo());
        category.setIsShowApp(request.isShowApp() == null ? 1 : request.isShowApp());
        category.setStatus(request.status() == null ? 1 : request.status());
        category.setRemark(request.remark() == null ? "" : request.remark().trim());
        if (category.getImageUrl() == null) {
            category.setImageUrl("");
        }
    }

    private void assertCategoryNoAvailable(String categoryNo, Long excludeId) {
        var query = Wrappers.<DishCategory>lambdaQuery()
                .eq(DishCategory::getCategoryNo, categoryNo);
        if (excludeId != null) {
            query.ne(DishCategory::getId, excludeId);
        }
        Long exists = categoryMapper.selectCount(query);
        if (exists != null && exists > 0) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "分类编码已存在");
        }
    }

    private DishCategory require(Long id) {
        DishCategory category = categoryMapper.selectById(id);
        if (category == null) {
            throw new BizException(ErrorCode.NOT_FOUND.getCode(), "菜品分类不存在");
        }
        return category;
    }
}
