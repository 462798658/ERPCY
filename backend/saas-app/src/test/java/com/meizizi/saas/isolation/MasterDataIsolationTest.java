package com.meizizi.saas.isolation;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.http.MediaType;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import java.sql.Timestamp;
import java.time.LocalDateTime;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * 基础资料隔离测试：门店分页、门店编码唯一、桌台批量生成、门店范围越权、菜品跨租户隔离。
 */
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class MasterDataIsolationTest {

    private static final String TENANT_A = "tenant-a";
    private static final String TENANT_B = "tenant-b";

    private static final List<Long> MENU_IDS = List.of(
            1001L, 2004L, 2005L, 3000L, 3001L, 3002L, 3003L,
            2301L, 2302L, 2303L, 2304L,
            2401L, 2402L, 2403L, 2404L,
            3101L, 3102L, 3103L, 3201L, 3202L, 3203L, 3204L, 3301L, 3302L);

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private PasswordEncoder passwordEncoder;

    @Autowired
    private org.springframework.jdbc.core.JdbcTemplate jdbcTemplate;

    @MockBean
    private StringRedisTemplate stringRedisTemplate;

    private long relationId = 9000L;

    @BeforeEach
    void setUp() {
        for (String table : List.of("biz_dish_attr", "biz_dish", "biz_attr_item", "biz_attr_group",
                "biz_unit", "biz_dish_category", "biz_table", "biz_table_area",
                "sys_role_menu", "sys_user_store", "sys_user_role",
                "sys_login_log", "sys_user", "sys_role", "biz_store", "sys_menu", "plat_tenant")) {
            jdbcTemplate.update("DELETE FROM " + table);
        }

        Timestamp now = Timestamp.valueOf(LocalDateTime.now());
        Timestamp expire = Timestamp.valueOf(LocalDateTime.now().plusYears(1));

        jdbcTemplate.update("INSERT INTO plat_tenant(id, code, name, status, expire_at, created_at, updated_at, created_by, updated_by, deleted) VALUES (?,?,?,?,?,?,?,0,0,0)",
                1L, TENANT_A, "租户A", 1, expire, now, now);
        jdbcTemplate.update("INSERT INTO plat_tenant(id, code, name, status, expire_at, created_at, updated_at, created_by, updated_by, deleted) VALUES (?,?,?,?,?,?,?,0,0,0)",
                2L, TENANT_B, "租户B", 1, expire, now, now);

        insertMenu(1001L, "工作台", "MENU", "/dashboard", "dashboard:view", 10, 0L);
        insertMenu(2004L, "门店管理", "MENU", "/stores", "store:list", 20, 0L);
        insertMenu(2005L, "桌台管理", "MENU", "/stores/tables", "table:list", 21, 0L);
        insertMenu(3000L, "菜品管理", "DIR", "/menu", null, 30, 0L);
        insertMenu(3001L, "菜品分类", "MENU", "/menu/categories", "dish:category:list", 1, 3000L);
        insertMenu(3002L, "菜品列表", "MENU", "/menu/dishes", "dish:list", 2, 3000L);
        insertMenu(3003L, "规格与做法", "MENU", "/menu/attributes", "dish:attr:list", 3, 3000L);
        insertMenu(2301L, "新增门店", "BUTTON", null, "store:create", 1, 2004L);
        insertMenu(2302L, "编辑门店", "BUTTON", null, "store:update", 2, 2004L);
        insertMenu(2303L, "删除门店", "BUTTON", null, "store:delete", 3, 2004L);
        insertMenu(2304L, "查看门店", "BUTTON", null, "store:view", 4, 2004L);
        insertMenu(2401L, "新增桌台", "BUTTON", null, "table:create", 1, 2005L);
        insertMenu(2402L, "编辑桌台", "BUTTON", null, "table:update", 2, 2005L);
        insertMenu(2403L, "删除桌台", "BUTTON", null, "table:delete", 3, 2005L);
        insertMenu(2404L, "批量生成桌台", "BUTTON", null, "table:batch", 4, 2005L);
        insertMenu(3101L, "新增分类", "BUTTON", null, "dish:category:create", 1, 3001L);
        insertMenu(3102L, "编辑分类", "BUTTON", null, "dish:category:update", 2, 3001L);
        insertMenu(3103L, "删除分类", "BUTTON", null, "dish:category:delete", 3, 3001L);
        insertMenu(3201L, "新增菜品", "BUTTON", null, "dish:create", 1, 3002L);
        insertMenu(3202L, "编辑菜品", "BUTTON", null, "dish:update", 2, 3002L);
        insertMenu(3203L, "删除菜品", "BUTTON", null, "dish:delete", 3, 3002L);
        insertMenu(3204L, "上下架", "BUTTON", null, "dish:status", 4, 3002L);
        insertMenu(3301L, "维护规格做法", "BUTTON", null, "dish:attr:manage", 1, 3003L);
        insertMenu(3302L, "维护单位", "BUTTON", null, "dish:unit:manage", 2, 3003L);

        insertRole(11L, 1L, "HQ_ADMIN", "总部管理员", "ALL", 1);
        insertRole(12L, 1L, "STORE_MANAGER", "门店店长", "STORE", 0);
        insertRole(21L, 2L, "HQ_ADMIN", "总部管理员", "ALL", 1);

        insertStore(101L, 1L, "A001", "A 一店", now);
        insertStore(102L, 1L, "A002", "A 二店", now);
        insertStore(201L, 2L, "B001", "B 一店", now);

        String password = passwordEncoder.encode("pass123");
        insertUser(1L, 1L, "aadmin", "A 管理员", password, 1, now);
        insertUser(2L, 2L, "badmin", "B 管理员", password, 1, now);
        insertUser(3L, 1L, "amanager", "A 店长", password, 0, now);

        insertUserRole(1L, 1L, 11L, now);
        insertUserRole(2L, 2L, 21L, now);
        insertUserRole(1L, 3L, 12L, now);
        insertUserStore(1L, 101L, now);
        insertUserStore(1L, 102L, now);
        insertUserStore(2L, 201L, now);
        insertUserStore(3L, 101L, now);

        for (Long menuId : MENU_IDS) {
            insertRoleMenu(11L, 1L, menuId, now);
            insertRoleMenu(21L, 2L, menuId, now);
            insertRoleMenu(12L, 1L, menuId, now);
        }
    }

    @Test
    void storePageOnlyReturnsOwnTenant() throws Exception {
        String tokenA = login(TENANT_A, "aadmin");
        mockMvc.perform(get("/api/v1/stores/page")
                        .header("Authorization", "Bearer " + tokenA)
                        .param("pageNum", "1")
                        .param("pageSize", "10"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(2));

        String tokenB = login(TENANT_B, "badmin");
        mockMvc.perform(get("/api/v1/stores/page")
                        .header("Authorization", "Bearer " + tokenB)
                        .param("pageNum", "1")
                        .param("pageSize", "10"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(1))
                .andExpect(jsonPath("$.data.records[0].code").value("B001"));
    }

    @Test
    void createStoreEnforcesUniqueCode() throws Exception {
        String token = login(TENANT_A, "aadmin");
        Map<String, Object> payload = new LinkedHashMap<>();
        payload.put("code", "A003");
        payload.put("name", "A 三店");
        payload.put("status", 1);

        mockMvc.perform(post("/api/v1/stores")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(payload)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.code").value("A003"));

        mockMvc.perform(post("/api/v1/stores")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(payload)))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value("40901"));

        String tokenB = login(TENANT_B, "badmin");
        mockMvc.perform(get("/api/v1/stores/page")
                        .header("Authorization", "Bearer " + tokenB))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(1));
    }

    @Test
    void batchCreateTablesIsTenantIsolated() throws Exception {
        String tokenA = login(TENANT_A, "aadmin");
        Map<String, Object> payload = new LinkedHashMap<>();
        payload.put("storeId", 101);
        payload.put("prefix", "T");
        payload.put("startNo", 1);
        payload.put("count", 3);
        payload.put("seats", 4);

        mockMvc.perform(post("/api/v1/tables/batch")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(payload)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data").value(3));

        mockMvc.perform(get("/api/v1/tables")
                        .header("Authorization", "Bearer " + tokenA)
                        .param("storeId", "101")
                        .param("pageSize", "20"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(3));

        String tokenB = login(TENANT_B, "badmin");
        mockMvc.perform(get("/api/v1/tables")
                        .header("Authorization", "Bearer " + tokenB)
                        .param("storeId", "201")
                        .param("pageSize", "20"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(0));

        mockMvc.perform(get("/api/v1/tables")
                        .header("Authorization", "Bearer " + tokenB)
                        .param("storeId", "101")
                        .param("pageSize", "20"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(0));
    }

    @Test
    void storeScopeBlocksUnassignedStore() throws Exception {
        String token = login(TENANT_A, "amanager");
        Map<String, Object> denied = new LinkedHashMap<>();
        denied.put("storeId", 102);
        denied.put("tableNo", "M1");
        denied.put("seats", 2);
        denied.put("status", 1);

        mockMvc.perform(post("/api/v1/tables")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(denied)))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value("40301"));

        Map<String, Object> allowed = new LinkedHashMap<>(denied);
        allowed.put("storeId", 101);
        mockMvc.perform(post("/api/v1/tables")
                        .header("Authorization", "Bearer " + token)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(allowed)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.tableNo").value("M1"));

        mockMvc.perform(get("/api/v1/tables")
                        .header("Authorization", "Bearer " + token)
                        .param("storeId", "102"))
                .andExpect(status().isForbidden());
    }

    @Test
    void dishCrudAndTenantIsolation() throws Exception {
        String tokenA = login(TENANT_A, "aadmin");
        Map<String, Object> category = new LinkedHashMap<>();
        category.put("parentId", 0);
        category.put("name", "热菜");
        category.put("sortNo", 1);
        category.put("status", 1);

        MvcResult categoryResult = mockMvc.perform(post("/api/v1/dish/categories")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(category)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.name").value("热菜"))
                .andReturn();
        long categoryId = objectMapper.readTree(categoryResult.getResponse().getContentAsString())
                .path("data").path("id").asLong();

        mockMvc.perform(post("/api/v1/dish/categories")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(category)))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value("40901"));

        Map<String, Object> dish = new LinkedHashMap<>();
        dish.put("categoryId", categoryId);
        dish.put("name", "宫保鸡丁");
        dish.put("dishCode", "D001");
        dish.put("price", 38);
        dish.put("cost", 12);
        dish.put("status", 1);
        dish.put("soldOut", 0);
        dish.put("sortNo", 0);
        dish.put("specGroupIds", List.of());
        dish.put("methodGroupIds", List.of());

        mockMvc.perform(post("/api/v1/dishes")
                        .header("Authorization", "Bearer " + tokenA)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(dish)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.name").value("宫保鸡丁"))
                .andExpect(jsonPath("$.data.categoryName").value("热菜"));

        mockMvc.perform(get("/api/v1/dishes")
                        .header("Authorization", "Bearer " + tokenA))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(1));

        String tokenB = login(TENANT_B, "badmin");
        mockMvc.perform(get("/api/v1/dishes")
                        .header("Authorization", "Bearer " + tokenB))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(0));
    }

    private String login(String tenantCode, String username) throws Exception {
        String body = objectMapper.writeValueAsString(new LoginBody(tenantCode, username, "pass123"));
        MvcResult result = mockMvc.perform(post("/api/v1/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body))
                .andExpect(status().isOk())
                .andReturn();
        JsonNode node = objectMapper.readTree(result.getResponse().getContentAsString());
        return node.path("data").path("token").asText();
    }

    private void insertMenu(Long id, String name, String type, String path,
                            String permission, int sort, Long parentId) {
        Timestamp now = Timestamp.valueOf(LocalDateTime.now());
        jdbcTemplate.update("INSERT INTO sys_menu(id, parent_id, name, menu_type, path, permission, icon, sort_no, status, created_at, updated_at, created_by, updated_by, deleted) VALUES (?,?,?,?,?,?,NULL,?,1,?,?,0,0,0)",
                id, parentId, name, type, path, permission, sort, now, now);
    }

    private void insertRole(Long id, Long tenantId, String code, String name,
                            String dataScope, int builtIn) {
        Timestamp now = Timestamp.valueOf(LocalDateTime.now());
        jdbcTemplate.update("INSERT INTO sys_role(id, tenant_id, code, name, data_scope, built_in, status, created_at, updated_at, created_by, updated_by, deleted) VALUES (?,?,?,?,?,?,1,?,?,0,0,0)",
                id, tenantId, code, name, dataScope, builtIn, now, now);
    }

    private void insertStore(Long id, Long tenantId, String code, String name, Timestamp now) {
        jdbcTemplate.update("INSERT INTO biz_store(id, tenant_id, store_code, name, address, phone, status, created_at, updated_at, created_by, updated_by, deleted) VALUES (?,?,?,?,NULL,NULL,1,?,?,0,0,0)",
                id, tenantId, code, name, now, now);
    }

    private void insertUser(Long id, Long tenantId, String username, String displayName,
                            String password, int admin, Timestamp now) {
        jdbcTemplate.update("INSERT INTO sys_user(id, tenant_id, username, password, display_name, phone, status, is_admin, created_at, updated_at, created_by, updated_by, deleted) VALUES (?,?,?,?,?,NULL,1,?,?,?,0,0,0)",
                id, tenantId, username, password, displayName, admin, now, now);
    }

    private void insertUserRole(Long tenantId, Long userId, Long roleId, Timestamp now) {
        jdbcTemplate.update("INSERT INTO sys_user_role(id, tenant_id, user_id, role_id, created_at, updated_at, created_by, updated_by, deleted) VALUES (?,?,?,?,?,?,0,0,0)",
                relationId++, tenantId, userId, roleId, now, now);
    }

    private void insertUserStore(Long userId, Long storeId, Timestamp now) {
        jdbcTemplate.update("INSERT INTO sys_user_store(id, tenant_id, user_id, store_id, created_at, updated_at, created_by, updated_by, deleted) VALUES (?,?,?,?,?,?,0,0,0)",
                relationId++, userId == 3L ? 1L : (userId == 2L ? 2L : 1L), userId, storeId, now, now);
    }

    private void insertRoleMenu(Long roleId, Long tenantId, Long menuId, Timestamp now) {
        jdbcTemplate.update("INSERT INTO sys_role_menu(id, tenant_id, role_id, menu_id, created_at, updated_at, created_by, updated_by, deleted) VALUES (?,?,?,?,?,?,0,0,0)",
                relationId++, tenantId, roleId, menuId, now, now);
    }

    private record LoginBody(String tenantCode, String username, String password) {
    }
}
