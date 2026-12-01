package com.meizizi.saas.module.store.service;

import com.meizizi.saas.common.error.BizException;
import com.meizizi.saas.common.error.ErrorCode;
import com.meizizi.saas.framework.tenant.TenantContext;
import com.meizizi.saas.module.auth.entity.SysRole;
import com.meizizi.saas.module.auth.entity.SysUser;
import com.meizizi.saas.module.auth.mapper.SysUserMapper;
import com.meizizi.saas.module.auth.service.UserPermissionService;
import com.meizizi.saas.module.store.dto.StoreVO;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class StoreService {

    private final SysUserMapper userMapper;
    private final UserPermissionService permissionService;

    public StoreService(SysUserMapper userMapper, UserPermissionService permissionService) {
        this.userMapper = userMapper;
        this.permissionService = permissionService;
    }

    public List<StoreVO> listCurrentUserStores() {
        Long userId = TenantContext.getUserId();
        if (userId == null) {
            throw new BizException(ErrorCode.UNAUTHORIZED);
        }
        SysUser user = userMapper.selectById(userId);
        if (user == null) {
            throw new BizException(ErrorCode.UNAUTHORIZED);
        }
        boolean admin = Boolean.TRUE.equals(user.getIsAdmin());
        List<SysRole> roles = permissionService.loadRoles(userId);
        return permissionService.loadStores(userId, admin, roles);
    }
}
