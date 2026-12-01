package com.meizizi.saas.module.dish.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.meizizi.saas.module.dish.entity.BizDishCategory;
import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

@Mapper
public interface BizDishCategoryMapper extends BaseMapper<BizDishCategory> {

    @Delete("DELETE FROM biz_dish_category WHERE id = #{id}")
    int deletePhysically(@Param("id") Long id);
}
