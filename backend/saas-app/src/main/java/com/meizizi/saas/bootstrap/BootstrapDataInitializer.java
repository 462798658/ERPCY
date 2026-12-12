package com.meizizi.saas.bootstrap;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.meizizi.saas.framework.tenant.TenantContext;
import com.meizizi.saas.module.auth.entity.SysMenu;
import com.meizizi.saas.module.auth.entity.SysRole;
import com.meizizi.saas.module.auth.entity.SysRoleMenu;
import com.meizizi.saas.module.auth.entity.SysUser;
import com.meizizi.saas.module.auth.entity.SysUserRole;
import com.meizizi.saas.module.auth.entity.SysUserStore;
import com.meizizi.saas.module.auth.mapper.SysMenuMapper;
import com.meizizi.saas.module.auth.mapper.SysRoleMapper;
import com.meizizi.saas.module.auth.mapper.SysRoleMenuMapper;
import com.meizizi.saas.module.auth.mapper.SysUserMapper;
import com.meizizi.saas.module.auth.mapper.SysUserRoleMapper;
import com.meizizi.saas.module.auth.mapper.SysUserStoreMapper;
import com.meizizi.saas.module.basic.crud.GenericCrudService;
import com.meizizi.saas.module.basic.entity.DishCategory;
import com.meizizi.saas.module.basic.entity.DishInfo;
import com.meizizi.saas.module.basic.entity.TblArea;
import com.meizizi.saas.module.basic.entity.TblTable;
import com.meizizi.saas.module.basic.mapper.DishCategoryMapper;
import com.meizizi.saas.module.basic.mapper.DishInfoMapper;
import com.meizizi.saas.module.basic.mapper.TblAreaMapper;
import com.meizizi.saas.module.basic.mapper.TblTableMapper;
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

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;

/**
 * 演示数据初始化：租户 demo、总部/门店账号、门店、菜单权限与基础资料样例。
 * 逐实体幂等：已存在的记录跳过，缺失的补齐。生产环境请设置 saas.bootstrap.enabled=false。
 */
@Component
public class BootstrapDataInitializer implements ApplicationRunner {

    private static final Logger log = LoggerFactory.getLogger(BootstrapDataInitializer.class);

    private static final String DEMO_TENANT_CODE = "demo";
    private static final Long DEMO_TENANT_ID = 1001L;

    private static final Long STORE_1_ID = 100301L;
    private static final Long STORE_2_ID = 100302L;

    private static final Long ROLE_HQ_ADMIN_ID = 100201L;
    private static final Long ROLE_STORE_MANAGER_ID = 100202L;
    private static final Long USER_ADMIN_ID = 100101L;
    private static final Long USER_MANAGER_ID = 100102L;

    private record PermSeed(Long id, Long parentId, String name, int type,
                            String path, String code, String icon, int sort) {
    }

    private static final List<PermSeed> PERMISSIONS = List.of(
            new PermSeed(1001L, 0L, "工作台", 2, "/dashboard", "dashboard:view", "Odometer", 10),
            new PermSeed(2000L, 0L, "基础资料", 1, "/basic", "basic:view", "Dish", 20),
            new PermSeed(2100L, 2000L, "桌台管理", 1, "/basic/table", "basic:table:view", "Grid", 10),
            new PermSeed(2101L, 2100L, "桌台区域", 2, "/basic/table/area", "basic:tableArea:list", "MapLocation", 1),
            new PermSeed(2111L, 2101L, "新增区域", 3, "", "basic:tableArea:create", "", 1),
            new PermSeed(2112L, 2101L, "编辑区域", 3, "", "basic:tableArea:update", "", 2),
            new PermSeed(2113L, 2101L, "删除区域", 3, "", "basic:tableArea:delete", "", 3),
            new PermSeed(2102L, 2100L, "桌台管理", 2, "/basic/table/list", "basic:table:list", "Menu", 2),
            new PermSeed(2121L, 2102L, "新增桌台", 3, "", "basic:table:create", "", 1),
            new PermSeed(2122L, 2102L, "编辑桌台", 3, "", "basic:table:update", "", 2),
            new PermSeed(2123L, 2102L, "删除桌台", 3, "", "basic:table:delete", "", 3),
            new PermSeed(2200L, 2000L, "菜品管理", 1, "/basic/dish", "basic:dish:view", "Food", 20),
            new PermSeed(2201L, 2200L, "菜品分类", 2, "/basic/dish/category", "basic:dishCategory:list", "Files", 1),
            new PermSeed(2211L, 2201L, "新增分类", 3, "", "basic:dishCategory:create", "", 1),
            new PermSeed(2212L, 2201L, "编辑分类", 3, "", "basic:dishCategory:update", "", 2),
            new PermSeed(2213L, 2201L, "删除分类", 3, "", "basic:dishCategory:delete", "", 3),
            new PermSeed(2202L, 2200L, "菜品资料", 2, "/basic/dish/list", "basic:dish:list", "Dish", 2),
            new PermSeed(2221L, 2202L, "新增菜品", 3, "", "basic:dish:create", "", 1),
            new PermSeed(2222L, 2202L, "编辑菜品", 3, "", "basic:dish:update", "", 2),
            new PermSeed(2223L, 2202L, "删除菜品", 3, "", "basic:dish:delete", "", 3),
            new PermSeed(2103L, 2100L, "附加费设置", 2, "/basic/table/surcharge", "basic:surcharge:list", "Money", 3),
            new PermSeed(2141L, 2103L, "新增附加费", 3, "", "basic:surcharge:create", "", 1),
            new PermSeed(2142L, 2103L, "编辑附加费", 3, "", "basic:surcharge:update", "", 2),
            new PermSeed(2143L, 2103L, "删除附加费", 3, "", "basic:surcharge:delete", "", 3),
            new PermSeed(2203L, 2200L, "套餐设置", 2, "/basic/dish/package", "basic:package:list", "Box", 3),
            new PermSeed(2241L, 2203L, "新增套餐", 3, "", "basic:package:create", "", 1),
            new PermSeed(2242L, 2203L, "编辑套餐", 3, "", "basic:package:update", "", 2),
            new PermSeed(2243L, 2203L, "删除套餐", 3, "", "basic:package:delete", "", 3),
            new PermSeed(2204L, 2200L, "做法设置", 2, "/basic/dish/flavor", "basic:flavor:list", "Operation", 4),
            new PermSeed(2244L, 2204L, "新增做法", 3, "", "basic:flavor:create", "", 1),
            new PermSeed(2245L, 2204L, "编辑做法", 3, "", "basic:flavor:update", "", 2),
            new PermSeed(2246L, 2204L, "删除做法", 3, "", "basic:flavor:delete", "", 3),
            new PermSeed(2205L, 2200L, "单位设置", 2, "/basic/dish/unit", "basic:unit:list", "ScaleToOriginal", 5),
            new PermSeed(2247L, 2205L, "新增单位", 3, "", "basic:unit:create", "", 1),
            new PermSeed(2248L, 2205L, "编辑单位", 3, "", "basic:unit:update", "", 2),
            new PermSeed(2249L, 2205L, "删除单位", 3, "", "basic:unit:delete", "", 3),
            new PermSeed(2206L, 2200L, "规格设置", 2, "/basic/dish/spec", "basic:spec:list", "SetUp", 6),
            new PermSeed(2251L, 2206L, "新增规格", 3, "", "basic:spec:create", "", 1),
            new PermSeed(2252L, 2206L, "编辑规格", 3, "", "basic:spec:update", "", 2),
            new PermSeed(2253L, 2206L, "删除规格", 3, "", "basic:spec:delete", "", 3),
            new PermSeed(2207L, 2200L, "菜品角标", 2, "/basic/dish/tag", "basic:tag:list", "PriceTag", 7),
            new PermSeed(2254L, 2207L, "新增角标", 3, "", "basic:tag:create", "", 1),
            new PermSeed(2255L, 2207L, "编辑角标", 3, "", "basic:tag:update", "", 2),
            new PermSeed(2256L, 2207L, "删除角标", 3, "", "basic:tag:delete", "", 3),
            new PermSeed(2208L, 2200L, "一菜多吃", 2, "/basic/dish/multi-eat", "basic:multiEat:list", "DishDot", 8),
            new PermSeed(2257L, 2208L, "新增方案", 3, "", "basic:multiEat:create", "", 1),
            new PermSeed(2258L, 2208L, "编辑方案", 3, "", "basic:multiEat:update", "", 2),
            new PermSeed(2259L, 2208L, "删除方案", 3, "", "basic:multiEat:delete", "", 3),
            new PermSeed(2209L, 2200L, "财务分类", 2, "/basic/dish/finance-category", "basic:financeCategory:list", "Coin", 9),
            new PermSeed(2261L, 2209L, "新增分类", 3, "", "basic:financeCategory:create", "", 1),
            new PermSeed(2262L, 2209L, "编辑分类", 3, "", "basic:financeCategory:update", "", 2),
            new PermSeed(2263L, 2209L, "删除分类", 3, "", "basic:financeCategory:delete", "", 3),
            new PermSeed(2300L, 2000L, "经营设置", 1, "/basic/setting", "basic:setting:view", "Tools", 30),
            new PermSeed(2301L, 2300L, "扫码点餐设置", 2, "/basic/setting/scan-order", "basic:scanOrder:list", "Iphone", 1),
            new PermSeed(2311L, 2301L, "保存设置", 3, "", "basic:scanOrder:update", "", 1),
            new PermSeed(2302L, 2300L, "菜品提成规则", 2, "/basic/setting/dish-commission", "basic:dishCommission:list", "TrendCharts", 2),
            new PermSeed(2312L, 2302L, "新增规则", 3, "", "basic:dishCommission:create", "", 1),
            new PermSeed(2313L, 2302L, "编辑规则", 3, "", "basic:dishCommission:update", "", 2),
            new PermSeed(2314L, 2302L, "删除规则", 3, "", "basic:dishCommission:delete", "", 3),
            new PermSeed(2303L, 2300L, "预订提成规则", 2, "/basic/setting/reserve-commission", "basic:reserveCommission:list", "Tickets", 3),
            new PermSeed(2315L, 2303L, "新增规则", 3, "", "basic:reserveCommission:create", "", 1),
            new PermSeed(2316L, 2303L, "编辑规则", 3, "", "basic:reserveCommission:update", "", 2),
            new PermSeed(2317L, 2303L, "删除规则", 3, "", "basic:reserveCommission:delete", "", 3),
            new PermSeed(2304L, 2300L, "必点菜设置", 2, "/basic/setting/must-order", "basic:mustOrder:list", "Star", 4),
            new PermSeed(2318L, 2304L, "新增必点菜", 3, "", "basic:mustOrder:create", "", 1),
            new PermSeed(2319L, 2304L, "编辑必点菜", 3, "", "basic:mustOrder:update", "", 2),
            new PermSeed(2320L, 2304L, "删除必点菜", 3, "", "basic:mustOrder:delete", "", 3),
            new PermSeed(2305L, 2300L, "付款方式", 2, "/basic/setting/payment", "basic:payment:list", "CreditCard", 5),
            new PermSeed(2321L, 2305L, "新增付款方式", 3, "", "basic:payment:create", "", 1),
            new PermSeed(2322L, 2305L, "编辑付款方式", 3, "", "basic:payment:update", "", 2),
            new PermSeed(2323L, 2305L, "删除付款方式", 3, "", "basic:payment:delete", "", 3),
            new PermSeed(2306L, 2300L, "常用备注", 2, "/basic/setting/remark", "basic:remark:list", "ChatLineSquare", 6),
            new PermSeed(2324L, 2306L, "新增备注", 3, "", "basic:remark:create", "", 1),
            new PermSeed(2325L, 2306L, "编辑备注", 3, "", "basic:remark:update", "", 2),
            new PermSeed(2326L, 2306L, "删除备注", 3, "", "basic:remark:delete", "", 3),
            new PermSeed(2307L, 2300L, "自助餐收费规则", 2, "/basic/setting/buffet", "basic:buffet:list", "ForkSpoon", 7),
            new PermSeed(2327L, 2307L, "新增规则", 3, "", "basic:buffet:create", "", 1),
            new PermSeed(2328L, 2307L, "编辑规则", 3, "", "basic:buffet:update", "", 2),
            new PermSeed(2329L, 2307L, "删除规则", 3, "", "basic:buffet:delete", "", 3),
            new PermSeed(2308L, 2300L, "叫号取餐设置", 2, "/basic/setting/queue", "basic:queue:list", "Bell", 8),
            new PermSeed(2330L, 2308L, "保存设置", 3, "", "basic:queue:update", "", 1),
            new PermSeed(2309L, 2300L, "KDS 设置", 2, "/basic/setting/kds", "basic:kds:list", "Monitor", 9),
            new PermSeed(2331L, 2309L, "保存设置", 3, "", "basic:kds:update", "", 1),
            new PermSeed(2004L, 0L, "门店管理", 2, "/stores", "store:list", "Shop", 30),
            new PermSeed(3000L, 0L, "系统管理", 1, "/system", "system:view", "Setting", 90),
            new PermSeed(3001L, 3000L, "员工管理", 2, "/system/users", "system:user:list", "User", 1),
            new PermSeed(3101L, 3001L, "新增员工", 3, "", "system:user:create", "", 1),
            new PermSeed(3102L, 3001L, "编辑员工", 3, "", "system:user:update", "", 2),
            new PermSeed(3103L, 3001L, "删除员工", 3, "", "system:user:delete", "", 3),
            new PermSeed(3104L, 3001L, "重置密码", 3, "", "system:user:reset", "", 4),
            new PermSeed(3105L, 3001L, "分配门店", 3, "", "system:user:assign", "", 5),
            new PermSeed(3002L, 3000L, "角色权限", 2, "/system/roles", "system:role:list", "Avatar", 2),
            new PermSeed(3201L, 3002L, "新增角色", 3, "", "system:role:create", "", 1),
            new PermSeed(3202L, 3002L, "编辑角色", 3, "", "system:role:update", "", 2),
            new PermSeed(3203L, 3002L, "删除角色", 3, "", "system:role:delete", "", 3),
            new PermSeed(3204L, 3002L, "分配权限", 3, "", "system:role:assign", "", 4)
    );

    private static final List<Long> STORE_MANAGER_PERM_IDS = List.of(
            1001L, 2000L, 2100L, 2101L, 2102L, 2200L, 2201L, 2202L, 2004L,
            2103L, 2203L, 2204L, 2205L, 2206L, 2207L, 2208L, 2209L,
            2300L, 2301L, 2302L, 2303L, 2304L, 2305L, 2306L, 2307L, 2308L, 2309L);

    private final PlatTenantMapper tenantMapper;
    private final SysUserMapper userMapper;
    private final SysRoleMapper roleMapper;
    private final SysRoleMenuMapper roleMenuMapper;
    private final SysUserRoleMapper userRoleMapper;
    private final SysUserStoreMapper userStoreMapper;
    private final BizStoreMapper storeMapper;
    private final SysMenuMapper menuMapper;
    private final TblAreaMapper areaMapper;
    private final TblTableMapper tableMapper;
    private final DishCategoryMapper categoryMapper;
    private final DishInfoMapper dishMapper;
    private final GenericCrudService crudService;
    private final PasswordEncoder passwordEncoder;
    private final boolean enabled;

    public BootstrapDataInitializer(PlatTenantMapper tenantMapper,
                                    SysUserMapper userMapper,
                                    SysRoleMapper roleMapper,
                                    SysRoleMenuMapper roleMenuMapper,
                                    SysUserRoleMapper userRoleMapper,
                                    SysUserStoreMapper userStoreMapper,
                                    BizStoreMapper storeMapper,
                                    SysMenuMapper menuMapper,
                                    TblAreaMapper areaMapper,
                                    TblTableMapper tableMapper,
                                    DishCategoryMapper categoryMapper,
                                    DishInfoMapper dishMapper,
                                    GenericCrudService crudService,
                                    PasswordEncoder passwordEncoder,
                                    @Value("${saas.bootstrap.enabled:true}") boolean enabled) {
        this.tenantMapper = tenantMapper;
        this.userMapper = userMapper;
        this.roleMapper = roleMapper;
        this.roleMenuMapper = roleMenuMapper;
        this.userRoleMapper = userRoleMapper;
        this.userStoreMapper = userStoreMapper;
        this.storeMapper = storeMapper;
        this.menuMapper = menuMapper;
        this.areaMapper = areaMapper;
        this.tableMapper = tableMapper;
        this.categoryMapper = categoryMapper;
        this.dishMapper = dishMapper;
        this.crudService = crudService;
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
                DEMO_TENANT_ID, 0L, "system", List.of(), List.of(), STORE_1_ID, false, null));
        try {
            ensureRole(ROLE_HQ_ADMIN_ID, "HQ_ADMIN", "总部管理员", 1);
            ensureRole(ROLE_STORE_MANAGER_ID, "STORE_MANAGER", "门店店长", 3);
            ensureStore(STORE_1_ID, "S001", "小鹿中心店",
                    "上海市黄浦区南京东路 1 号", "021-00000001");
            ensureStore(STORE_2_ID, "S002", "小鹿万象城店",
                    "上海市闵行区吴中路 1599 号", "021-00000002");
            ensureUser(USER_ADMIN_ID, "admin", "admin123", "演示管理员", "13800000000", true);
            ensureUser(USER_MANAGER_ID, "manager", "manager123", "中心店店长", "13900000000", false);

            ensureUserRole(USER_ADMIN_ID, ROLE_HQ_ADMIN_ID);
            ensureUserStore(USER_ADMIN_ID, STORE_1_ID, 1);
            ensureUserStore(USER_ADMIN_ID, STORE_2_ID, 0);
            ensureUserRole(USER_MANAGER_ID, ROLE_STORE_MANAGER_ID);
            ensureUserStore(USER_MANAGER_ID, STORE_1_ID, 1);

            for (PermSeed seed : PERMISSIONS) {
                ensurePermission(seed);
            }
            for (PermSeed seed : PERMISSIONS) {
                ensureRoleMenu(ROLE_HQ_ADMIN_ID, seed.id());
            }
            for (Long permId : STORE_MANAGER_PERM_IDS) {
                ensureRoleMenu(ROLE_STORE_MANAGER_ID, permId);
            }

            ensureArea(101001L, STORE_1_ID, "A01", "A区大厅", 1, 40, 1);
            ensureArea(101002L, STORE_1_ID, "B01", "B区包间", 2, 24, 2);
            ensureTable(101101L, STORE_1_ID, 101001L, "A01", "A区01号桌", 1, 4, 1);
            ensureTable(101102L, STORE_1_ID, 101001L, "A02", "A区02号桌", 1, 4, 2);
            ensureTable(101103L, STORE_1_ID, 101002L, "B01", "B区包间01", 4, 10, 3);

            ensureCategory(201001L, "RC", "热菜", 1);
            ensureCategory(201002L, "LC", "凉菜", 2);
            ensureCategory(201003L, "DR", "饮品", 3);
            ensureDish(301001L, "D001", "宫保鸡丁", 201001L, new BigDecimal("38.00"), 1);
            ensureDish(301002L, "D002", "鱼香肉丝", 201001L, new BigDecimal("32.00"), 2);
            ensureDish(301003L, "D003", "凉拌黄瓜", 201002L, new BigDecimal("16.00"), 3);
            ensureDish(301004L, "D004", "鲜榨橙汁", 201003L, new BigDecimal("18.00"), 4);

            seedBasicConfig();

            log.info("演示数据初始化完成：租户 demo，管理员 admin/admin123，店长 manager/manager123");
        } finally {
            TenantContext.clear();
        }
    }

    /**
     * 基础资料演示数据：仅当对应资源为空时写入，避免覆盖用户维护的数据。
     */
    private void seedBasicConfig() {
        if (crudService.list("unit", null, null).isEmpty()) {
            seed("unit",
                    Map.of("unit_code", "FEN", "unit_name", "份", "unit_type", 1,
                            "is_decimal", 0, "sort_no", 1, "status", 1),
                    Map.of("unit_code", "LI", "unit_name", "例", "unit_type", 1,
                            "is_decimal", 0, "sort_no", 2, "status", 1),
                    Map.of("unit_code", "JIN", "unit_name", "斤", "unit_type", 2,
                            "is_decimal", 1, "sort_no", 3, "status", 1),
                    Map.of("unit_code", "ML", "unit_name", "毫升", "unit_type", 3,
                            "is_decimal", 1, "sort_no", 4, "status", 1));
        }
        if (crudService.list("tag", null, null).isEmpty()) {
            seed("tag",
                    Map.of("tag_name", "招牌", "tag_color", "#FF4D4F", "tag_type", 3,
                            "sort_no", 1, "status", 1),
                    Map.of("tag_name", "新品", "tag_color", "#52C41A", "tag_type", 2,
                            "sort_no", 2, "status", 1));
        }
        if (crudService.list("financeCategory", null, null).isEmpty()) {
            seed("financeCategory",
                    Map.of("finance_code", "FOOD", "finance_name", "菜品收入",
                            "tax_rate", new BigDecimal("0.060000"), "sort_no", 1, "status", 1),
                    Map.of("finance_code", "DRINK", "finance_name", "酒水收入",
                            "tax_rate", new BigDecimal("0.060000"), "sort_no", 2, "status", 1));
        }
        if (crudService.list("payment", null, null).isEmpty()) {
            seed("payment",
                    Map.of("pay_code", "CASH", "pay_name", "现金", "pay_type", 1,
                            "is_need_change", 1, "is_open_cash_box", 1, "sort_no", 1, "status", 1),
                    Map.of("pay_code", "WECHAT", "pay_name", "微信", "pay_type", 2,
                            "channel_code", "WECHAT", "is_allow_refund", 1, "fee_rate", new BigDecimal("0.006000"),
                            "sort_no", 2, "status", 1),
                    Map.of("pay_code", "ALIPAY", "pay_name", "支付宝", "pay_type", 2,
                            "channel_code", "ALIPAY", "is_allow_refund", 1, "fee_rate", new BigDecimal("0.006000"),
                            "sort_no", 3, "status", 1),
                    Map.of("pay_code", "BANK", "pay_name", "银行卡", "pay_type", 3,
                            "channel_code", "BANK", "is_allow_refund", 1, "fee_rate", new BigDecimal("0.005000"),
                            "sort_no", 4, "status", 1),
                    Map.of("pay_code", "MEMBER", "pay_name", "会员储值", "pay_type", 4,
                            "is_need_change", 0, "sort_no", 5, "status", 1),
                    Map.of("pay_code", "CREDIT", "pay_name", "企业挂账", "pay_type", 5,
                            "is_need_check", 1, "sort_no", 6, "status", 1),
                    Map.of("pay_code", "GROUPON", "pay_name", "团购券", "pay_type", 6,
                            "is_need_check", 1, "sort_no", 7, "status", 1));
        }
        if (crudService.list("remark", null, null).isEmpty()) {
            seed("remark",
                    Map.of("remark_type", 1, "content", "不要发票", "sort_no", 1, "status", 1),
                    Map.of("remark_type", 2, "content", "少辣", "sort_no", 2, "status", 1),
                    Map.of("remark_type", 2, "content", "不要香菜", "sort_no", 3, "status", 1),
                    Map.of("remark_type", 3, "content", "菜品质量问题", "sort_no", 4, "status", 1));
        }
        if (crudService.list("surcharge", null, null).isEmpty()) {
            seed("surcharge",
                    Map.of("surcharge_code", "TEA", "surcharge_name", "茶位费", "surcharge_type", 1,
                            "calc_type", 1, "amount", new BigDecimal("2.00"), "is_auto", 1,
                            "is_can_cancel", 1, "sort_no", 1, "status", 1));
        }
    }

    @SafeVarargs
    private void seed(String key, Map<String, Object>... rows) {
        for (Map<String, Object> row : rows) {
            crudService.create(key, row);
        }
    }

    private void ensureTenant() {
        Long exists = tenantMapper.selectCount(
                Wrappers.<PlatTenant>lambdaQuery().eq(PlatTenant::getTenantNo, DEMO_TENANT_CODE));
        if (exists != null && exists > 0) {
            return;
        }
        PlatTenant tenant = new PlatTenant();
        tenant.setId(DEMO_TENANT_ID);
        tenant.setTenantNo(DEMO_TENANT_CODE);
        tenant.setTenantName("小鹿演示总部");
        tenant.setStatus(1);
        tenant.setExpireAt(LocalDateTime.now().plusYears(5));
        tenantMapper.insert(tenant);
    }

    private void ensureRole(Long id, String code, String name, int dataScope) {
        SysRole existing = roleMapper.selectOne(
                Wrappers.<SysRole>lambdaQuery().eq(SysRole::getCode, code).last("limit 1"));
        if (existing != null) {
            return;
        }
        SysRole role = new SysRole();
        role.setId(id);
        role.setCode(code);
        role.setName(name);
        role.setDataScope(dataScope);
        role.setBuiltIn(1);
        role.setStatus(1);
        roleMapper.insert(role);
    }

    private void ensureStore(Long id, String code, String name, String address, String phone) {
        BizStore existing = storeMapper.selectOne(
                Wrappers.<BizStore>lambdaQuery().eq(BizStore::getStoreCode, code).last("limit 1"));
        if (existing != null) {
            return;
        }
        BizStore store = new BizStore();
        store.setId(id);
        store.setStoreCode(code);
        store.setName(name);
        store.setAddress(address);
        store.setPhone(phone);
        store.setStatus(1);
        storeMapper.insert(store);
    }

    private void ensureUser(Long id, String username, String rawPassword, String displayName,
                            String phone, boolean admin) {
        SysUser existing = userMapper.selectOne(
                Wrappers.<SysUser>lambdaQuery().eq(SysUser::getUsername, username).last("limit 1"));
        if (existing != null) {
            return;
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

    private void ensureUserStore(Long userId, Long storeId, int isDefault) {
        Long exists = userStoreMapper.selectCount(Wrappers.<SysUserStore>lambdaQuery()
                .eq(SysUserStore::getUserId, userId)
                .eq(SysUserStore::getStoreId, storeId));
        if (exists != null && exists > 0) {
            return;
        }
        SysUserStore relation = new SysUserStore();
        relation.setUserId(userId);
        relation.setStoreId(storeId);
        relation.setIsDefault(isDefault);
        userStoreMapper.insert(relation);
    }

    private void ensurePermission(PermSeed seed) {
        Long exists = menuMapper.selectCount(Wrappers.<SysMenu>lambdaQuery()
                .eq(SysMenu::getPermission, seed.code()));
        if (exists != null && exists > 0) {
            return;
        }
        SysMenu menu = new SysMenu();
        menu.setId(seed.id());
        menu.setParentId(seed.parentId());
        menu.setName(seed.name());
        menu.setType(seed.type());
        menu.setPath(seed.path());
        menu.setPermission(seed.code());
        menu.setIcon(seed.icon());
        menu.setSort(seed.sort());
        menu.setStatus(1);
        menuMapper.insert(menu);
    }

    private void ensureRoleMenu(Long roleId, Long permId) {
        Long exists = roleMenuMapper.selectCount(Wrappers.<SysRoleMenu>lambdaQuery()
                .eq(SysRoleMenu::getRoleId, roleId)
                .eq(SysRoleMenu::getMenuId, permId));
        if (exists != null && exists > 0) {
            return;
        }
        SysRoleMenu relation = new SysRoleMenu();
        relation.setRoleId(roleId);
        relation.setMenuId(permId);
        roleMenuMapper.insert(relation);
    }

    private void ensureArea(Long id, Long storeId, String areaNo, String areaName,
                            int areaType, int seatCount, int sortNo) {
        Long exists = areaMapper.selectCount(Wrappers.<TblArea>lambdaQuery()
                .eq(TblArea::getStoreId, storeId)
                .eq(TblArea::getAreaNo, areaNo));
        if (exists != null && exists > 0) {
            return;
        }
        TblArea area = new TblArea();
        area.setId(id);
        area.setStoreId(storeId);
        area.setAreaNo(areaNo);
        area.setAreaName(areaName);
        area.setFloorNo("1F");
        area.setAreaType(areaType);
        area.setSeatCount(seatCount);
        area.setIsShowMap(1);
        area.setSortNo(sortNo);
        area.setStatus(1);
        areaMapper.insert(area);
    }

    private void ensureTable(Long id, Long storeId, Long areaId, String tableNo, String tableName,
                             int tableType, int seatCount, int sortNo) {
        Long exists = tableMapper.selectCount(Wrappers.<TblTable>lambdaQuery()
                .eq(TblTable::getStoreId, storeId)
                .eq(TblTable::getTableNo, tableNo));
        if (exists != null && exists > 0) {
            return;
        }
        TblTable table = new TblTable();
        table.setId(id);
        table.setStoreId(storeId);
        table.setAreaId(areaId);
        table.setTableNo(tableNo);
        table.setTableName(tableName);
        table.setTableType(tableType);
        table.setSeatCount(seatCount);
        table.setMinConsumeAmount(BigDecimal.ZERO);
        table.setServiceFeeRate(BigDecimal.ZERO);
        table.setQrCode("");
        table.setCurrentSessionId(0L);
        table.setTableStatus(0);
        table.setIsTempTable(0);
        table.setSortNo(sortNo);
        table.setStatus(1);
        tableMapper.insert(table);
    }

    private void ensureCategory(Long id, String categoryNo, String categoryName, int sortNo) {
        Long exists = categoryMapper.selectCount(Wrappers.<DishCategory>lambdaQuery()
                .eq(DishCategory::getCategoryNo, categoryNo));
        if (exists != null && exists > 0) {
            return;
        }
        DishCategory category = new DishCategory();
        category.setId(id);
        category.setStoreId(0L);
        category.setCategoryNo(categoryNo);
        category.setCategoryName(categoryName);
        category.setParentId(0L);
        category.setLevel(1);
        category.setImageUrl("");
        category.setSortNo(sortNo);
        category.setIsShowApp(1);
        category.setStatus(1);
        categoryMapper.insert(category);
    }

    private void ensureDish(Long id, String dishNo, String dishName, Long categoryId,
                            BigDecimal salePrice, int sortNo) {
        Long exists = dishMapper.selectCount(Wrappers.<DishInfo>lambdaQuery()
                .eq(DishInfo::getDishNo, dishNo));
        if (exists != null && exists > 0) {
            return;
        }
        DishInfo dish = new DishInfo();
        dish.setId(id);
        dish.setStoreId(0L);
        dish.setDishNo(dishNo);
        dish.setDishName(dishName);
        dish.setCategoryId(categoryId);
        dish.setFinanceCategoryId(0L);
        dish.setUnitId(0L);
        dish.setOwnerType(1);
        dish.setSourceDishId(0L);
        dish.setDishType(1);
        dish.setPriceMode(1);
        dish.setSalePrice(salePrice);
        dish.setMemberPrice(BigDecimal.ZERO);
        dish.setCostPrice(BigDecimal.ZERO);
        dish.setPackageId(0L);
        dish.setImageUrl("");
        dish.setDescription("");
        dish.setIsWeigh(0);
        dish.setIsSellOut(0);
        dish.setIsAllowDiscount(1);
        dish.setSortNo(sortNo);
        dish.setStatus(1);
        dish.setAuditStatus(2);
        dishMapper.insert(dish);
    }
}
