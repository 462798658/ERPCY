package com.meizizi.saas.module.auth.service;

import com.meizizi.saas.common.error.BizException;
import com.meizizi.saas.common.error.ErrorCode;
import com.meizizi.saas.module.auth.entity.SysRole;
import com.meizizi.saas.module.auth.entity.SysUser;
import com.meizizi.saas.module.auth.mapper.SysUserMapper;
import com.meizizi.saas.module.store.dto.StoreVO;
import org.springframework.stereotype.Service;

import java.util.List;

/**
 * 回源计算用户的角色、权限与门店范围。调用前必须已存在租户上下文。
 */
@Service
public class UserAccessService {

    private final SysUserMapper userMapper;
    private final UserPermissionService permissionService;
    private final MenuService menuService;

    public UserAccessService(SysUserMapper userMapper,
                             UserPermissionService permissionService,
                             MenuService menuService) {
        this.userMapper = userMapper;
        this.permissionService = permissionService;
        this.menuService = menuService;
    }

    public AccessSnapshot resolve(Long userId) {
        SysUser user = userMapper.selectById(userId);
        if (user == null || user.getStatus() == null || user.getStatus() != 1) {
            throw new BizException(ErrorCode.UNAUTHORIZED);
        }
        boolean admin = Boolean.TRUE.equals(user.getIsAdmin());
        List<SysRole> roles = permissionService.loadRoles(userId);
        List<StoreVO> stores = permissionService.loadStores(userId, admin, roles);
        return new AccessSnapshot(
                UserPermissionService.roleCodes(roles),
                menuService.permissionsForRoles(admin, roles),
                stores.stream().map(StoreVO::id).toList()
        );
    }
}
