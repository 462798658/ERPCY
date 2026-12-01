package com.meizizi.saas.module.auth.service;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.meizizi.saas.common.api.PageResult;
import com.meizizi.saas.common.error.BizException;
import com.meizizi.saas.common.error.ErrorCode;
import com.meizizi.saas.framework.tenant.TenantContext;
import com.meizizi.saas.module.auth.dto.ResetPasswordRequest;
import com.meizizi.saas.module.auth.dto.UserCreateRequest;
import com.meizizi.saas.module.auth.dto.UserUpdateRequest;
import com.meizizi.saas.module.auth.dto.UserVO;
import com.meizizi.saas.module.auth.entity.SysRole;
import com.meizizi.saas.module.auth.entity.SysUser;
import com.meizizi.saas.module.auth.entity.SysUserRole;
import com.meizizi.saas.module.auth.entity.SysUserStore;
import com.meizizi.saas.module.auth.mapper.SysRoleMapper;
import com.meizizi.saas.module.auth.mapper.SysUserMapper;
import com.meizizi.saas.module.auth.mapper.SysUserRoleMapper;
import com.meizizi.saas.module.auth.mapper.SysUserStoreMapper;
import com.meizizi.saas.module.store.entity.BizStore;
import com.meizizi.saas.module.store.mapper.BizStoreMapper;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Objects;

@Service
public class UserService {

    private static final String DEFAULT_RESET_PASSWORD = "123456";

    private final SysUserMapper userMapper;
    private final SysUserRoleMapper userRoleMapper;
    private final SysUserStoreMapper userStoreMapper;
    private final SysRoleMapper roleMapper;
    private final BizStoreMapper storeMapper;
    private final PasswordEncoder passwordEncoder;

    public UserService(SysUserMapper userMapper,
                       SysUserRoleMapper userRoleMapper,
                       SysUserStoreMapper userStoreMapper,
                       SysRoleMapper roleMapper,
                       BizStoreMapper storeMapper,
                       PasswordEncoder passwordEncoder) {
        this.userMapper = userMapper;
        this.userRoleMapper = userRoleMapper;
        this.userStoreMapper = userStoreMapper;
        this.roleMapper = roleMapper;
        this.storeMapper = storeMapper;
        this.passwordEncoder = passwordEncoder;
    }

    public PageResult<UserVO> page(long pageNum, long pageSize, String keyword, Integer status) {
        Page<SysUser> page = new Page<>(Math.max(pageNum, 1), Math.min(Math.max(pageSize, 1), 100));
        var query = Wrappers.<SysUser>lambdaQuery();
        if (keyword != null && !keyword.isBlank()) {
            String like = keyword.trim();
            query.and(wrapper -> wrapper.like(SysUser::getUsername, like)
                    .or()
                    .like(SysUser::getDisplayName, like));
        }
        if (status != null) {
            query.eq(SysUser::getStatus, status);
        }
        query.orderByDesc(SysUser::getCreatedAt).orderByAsc(SysUser::getId);
        Page<SysUser> result = userMapper.selectPage(page, query);
        List<UserVO> records = result.getRecords().stream().map(this::toVO).toList();
        return new PageResult<>(result.getCurrent(), result.getSize(), result.getTotal(), records);
    }

    @Transactional(rollbackFor = Exception.class)
    public UserVO create(UserCreateRequest request) {
        String username = request.username().trim();
        Long exists = userMapper.selectCount(
                Wrappers.<SysUser>lambdaQuery().eq(SysUser::getUsername, username));
        if (exists != null && exists > 0) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "登录账号已存在");
        }
        List<Long> roleIds = validateRoleIds(request.roleIds());
        List<Long> storeIds = validateStoreIds(request.storeIds());

        SysUser user = new SysUser();
        user.setUsername(username);
        user.setPassword(passwordEncoder.encode(request.password()));
        user.setDisplayName(request.displayName());
        user.setPhone(request.phone());
        user.setStatus(request.status() == null ? 1 : request.status());
        user.setIsAdmin(false);
        userMapper.insert(user);

        replaceRoles(user.getId(), roleIds);
        replaceStores(user.getId(), storeIds);
        return requireVO(user.getId());
    }

    @Transactional(rollbackFor = Exception.class)
    public UserVO update(Long id, UserUpdateRequest request) {
        Long currentId = TenantContext.getUserId();
        if (currentId != null && currentId.equals(id)) {
            throw new BizException(ErrorCode.PARAM_INVALID.getCode(), "不能修改当前登录账号");
        }
        SysUser user = require(id);
        if (request.displayName() != null) {
            user.setDisplayName(request.displayName());
        }
        if (request.phone() != null) {
            user.setPhone(request.phone());
        }
        if (request.status() != null) {
            assertOperableStatus(user, request.status());
            user.setStatus(request.status());
        }
        userMapper.updateById(user);

        if (request.roleIds() != null) {
            replaceRoles(id, validateRoleIds(request.roleIds()));
        }
        if (request.storeIds() != null) {
            replaceStores(id, validateStoreIds(request.storeIds()));
        }
        return requireVO(id);
    }

    @Transactional(rollbackFor = Exception.class)
    public void delete(Long id) {
        Long currentId = TenantContext.getUserId();
        if (currentId != null && currentId.equals(id)) {
            throw new BizException(ErrorCode.PARAM_INVALID.getCode(), "不能删除当前登录账号");
        }
        SysUser user = require(id);
        if (Boolean.TRUE.equals(user.getIsAdmin())) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "内置管理员不可删除");
        }
        userRoleMapper.deleteByUserId(id);
        userStoreMapper.deleteByUserId(id);
        userMapper.deleteById(id);
    }

    public void updateStatus(Long id, Integer status) {
        SysUser user = require(id);
        assertOperableStatus(user, status);
        user.setStatus(status);
        userMapper.updateById(user);
    }

    public void resetPassword(Long id, ResetPasswordRequest request) {
        SysUser user = require(id);
        if (Boolean.TRUE.equals(user.getIsAdmin())) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "超级管理员密码不支持在此重置");
        }
        String password = request.password() == null || request.password().isBlank()
                ? DEFAULT_RESET_PASSWORD : request.password();
        user.setPassword(passwordEncoder.encode(password));
        userMapper.updateById(user);
    }

    private void assertOperableStatus(SysUser user, Integer status) {
        if (status == null || status == 1) {
            return;
        }
        if (Boolean.TRUE.equals(user.getIsAdmin())) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "内置管理员不可停用");
        }
        Long currentId = TenantContext.getUserId();
        if (currentId != null && currentId.equals(user.getId())) {
            throw new BizException(ErrorCode.PARAM_INVALID.getCode(), "不能停用当前登录账号");
        }
    }

    private void replaceRoles(Long userId, List<Long> roleIds) {
        userRoleMapper.deleteByUserId(userId);
        for (Long roleId : roleIds) {
            SysUserRole relation = new SysUserRole();
            relation.setUserId(userId);
            relation.setRoleId(roleId);
            userRoleMapper.insert(relation);
        }
    }

    private void replaceStores(Long userId, List<Long> storeIds) {
        userStoreMapper.deleteByUserId(userId);
        for (Long storeId : storeIds) {
            SysUserStore relation = new SysUserStore();
            relation.setUserId(userId);
            relation.setStoreId(storeId);
            userStoreMapper.insert(relation);
        }
    }

    private List<Long> validateRoleIds(List<Long> roleIds) {
        List<Long> distinct = normalizeIds(roleIds);
        if (distinct.isEmpty()) {
            return distinct;
        }
        List<SysRole> roles = roleMapper.selectBatchIds(distinct);
        if (roles.size() != distinct.size()) {
            throw new BizException(ErrorCode.PARAM_INVALID.getCode(), "存在无效的角色");
        }
        return distinct;
    }

    private List<Long> validateStoreIds(List<Long> storeIds) {
        List<Long> distinct = normalizeIds(storeIds);
        if (distinct.isEmpty()) {
            return distinct;
        }
        List<BizStore> stores = storeMapper.selectBatchIds(distinct);
        if (stores.size() != distinct.size()) {
            throw new BizException(ErrorCode.PARAM_INVALID.getCode(), "存在无效的门店");
        }
        return distinct;
    }

    private List<Long> normalizeIds(List<Long> ids) {
        if (ids == null) {
            return List.of();
        }
        return ids.stream().filter(Objects::nonNull).distinct().toList();
    }

    private SysUser require(Long id) {
        SysUser user = userMapper.selectById(id);
        if (user == null) {
            throw new BizException(ErrorCode.NOT_FOUND.getCode(), "员工不存在");
        }
        return user;
    }

    private UserVO requireVO(Long id) {
        return toVO(require(id));
    }

    private UserVO toVO(SysUser user) {
        List<Long> roleIds = userRoleMapper.selectList(Wrappers.<SysUserRole>lambdaQuery()
                        .eq(SysUserRole::getUserId, user.getId()))
                .stream().map(SysUserRole::getRoleId).toList();
        List<Long> storeIds = userStoreMapper.selectList(Wrappers.<SysUserStore>lambdaQuery()
                        .eq(SysUserStore::getUserId, user.getId()))
                .stream().map(SysUserStore::getStoreId).toList();
        return new UserVO(user.getId(), user.getUsername(), user.getDisplayName(), user.getPhone(),
                user.getStatus(), Boolean.TRUE.equals(user.getIsAdmin()), roleIds, storeIds,
                user.getCreatedAt());
    }
}
