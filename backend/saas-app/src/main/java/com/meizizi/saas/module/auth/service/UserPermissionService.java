package com.meizizi.saas.module.auth.service;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.meizizi.saas.module.auth.entity.SysRole;
import com.meizizi.saas.module.auth.entity.SysUserRole;
import com.meizizi.saas.module.auth.entity.SysUserStore;
import com.meizizi.saas.module.auth.mapper.SysRoleMapper;
import com.meizizi.saas.module.auth.mapper.SysUserRoleMapper;
import com.meizizi.saas.module.auth.mapper.SysUserStoreMapper;
import com.meizizi.saas.module.store.dto.StoreVO;
import com.meizizi.saas.module.store.entity.BizStore;
import com.meizizi.saas.module.store.mapper.BizStoreMapper;
import org.springframework.stereotype.Service;

import java.util.List;

/**
 * 用户角色与可见门店计算。调用前必须已存在租户上下文。
 */
@Service
public class UserPermissionService {

    private final SysUserRoleMapper userRoleMapper;
    private final SysRoleMapper roleMapper;
    private final SysUserStoreMapper userStoreMapper;
    private final BizStoreMapper storeMapper;

    public UserPermissionService(SysUserRoleMapper userRoleMapper,
                                 SysRoleMapper roleMapper,
                                 SysUserStoreMapper userStoreMapper,
                                 BizStoreMapper storeMapper) {
        this.userRoleMapper = userRoleMapper;
        this.roleMapper = roleMapper;
        this.userStoreMapper = userStoreMapper;
        this.storeMapper = storeMapper;
    }

    public List<SysRole> loadRoles(Long userId) {
        List<SysUserRole> relations = userRoleMapper.selectList(
                Wrappers.<SysUserRole>lambdaQuery().eq(SysUserRole::getUserId, userId)
        );
        if (relations.isEmpty()) {
            return List.of();
        }
        List<Long> roleIds = relations.stream().map(SysUserRole::getRoleId).distinct().toList();
        return roleMapper.selectBatchIds(roleIds);
    }

    public List<StoreVO> loadStores(Long userId, boolean admin, List<SysRole> roles) {
        boolean allStores = admin || roles.stream()
                .anyMatch(role -> role.getDataScope() != null && role.getDataScope() == 1);

        if (allStores) {
            return storeMapper.selectList(
                            Wrappers.<BizStore>lambdaQuery()
                                    .eq(BizStore::getStatus, 1)
                                    .orderByAsc(BizStore::getStoreCode)
                    ).stream()
                    .map(this::toVO)
                    .toList();
        }

        List<SysUserStore> links = userStoreMapper.selectList(
                Wrappers.<SysUserStore>lambdaQuery().eq(SysUserStore::getUserId, userId)
        );
        if (links.isEmpty()) {
            return List.of();
        }
        List<Long> storeIds = links.stream().map(SysUserStore::getStoreId).distinct().toList();
        return storeMapper.selectBatchIds(storeIds).stream()
                .map(this::toVO)
                .toList();
    }

    public static List<String> roleCodes(List<SysRole> roles) {
        return roles.stream()
                .filter(role -> role.getStatus() == null || role.getStatus() == 1)
                .map(SysRole::getCode)
                .toList();
    }

    private StoreVO toVO(BizStore store) {
        return new StoreVO(store.getId(), store.getStoreCode(), store.getName(),
                store.getAddress(), store.getPhone(), store.getStatus());
    }
}
