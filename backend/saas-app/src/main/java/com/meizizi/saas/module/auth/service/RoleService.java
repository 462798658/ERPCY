package com.meizizi.saas.module.auth.service;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.meizizi.saas.common.error.BizException;
import com.meizizi.saas.common.error.ErrorCode;
import com.meizizi.saas.module.auth.dto.RoleSaveRequest;
import com.meizizi.saas.module.auth.dto.RoleVO;
import com.meizizi.saas.module.auth.entity.SysMenu;
import com.meizizi.saas.module.auth.entity.SysRole;
import com.meizizi.saas.module.auth.entity.SysRoleMenu;
import com.meizizi.saas.module.auth.entity.SysUserRole;
import com.meizizi.saas.module.auth.mapper.SysMenuMapper;
import com.meizizi.saas.module.auth.mapper.SysRoleMapper;
import com.meizizi.saas.module.auth.mapper.SysRoleMenuMapper;
import com.meizizi.saas.module.auth.mapper.SysUserRoleMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Map;
import java.util.Set;

@Service
public class RoleService {

    /** 数据范围编码：1全部 2本区域 3本门店 4本人 */
    private static final Map<String, Integer> DATA_SCOPE_CODES = Map.of(
            "ALL", 1, "REGION", 2, "STORE", 3, "SELF", 4);

    private final SysRoleMapper roleMapper;
    private final SysRoleMenuMapper roleMenuMapper;
    private final SysUserRoleMapper userRoleMapper;
    private final SysMenuMapper menuMapper;
    private final MenuService menuService;

    public RoleService(SysRoleMapper roleMapper,
                       SysRoleMenuMapper roleMenuMapper,
                       SysUserRoleMapper userRoleMapper,
                       SysMenuMapper menuMapper,
                       MenuService menuService) {
        this.roleMapper = roleMapper;
        this.roleMenuMapper = roleMenuMapper;
        this.userRoleMapper = userRoleMapper;
        this.menuMapper = menuMapper;
        this.menuService = menuService;
    }

    public List<RoleVO> list() {
        return roleMapper.selectList(Wrappers.<SysRole>lambdaQuery()
                        .orderByAsc(SysRole::getId))
                .stream()
                .map(this::toVO)
                .toList();
    }

    @Transactional(rollbackFor = Exception.class)
    public RoleVO create(RoleSaveRequest request) {
        String code = request.code().trim();
        Long exists = roleMapper.selectCount(Wrappers.<SysRole>lambdaQuery().eq(SysRole::getCode, code));
        if (exists != null && exists > 0) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "角色编码已存在");
        }
        SysRole role = new SysRole();
        role.setCode(code);
        applyEditable(role, request);
        role.setBuiltIn(0);
        roleMapper.insert(role);
        if (request.menuIds() != null) {
            replaceMenus(role.getId(), request.menuIds());
        }
        return toVO(role);
    }

    @Transactional(rollbackFor = Exception.class)
    public RoleVO update(Long id, RoleSaveRequest request) {
        SysRole role = require(id);
        applyEditable(role, request);
        roleMapper.updateById(role);
        if (request.menuIds() != null && !MenuService.ROLE_HQ_ADMIN.equals(role.getCode())) {
            replaceMenus(role.getId(), request.menuIds());
        }
        return toVO(require(id));
    }

    @Transactional(rollbackFor = Exception.class)
    public void delete(Long id) {
        SysRole role = require(id);
        if (role.getBuiltIn() != null && role.getBuiltIn() == 1) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "内置角色不可删除");
        }
        Long used = userRoleMapper.selectCount(
                Wrappers.<SysUserRole>lambdaQuery().eq(SysUserRole::getRoleId, id));
        if (used != null && used > 0) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "角色已分配给员工，请先解除关联");
        }
        roleMenuMapper.deleteByRoleId(id);
        roleMapper.deleteById(id);
    }

    @Transactional(rollbackFor = Exception.class)
    public void assignMenus(Long id, List<Long> menuIds) {
        SysRole role = require(id);
        if (MenuService.ROLE_HQ_ADMIN.equals(role.getCode())) {
            throw new BizException(ErrorCode.PARAM_INVALID.getCode(),
                    "总部管理员角色默认拥有全部权限，无需单独配置");
        }
        replaceMenus(id, menuIds);
    }

    public List<Long> getMenuIds(Long id) {
        SysRole role = require(id);
        if (MenuService.ROLE_HQ_ADMIN.equals(role.getCode())) {
            return menuService.listAll().stream().map(SysMenu::getId).toList();
        }
        return menuService.menuIdsForRole(id);
    }

    private void applyEditable(SysRole role, RoleSaveRequest request) {
        String dataScope = request.dataScope() == null ? "STORE" : request.dataScope().trim().toUpperCase();
        if (!DATA_SCOPE_CODES.containsKey(dataScope)) {
            throw new BizException(ErrorCode.PARAM_INVALID.getCode(), "数据范围仅支持 ALL/REGION/STORE/SELF");
        }
        role.setName(request.name().trim());
        role.setDataScope(DATA_SCOPE_CODES.get(dataScope));
        role.setStatus(request.status() == null ? 1 : request.status());
    }

    private void replaceMenus(Long roleId, List<Long> menuIds) {
        List<Long> distinctIds = menuIds == null ? List.of() : menuIds.stream().distinct().toList();
        if (!distinctIds.isEmpty()) {
            List<SysMenu> menus = menuMapper.selectBatchIds(distinctIds);
            if (menus.size() != distinctIds.size()) {
                throw new BizException(ErrorCode.PARAM_INVALID.getCode(), "存在无效的菜单权限");
            }
        }
        roleMenuMapper.deleteByRoleId(roleId);
        for (Long menuId : distinctIds) {
            SysRoleMenu relation = new SysRoleMenu();
            relation.setRoleId(roleId);
            relation.setMenuId(menuId);
            roleMenuMapper.insert(relation);
        }
    }

    private SysRole require(Long id) {
        SysRole role = roleMapper.selectById(id);
        if (role == null) {
            throw new BizException(ErrorCode.NOT_FOUND.getCode(), "角色不存在");
        }
        return role;
    }

    private RoleVO toVO(SysRole role) {
        List<Long> menuIds = MenuService.ROLE_HQ_ADMIN.equals(role.getCode())
                ? menuService.listAll().stream().map(SysMenu::getId).toList()
                : menuService.menuIdsForRole(role.getId());
        return new RoleVO(role.getId(), role.getCode(), role.getName(), dataScopeName(role.getDataScope()),
                role.getBuiltIn(), role.getStatus(), menuIds);
    }

    private String dataScopeName(Integer dataScope) {
        if (dataScope == null) {
            return "STORE";
        }
        return switch (dataScope) {
            case 1 -> "ALL";
            case 2 -> "REGION";
            case 4 -> "SELF";
            default -> "STORE";
        };
    }
}
