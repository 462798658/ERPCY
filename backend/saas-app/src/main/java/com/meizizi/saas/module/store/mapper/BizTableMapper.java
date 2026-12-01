package com.meizizi.saas.module.store.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.meizizi.saas.module.store.entity.BizTable;
import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

@Mapper
public interface BizTableMapper extends BaseMapper<BizTable> {

    @Delete("DELETE FROM biz_table WHERE id = #{id}")
    int deletePhysically(@Param("id") Long id);
}
