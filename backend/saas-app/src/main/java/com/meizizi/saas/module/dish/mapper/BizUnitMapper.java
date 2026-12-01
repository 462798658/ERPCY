package com.meizizi.saas.module.dish.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.meizizi.saas.module.dish.entity.BizUnit;
import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

@Mapper
public interface BizUnitMapper extends BaseMapper<BizUnit> {

    @Delete("DELETE FROM biz_unit WHERE id = #{id}")
    int deletePhysically(@Param("id") Long id);
}
