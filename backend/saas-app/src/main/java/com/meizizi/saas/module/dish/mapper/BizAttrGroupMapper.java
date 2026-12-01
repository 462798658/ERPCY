package com.meizizi.saas.module.dish.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.meizizi.saas.module.dish.entity.BizAttrGroup;
import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

@Mapper
public interface BizAttrGroupMapper extends BaseMapper<BizAttrGroup> {

    @Delete("DELETE FROM biz_attr_group WHERE id = #{id}")
    int deletePhysically(@Param("id") Long id);
}
