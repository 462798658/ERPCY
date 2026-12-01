package com.meizizi.saas.module.dish.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.meizizi.saas.module.dish.entity.BizDishAttr;
import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

@Mapper
public interface BizDishAttrMapper extends BaseMapper<BizDishAttr> {

    @Delete("DELETE FROM biz_dish_attr WHERE dish_id = #{dishId}")
    int deleteByDishId(@Param("dishId") Long dishId);

    @Delete("DELETE FROM biz_dish_attr WHERE group_id = #{groupId}")
    int deleteByGroupId(@Param("groupId") Long groupId);
}
