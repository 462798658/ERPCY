package com.meizizi.saas.module.store.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.meizizi.saas.module.store.entity.BizStore;
import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

@Mapper
public interface BizStoreMapper extends BaseMapper<BizStore> {

    @Delete("DELETE FROM biz_store WHERE id = #{id}")
    int deletePhysically(@Param("id") Long id);
}
