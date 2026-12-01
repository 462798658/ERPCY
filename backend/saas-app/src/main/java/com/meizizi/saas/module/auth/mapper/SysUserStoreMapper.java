package com.meizizi.saas.module.auth.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.meizizi.saas.module.auth.entity.SysUserStore;
import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

@Mapper
public interface SysUserStoreMapper extends BaseMapper<SysUserStore> {

    /**
     * 物理删除用户门店关系，避免逻辑删除后重新授权时唯一键冲突。
     */
    @Delete("DELETE FROM sys_user_store WHERE user_id = #{userId}")
    int deleteByUserId(@Param("userId") Long userId);

    @Delete("DELETE FROM sys_user_store WHERE store_id = #{storeId}")
    int deleteByStoreId(@Param("storeId") Long storeId);
}
