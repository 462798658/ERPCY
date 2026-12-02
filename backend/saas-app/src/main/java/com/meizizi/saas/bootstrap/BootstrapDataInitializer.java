package com.meizizi.saas.bootstrap;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.meizizi.saas.framework.tenant.TenantContext;
import com.meizizi.saas.module.auth.entity.SysRole;
import com.meizizi.saas.module.auth.entity.SysRoleMenu;
import com.meizizi.saas.module.auth.entity.SysUser;
import com.meizizi.saas.module.auth.entity.SysUserRole;
import com.meizizi.saas.module.auth.entity.SysUserStore;
import com.meizizi.saas.module.auth.mapper.SysRoleMapper;
import com.meizizi.saas.module.auth.mapper.SysRoleMenuMapper;
import com.meizizi.saas.module.auth.mapper.SysUserMapper;
import com.meizizi.saas.module.auth.mapper.SysUserRoleMapper;
import com.meizizi.saas.module.auth.mapper.SysUserStoreMapper;
import com.meizizi.saas.module.store.entity.BizStore;
import com.meizizi.saas.module.store.mapper.BizStoreMapper;
import com.meizizi.saas.module.tenant.entity.PlatTenant;
import com.meizizi.saas.module.tenant.mapper.PlatTenantMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;

/**
 * 演示数据初始化：租户 demo、管理员与店长账号、两家门店与角色菜单。
 * 逐实体幂等：已存在的记录跳过，缺失的补齐，便于既有库升级。生产环境请设置 saas.bootstrap.enabled=false。
 */
@Component
public class BootstrapDataInitializer implements ApplicationRunner {

    private static final Logger log = LoggerFactory.getLogger(BootstrapDataInitializer.class);

    private static final String DEMO_TENANT_CODE = "demo";
    private static final Long DEMO_TENANT_ID = 1001L;

    private static final List<Long> HQ_ADMIN_MENU_IDS = List.of(
            1001L, 4000L, 4100L, 4200L, 4300L,
            5000L, 5100L, 5200L, 5300L,
            6000L, 6100L, 6200L,
            7000L, 7100L, 7200L, 7300L, 7400L,
            8000L, 8100L, 8200L,
            2000L, 2010L, 2110L, 2210L, 2020L, 2030L,
            2101L, 2102L, 2103L, 2104L, 2105L,
            2201L, 2202L, 2203L, 2204L,
            2301L, 2302L, 2303L, 2304L,
            2401L, 2402L, 2403L, 2404L,
            3101L, 3102L, 3103L, 3110L, 3201L, 3202L, 3203L, 3204L, 3301L, 3302L, 3310L);
    private static final List<Long> STORE_MANAGER_MENU_IDS = List.of(
            1001L, 4000L, 4100L, 4200L,
            2000L, 2020L, 2304L,
            2401L, 2402L, 2403L, 2404L,
            3101L, 3102L, 3103L, 3110L, 3201L, 3202L, 3203L, 3204L, 3301L, 3302L, 3310L);

    private final PlatTenantMapper tenantMapper;
    private final SysUserMapper userMapper;
    private final SysRoleMapper roleMapper;
    private final SysRoleMenuMapper roleMenuMapper;
    private final SysUserRoleMapper userRoleMapper;
    private final SysUserStoreMapper userStoreMapper;
    private final BizStoreMapper storeMapper;
    private final PasswordEncoder passwordEncoder;
    private final boolean enabled;

    public BootstrapDataInitializer(PlatTenantMapper tenantMapper,
                                    SysUserMapper userMapper,
                                    SysRoleMapper roleMapper,
                                    SysRoleMenuMapper roleMenuMapper,
                                    SysUserRoleMapper userRoleMapper,
                                    SysUserStoreMapper userStoreMapper,
                                    BizStoreMapper storeMapper,
                                    PasswordEncoder passwordEncoder,
                                    @Value("${saas.bootstrap.enabled:true}") boolean enabled) {
        this.tenantMapper = tenantMapper;
        this.userMapper = userMapper;
        this.roleMapper = roleMapper;
        this.roleMenuMapper = roleMenuMapper;
        this.userRoleMapper = userRoleMapper;
        this.userStoreMapper = userStoreMapper;
        this.storeMapper = storeMapper;
        this.passwordEncoder = passwordEncoder;
        this.enabled = enabled;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void run(ApplicationArguments args) {
        if (!enabled) {
            return;
        }
        ensureTenant();

        TenantContext.set(new TenantContext.Holder(
                DEMO_TENANT_ID, 0L, "system", List.of(), List.of(), null, false, null));
        try {
            Long hqAdminRoleId = ensureRole(100201L, "HQ_ADMIN", "总部管理员", "ALL");
            Long storeManagerRoleId = ensureRole(100202L, "STORE_MANAGER", "门店店长", "STORE");
            Long store1Id = ensureStore(100301L, "S001", "小鹿中心店",
                    "上海市黄浦区南京东路 1 号", "021-00000001");
            Long store2Id = ensureStore(100302L, "S002", "小鹿万象城店",
                    "上海市闵行区吴中路 1599 号", "021-00000002");
            Long adminId = ensureUser(100101L, "admin", "admin123", "演示管理员", "13800000000", true);
            Long managerId = ensureUser(100102L, "manager", "manager123", "中心店店长", "13900000000", false);

            ensureUserRole(adminId, hqAdminRoleId);
            ensureUserStore(adminId, store1Id);
            ensureUserStore(adminId, store2Id);
            ensureUserRole(managerId, storeManagerRoleId);
            ensureUserStore(managerId, store1Id);

            ensureRoleMenus(hqAdminRoleId, HQ_ADMIN_MENU_IDS);
            ensureRoleMenus(storeManagerRoleId, STORE_MANAGER_MENU_IDS);

            log.info("演示数据初始化完成：租户 demo，管理员 admin/admin123，店长 manager/manager123");
        } finally {
            TenantContext.clear();
        }
    }

    private void ensureTenant() {
        Long exists = tenantMapper.selectCount(
                Wrappers.<PlatTenant>lambdaQuery().eq(PlatTenant::getCode, DEMO_TENANT_CODE));
        if (exists != null && exists > 0) {
            return;
        }
        PlatTenant tenant = new PlatTenant();
        tenant.setId(DEMO_TENANT_ID);
        tenant.setCode(DEMO_TENANT_CODE);
        tenant.setName("小鹿演示总部");
        tenant.setStatus(1);
        tenant.setExpireAt(LocalDateTime.now().plusYears(5));
        tenantMapper.insert(tenant);
    }

    private Long ensureRole(Long id, String code, String name, String dataScope) {
        SysRole existing = roleMapper.selectOne(
                Wrappers.<SysRole>lambdaQuery().eq(SysRole::getCode, code).last("limit 1"));
        if (existing != null) {
            return existing.getId();
        }
        SysRole role = new SysRole();
        role.setId(id);
        role.setCode(code);
        role.setName(name);
        role.setDataScope(dataScope);
        role.setBuiltIn(1);
        role.setStatus(1);
        roleMapper.insert(role);
        return role.getId();
    }

    private Long ensureStore(Long id, String code, String name, String address, String phone) {
        BizStore existing = storeMapper.selectOne(
                Wrappers.<BizStore>lambdaQuery().eq(BizStore::getStoreCode, code).last("limit 1"));
        if (existing != null) {
            return existing.getId();
        }
        BizStore store = new BizStore();
        store.setId(id);
        store.setStoreCode(code);
        store.setName(name);
        store.setAddress(address);
        store.setPhone(phone);
        store.setStatus(1);
        storeMapper.insert(store);
        return store.getId();
    }

    private Long ensureUser(Long id, String username, String rawPassword, String displayName,
                            String phone, boolean admin) {
        SysUser existing = userMapper.selectOne(
                Wrappers.<SysUser>lambdaQuery().eq(SysUser::getUsername, username).last("limit 1"));
        if (existing != null) {
            return existing.getId();
        }
        SysUser user = new SysUser();
        user.setId(id);
        user.setUsername(username);
        user.setPassword(passwordEncoder.encode(rawPassword));
        user.setDisplayName(displayName);
        user.setPhone(phone);
        user.setStatus(1);
        user.setIsAdmin(admin);
        userMapper.insert(user);
        return user.getId();
    }

    private void ensureUserRole(Long userId, Long roleId) {
        Long exists = userRoleMapper.selectCount(Wrappers.<SysUserRole>lambdaQuery()
                .eq(SysUserRole::getUserId, userId)
                .eq(SysUserRole::getRoleId, roleId));
        if (exists != null && exists > 0) {
            return;
        }
        SysUserRole relation = new SysUserRole();
        relation.setUserId(userId);
        relation.setRoleId(roleId);
        userRoleMapper.insert(relation);
    }

    private void ensureUserStore(Long userId, Long storeId) {
        Long exists = userStoreMapper.selectCount(Wrappers.<SysUserStore>lambdaQuery()
                .eq(SysUserStore::getUserId, userId)
                .eq(SysUserStore::getStoreId, storeId));
        if (exists != null && exists > 0) {
            return;
        }
        SysUserStore relation = new SysUserStore();
        relation.setUserId(userId);
        relation.setStoreId(storeId);
        userStoreMapper.insert(relation);
    }

    private void ensureRoleMenus(Long roleId, List<Long> menuIds) {
        for (Long menuId : menuIds) {
            Long exists = roleMenuMapper.selectCount(Wrappers.<SysRoleMenu>lambdaQuery()
                    .eq(SysRoleMenu::getRoleId, roleId)
                    .eq(SysRoleMenu::getMenuId, menuId));
            if (exists != null && exists > 0) {
                continue;
            }
            SysRoleMenu relation = new SysRoleMenu();
            relation.setRoleId(roleId);
            relation.setMenuId(menuId);
            roleMenuMapper.insert(relation);
        }
    }
}
