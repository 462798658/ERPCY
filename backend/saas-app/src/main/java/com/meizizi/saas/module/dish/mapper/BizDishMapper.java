package com.meizizi.saas.module.dish.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.meizizi.saas.module.dish.entity.BizDish;
import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

@Mapper
public interface BizDishMapper extends BaseMapper<BizDish> {

    @Delete("DELETE FROM biz_dish WHERE id = #{id}")
    int deletePhysically(@Param("id") Long id);
}
