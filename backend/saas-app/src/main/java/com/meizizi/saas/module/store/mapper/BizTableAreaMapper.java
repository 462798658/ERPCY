package com.meizizi.saas.module.store.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.meizizi.saas.module.store.entity.BizTableArea;
import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

@Mapper
public interface BizTableAreaMapper extends BaseMapper<BizTableArea> {

    /**
     * 基础资料物理删除，避免逻辑删除后同名重建触发唯一键冲突。
     */
    @Delete("DELETE FROM biz_table_area WHERE id = #{id}")
    int deletePhysically(@Param("id") Long id);
}
