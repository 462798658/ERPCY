package com.meizizi.saas.bootstrap;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.meizizi.saas.framework.tenant.TenantContext;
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
 * 演示数据初始化：租户 demo、管理员与店长账号、两家门店。
 * 已存在租户时跳过，保证幂等。生产环境请设置 saas.bootstrap.enabled=false。
 */
@Component
public class BootstrapDataInitializer implements ApplicationRunner {

    private static final Logger log = LoggerFactory.getLogger(BootstrapDataInitializer.class);

    private static final String DEMO_TENANT_CODE = "demo";
    private static final Long DEMO_TENANT_ID = 1001L;
    private static final Long DEMO_ADMIN_USER_ID = 100101L;
    private static final Long DEMO_MANAGER_USER_ID = 100102L;
    private static final Long HQ_ADMIN_ROLE_ID = 100201L;
    private static final Long STORE_MANAGER_ROLE_ID = 100202L;
    private static final Long STORE_1_ID = 100301L;
    private static final Long STORE_2_ID = 100302L;

    private final PlatTenantMapper tenantMapper;
    private final SysUserMapper userMapper;
    private final SysRoleMapper roleMapper;
    private final SysUserRoleMapper userRoleMapper;
    private final SysUserStoreMapper userStoreMapper;
    private final BizStoreMapper storeMapper;
    private final PasswordEncoder passwordEncoder;
    private final boolean enabled;

    public BootstrapDataInitializer(PlatTenantMapper tenantMapper,
                                    SysUserMapper userMapper,
                                    SysRoleMapper roleMapper,
                                    SysUserRoleMapper userRoleMapper,
                                    SysUserStoreMapper userStoreMapper,
                                    BizStoreMapper storeMapper,
                                    PasswordEncoder passwordEncoder,
                                    @Value("${saas.bootstrap.enabled:true}") boolean enabled) {
        this.tenantMapper = tenantMapper;
        this.userMapper = userMapper;
        this.roleMapper = roleMapper;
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
        Long exists = tenantMapper.selectCount(
                Wrappers.<PlatTenant>lambdaQuery().eq(PlatTenant::getCode, DEMO_TENANT_CODE));
        if (exists != null && exists > 0) {
            log.info("演示租户已存在，跳过初始化");
            return;
        }

        createTenant();

        TenantContext.set(new TenantContext.Holder(
                DEMO_TENANT_ID, 0L, "system", List.of(), List.of(), null, false, null));
        try {
            createRoles();
            createStores();
            createAdmin();
            createStoreManager();
            log.info("演示数据初始化完成：租户 demo，管理员 admin/admin123，店长 manager/manager123");
        } finally {
            TenantContext.clear();
        }
    }

    private void createTenant() {
        PlatTenant tenant = new PlatTenant();
        tenant.setId(DEMO_TENANT_ID);
        tenant.setCode(DEMO_TENANT_CODE);
        tenant.setName("小鹿演示总部");
        tenant.setStatus(1);
        tenant.setExpireAt(LocalDateTime.now().plusYears(5));
        tenantMapper.insert(tenant);
    }

    private void createRoles() {
        SysRole hqAdmin = new SysRole();
        hqAdmin.setId(HQ_ADMIN_ROLE_ID);
        hqAdmin.setCode("HQ_ADMIN");
        hqAdmin.setName("总部管理员");
        hqAdmin.setDataScope("ALL");
        hqAdmin.setBuiltIn(1);
        hqAdmin.setStatus(1);
        roleMapper.insert(hqAdmin);

        SysRole storeManager = new SysRole();
        storeManager.setId(STORE_MANAGER_ROLE_ID);
        storeManager.setCode("STORE_MANAGER");
        storeManager.setName("门店店长");
        storeManager.setDataScope("STORE");
        storeManager.setBuiltIn(1);
        storeManager.setStatus(1);
        roleMapper.insert(storeManager);
    }

    private void createStores() {
        BizStore store1 = new BizStore();
        store1.setId(STORE_1_ID);
        store1.setStoreCode("S001");
        store1.setName("小鹿中心店");
        store1.setAddress("上海市黄浦区南京东路 1 号");
        store1.setPhone("021-00000001");
        store1.setStatus(1);
        storeMapper.insert(store1);

        BizStore store2 = new BizStore();
        store2.setId(STORE_2_ID);
        store2.setStoreCode("S002");
        store2.setName("小鹿万象城店");
        store2.setAddress("上海市闵行区吴中路 1599 号");
        store2.setPhone("021-00000002");
        store2.setStatus(1);
        storeMapper.insert(store2);
    }

    private void createAdmin() {
        SysUser admin = new SysUser();
        admin.setId(DEMO_ADMIN_USER_ID);
        admin.setUsername("admin");
        admin.setPassword(passwordEncoder.encode("admin123"));
        admin.setDisplayName("演示管理员");
        admin.setPhone("13800000000");
        admin.setStatus(1);
        admin.setIsAdmin(true);
        userMapper.insert(admin);

        bindRole(DEMO_ADMIN_USER_ID, HQ_ADMIN_ROLE_ID, 200101L);
        bindStore(DEMO_ADMIN_USER_ID, STORE_1_ID, 300101L);
        bindStore(DEMO_ADMIN_USER_ID, STORE_2_ID, 300102L);
    }

    private void createStoreManager() {
        SysUser manager = new SysUser();
        manager.setId(DEMO_MANAGER_USER_ID);
        manager.setUsername("manager");
        manager.setPassword(passwordEncoder.encode("manager123"));
        manager.setDisplayName("中心店店长");
        manager.setPhone("13900000000");
        manager.setStatus(1);
        manager.setIsAdmin(false);
        userMapper.insert(manager);

        bindRole(DEMO_MANAGER_USER_ID, STORE_MANAGER_ROLE_ID, 200102L);
        bindStore(DEMO_MANAGER_USER_ID, STORE_1_ID, 300103L);
    }

    private void bindRole(Long userId, Long roleId, Long id) {
        SysUserRole relation = new SysUserRole();
        relation.setId(id);
        relation.setUserId(userId);
        relation.setRoleId(roleId);
        userRoleMapper.insert(relation);
    }

    private void bindStore(Long userId, Long storeId, Long id) {
        SysUserStore relation = new SysUserStore();
        relation.setId(id);
        relation.setUserId(userId);
        relation.setStoreId(storeId);
        userStoreMapper.insert(relation);
    }
}
