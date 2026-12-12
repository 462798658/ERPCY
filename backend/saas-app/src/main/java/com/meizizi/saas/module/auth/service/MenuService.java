package com.meizizi.saas.module.auth.service;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.meizizi.saas.module.auth.dto.MenuVO;
import com.meizizi.saas.module.auth.entity.SysMenu;
import com.meizizi.saas.module.auth.entity.SysRole;
import com.meizizi.saas.module.auth.entity.SysRoleMenu;
import com.meizizi.saas.module.auth.mapper.SysMenuMapper;
import com.meizizi.saas.module.auth.mapper.SysRoleMenuMapper;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * 菜单读取与权限计算。emp_permission 按租户维护，emp_role_permission 记录授权关系。
 */
@Service
public class MenuService {

    public static final int TYPE_DIR = 1;
    public static final int TYPE_MENU = 2;
    public static final int TYPE_BUTTON = 3;
    public static final String ROLE_HQ_ADMIN = "HQ_ADMIN";

    private final SysMenuMapper menuMapper;
    private final SysRoleMenuMapper roleMenuMapper;

    public MenuService(SysMenuMapper menuMapper, SysRoleMenuMapper roleMenuMapper) {
        this.menuMapper = menuMapper;
        this.roleMenuMapper = roleMenuMapper;
    }

    public List<SysMenu> listAll() {
        return menuMapper.selectList(Wrappers.<SysMenu>lambdaQuery()
                .eq(SysMenu::getStatus, 1)
                .orderByAsc(SysMenu::getSort)
                .orderByAsc(SysMenu::getId));
    }

    public List<MenuVO> treeAll() {
        return buildTree(listAll(), true);
    }

    /**
     * 登录后返回给前端的可路由菜单（不含按钮），未授权为空。
     */
    public List<MenuVO> routableTree(boolean admin, List<SysRole> roles) {
        List<SysMenu> menus = menusForRoles(admin, roles).stream()
                .filter(menu -> !isButton(menu))
                .toList();
        return buildTree(menus, false);
    }

    public List<String> permissionsForRoles(boolean admin, List<SysRole> roles) {
        return menusForRoles(admin, roles).stream()
                .map(SysMenu::getPermission)
                .filter(permission -> permission != null && !permission.isBlank())
                .distinct()
                .toList();
    }

    public List<Long> menuIdsForRole(Long roleId) {
        return roleMenuMapper.selectList(Wrappers.<SysRoleMenu>lambdaQuery()
                        .eq(SysRoleMenu::getRoleId, roleId))
                .stream()
                .map(SysRoleMenu::getMenuId)
                .toList();
    }

    public boolean hasFullAccess(boolean admin, List<SysRole> roles) {
        return admin || roles.stream().anyMatch(role -> ROLE_HQ_ADMIN.equals(role.getCode()));
    }

    public List<SysMenu> menusForRoles(boolean admin, List<SysRole> roles) {
        List<SysMenu> all = listAll();
        if (hasFullAccess(admin, roles)) {
            return all;
        }
        List<Long> roleIds = roles.stream()
                .filter(role -> role.getStatus() == null || role.getStatus() == 1)
                .map(SysRole::getId)
                .toList();
        if (roleIds.isEmpty()) {
            return List.of();
        }
        List<Long> menuIds = roleMenuMapper.selectList(Wrappers.<SysRoleMenu>lambdaQuery()
                        .in(SysRoleMenu::getRoleId, roleIds))
                .stream()
                .map(SysRoleMenu::getMenuId)
                .distinct()
                .toList();
        if (menuIds.isEmpty()) {
            return List.of();
        }

        // 补齐祖先节点，避免只分配叶子菜单时父级目录丢失
        Map<Long, SysMenu> allById = new HashMap<>();
        all.forEach(menu -> allById.put(menu.getId(), menu));
        Set<Long> selected = new LinkedHashSet<>();
        for (Long menuId : menuIds) {
            Long current = menuId;
            while (current != null && current != 0L && allById.containsKey(current)
                    && selected.add(current)) {
                Long parentId = allById.get(current).getParentId();
                current = parentId;
            }
        }
        return all.stream().filter(menu -> selected.contains(menu.getId())).toList();
    }

    private List<MenuVO> buildTree(List<SysMenu> menus, boolean includeButtons) {
        Map<Long, List<SysMenu>> byParent = new HashMap<>();
        for (SysMenu menu : menus) {
            byParent.computeIfAbsent(menu.getParentId() == null ? 0L : menu.getParentId(),
                    key -> new ArrayList<>()).add(menu);
        }
        Set<Long> existing = new HashSet<>();
        menus.forEach(menu -> existing.add(menu.getId()));
        return buildChildren(0L, byParent, existing, includeButtons);
    }

    private List<MenuVO> buildChildren(Long parentId,
                                       Map<Long, List<SysMenu>> byParent,
                                       Set<Long> existing,
                                       boolean includeButtons) {
        List<SysMenu> children = byParent.getOrDefault(parentId, List.of()).stream()
                .filter(menu -> includeButtons || !isButton(menu))
                .sorted(Comparator.comparing(SysMenu::getSort, Comparator.nullsLast(Integer::compareTo))
                        .thenComparing(SysMenu::getId))
                .toList();
        List<MenuVO> result = new ArrayList<>();
        for (SysMenu menu : children) {
            if (parentId == 0L && menu.getParentId() != null && menu.getParentId() != 0L) {
                continue;
            }
            result.add(toVO(menu, buildChildren(menu.getId(), byParent, existing, includeButtons)));
        }
        // 处理父节点被过滤掉（例如停用）的孤立节点
        if (parentId == 0L) {
            for (SysMenu menu : menusOf(byParent)) {
                boolean orphan = menu.getParentId() != null && menu.getParentId() != 0L
                        && !existing.contains(menu.getParentId());
                if (orphan && (includeButtons || !isButton(menu))) {
                    result.add(toVO(menu, List.of()));
                }
            }
        }
        return result;
    }

    private List<SysMenu> menusOf(Map<Long, List<SysMenu>> byParent) {
        List<SysMenu> all = new ArrayList<>();
        byParent.values().forEach(all::addAll);
        return all;
    }

    private boolean isButton(SysMenu menu) {
        return menu.getType() != null && menu.getType() == TYPE_BUTTON;
    }

    private String typeName(Integer type) {
        if (type == null) {
            return "MENU";
        }
        return switch (type) {
            case TYPE_DIR -> "DIR";
            case TYPE_BUTTON -> "BUTTON";
            default -> "MENU";
        };
    }

    private MenuVO toVO(SysMenu menu, List<MenuVO> children) {
        return new MenuVO(menu.getId(), menu.getParentId(), menu.getName(), typeName(menu.getType()),
                menu.getPath(), menu.getPermission(), menu.getIcon(), menu.getSort(), children);
    }
}
