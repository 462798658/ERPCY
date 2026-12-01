package com.meizizi.saas.module.dish.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.meizizi.saas.module.dish.entity.BizAttrItem;
import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

@Mapper
public interface BizAttrItemMapper extends BaseMapper<BizAttrItem> {

    @Delete("DELETE FROM biz_attr_item WHERE group_id = #{groupId}")
    int deleteByGroupId(@Param("groupId") Long groupId);
}
