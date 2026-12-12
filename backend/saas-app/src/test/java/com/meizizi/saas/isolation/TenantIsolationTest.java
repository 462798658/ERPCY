package com.meizizi.saas.isolation;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import java.sql.Timestamp;
import java.time.LocalDateTime;
import java.util.List;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * 双租户隔离测试：登录、门店可见性、X-Store-Id 越权与员工列表隔离。
 * 关闭 Redis 会话与验证码，过滤器走数据库回源路径。
 */
@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class TenantIsolationTest {

    private static final String TENANT_A = "tenant-a";
    private static final String TENANT_B = "tenant-b";

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @Autowired
    private PasswordEncoder passwordEncoder;

    @Autowired
    private org.springframework.jdbc.core.JdbcTemplate jdbcTemplate;

    private long relationId = 9000L;

    @BeforeEach
    void setUp() {
        for (String table : List.of("emp_role_permission", "emp_user_store", "emp_user_role",
                "emp_oper_log", "emp_user", "emp_role", "emp_permission", "org_store",
                "sys_tenant")) {
            jdbcTemplate.update("DELETE FROM " + table);
        }

        Timestamp now = Timestamp.valueOf(LocalDateTime.now());
        Timestamp expire = Timestamp.valueOf(LocalDateTime.now().plusYears(1));

        insertTenant(1L, TENANT_A, "租户A", expire, now);
        insertTenant(2L, TENANT_B, "租户B", expire, now);

        insertMenu(1001L, 1L, 0L, "工作台", 2, "/dashboard", "dashboard:view", 10);
        insertMenu(2001L, 1L, 2000L, "员工管理", 2, "/system/users", "system:user:list", 91);
        insertMenu(2004L, 1L, 0L, "门店管理", 2, "/stores", "store:list", 20);
        insertMenu(1101L, 2L, 0L, "工作台", 2, "/dashboard", "dashboard:view", 10);
        insertMenu(2101L, 2L, 2100L, "员工管理", 2, "/system/users", "system:user:list", 91);
        insertMenu(2104L, 2L, 0L, "门店管理", 2, "/stores", "store:list", 20);

        insertRole(11L, 1L, "HQ_ADMIN", "总部管理员", 1);
        insertRole(21L, 2L, "HQ_ADMIN", "总部管理员", 1);

        insertStore(101L, 1L, "A001", "A 一店", now);
        insertStore(102L, 1L, "A002", "A 二店", now);
        insertStore(201L, 2L, "B001", "B 一店", now);

        String password = passwordEncoder.encode("pass123");
        insertUser(1L, 1L, "aadmin", "A 管理员", password, now);
        insertUser(2L, 2L, "badmin", "B 管理员", password, now);

        insertUserRole(1L, 11L, now);
        insertUserRole(2L, 21L, now);
        insertUserStore(1L, 101L, now);
        insertUserStore(1L, 102L, now);
        insertUserStore(2L, 201L, now);

        for (Long menuId : List.of(1001L, 2001L, 2004L)) {
            insertRoleMenu(11L, 1L, menuId, now);
        }
        for (Long menuId : List.of(1101L, 2101L, 2104L)) {
            insertRoleMenu(21L, 2L, menuId, now);
        }
    }

    @Test
    void loginReturnsOnlyOwnStores() throws Exception {
        String token = login(TENANT_A, "aadmin");
        mockMvc.perform(get("/api/v1/stores").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.length()").value(2))
                .andExpect(jsonPath("$.data[0].id").value(101))
                .andExpect(jsonPath("$.data[1].id").value(102));
    }

    @Test
    void crossTenantStoreHeaderIsForbidden() throws Exception {
        String token = login(TENANT_A, "aadmin");
        mockMvc.perform(get("/api/v1/stores")
                        .header("Authorization", "Bearer " + token)
                        .header("X-Store-Id", "201"))
                .andExpect(status().isForbidden());
    }

    @Test
    void storeHeaderWithinScopeIsAllowed() throws Exception {
        String token = login(TENANT_A, "aadmin");
        mockMvc.perform(get("/api/v1/stores")
                        .header("Authorization", "Bearer " + token)
                        .header("X-Store-Id", "101"))
                .andExpect(status().isOk());
    }

    @Test
    void userListIsIsolatedBetweenTenants() throws Exception {
        String tokenA = login(TENANT_A, "aadmin");
        mockMvc.perform(get("/api/v1/users")
                        .header("Authorization", "Bearer " + tokenA)
                        .param("pageNum", "1")
                        .param("pageSize", "10"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(1))
                .andExpect(jsonPath("$.data.records[0].username").value("aadmin"));

        String tokenB = login(TENANT_B, "badmin");
        mockMvc.perform(get("/api/v1/users")
                        .header("Authorization", "Bearer " + tokenB)
                        .param("pageNum", "1")
                        .param("pageSize", "10"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.total").value(1))
                .andExpect(jsonPath("$.data.records[0].username").value("badmin"));
    }

    @Test
    void loginResponseContainsMenusAndPermissions() throws Exception {
        String token = login(TENANT_A, "aadmin");
        mockMvc.perform(get("/api/v1/auth/me").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.permissions").isArray())
                .andExpect(jsonPath("$.data.menus").isArray());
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

    private void insertTenant(Long id, String tenantNo, String tenantName,
                              Timestamp expire, Timestamp now) {
        jdbcTemplate.update("INSERT INTO sys_tenant(id, tenant_no, tenant_name, status, expire_at, created_at, updated_at, created_by, updated_by, is_deleted, version) VALUES (?,?,?,?,?,?,?,0,0,0,0)",
                id, tenantNo, tenantName, 1, expire, now, now);
    }

    private void insertMenu(Long id, Long tenantId, Long parentId, String name, int type,
                            String path, String permission, int sort) {
        Timestamp now = Timestamp.valueOf(LocalDateTime.now());
        jdbcTemplate.update("INSERT INTO emp_permission(id, tenant_id, store_id, parent_id, perm_code, perm_name, perm_type, path, sort_no, status, created_at, updated_at, created_by, updated_by, is_deleted, version) VALUES (?,?,0,?,?,?,?,?,?,1,?,?,0,0,0,0)",
                id, tenantId, parentId, permission, name, type, path, sort, now, now);
    }

    private void insertRole(Long id, Long tenantId, String code, String name, int dataScope) {
        Timestamp now = Timestamp.valueOf(LocalDateTime.now());
        jdbcTemplate.update("INSERT INTO emp_role(id, tenant_id, store_id, role_code, role_name, data_scope, is_system, status, created_at, updated_at, created_by, updated_by, is_deleted, version) VALUES (?,?,0,?,?,?,1,1,?,?,0,0,0,0)",
                id, tenantId, code, name, dataScope, now, now);
    }

    private void insertStore(Long id, Long tenantId, String code, String name, Timestamp now) {
        jdbcTemplate.update("INSERT INTO org_store(id, tenant_id, store_id, store_no, store_name, store_type, business_status, status, created_at, updated_at, created_by, updated_by, is_deleted, version) VALUES (?,?,0,?,?,2,1,1,?,?,0,0,0,0)",
                id, tenantId, code, name, now, now);
    }

    private void insertUser(Long id, Long tenantId, String username, String displayName,
                            String password, Timestamp now) {
        jdbcTemplate.update("INSERT INTO emp_user(id, tenant_id, store_id, username, password_hash, real_name, phone, is_super, status, created_at, updated_at, created_by, updated_by, is_deleted, version) VALUES (?,?,0,?,?,?,'',1,1,?,?,0,0,0,0)",
                id, tenantId, username, password, displayName, now, now);
    }

    private void insertUserRole(Long userId, Long roleId, Timestamp now) {
        long tenantId = userId == 1L ? 1L : 2L;
        jdbcTemplate.update("INSERT INTO emp_user_role(id, tenant_id, store_id, user_id, role_id, created_at, updated_at, created_by, updated_by, is_deleted, version) VALUES (?,?,0,?,?,?,?,0,0,0,0)",
                relationId++, tenantId, userId, roleId, now, now);
    }

    private void insertUserStore(Long userId, Long storeId, Timestamp now) {
        long tenantId = userId == 1L ? 1L : 2L;
        jdbcTemplate.update("INSERT INTO emp_user_store(id, tenant_id, store_id, user_id, is_default, created_at, updated_at, created_by, updated_by, is_deleted, version) VALUES (?,?,?,?,0,?,?,0,0,0,0)",
                relationId++, tenantId, storeId, userId, now, now);
    }

    private void insertRoleMenu(Long roleId, Long tenantId, Long menuId, Timestamp now) {
        jdbcTemplate.update("INSERT INTO emp_role_permission(id, tenant_id, store_id, role_id, permission_id, created_at, updated_at, created_by, updated_by, is_deleted, version) VALUES (?,?,0,?,?,?,?,0,0,0,0)",
                relationId++, tenantId, roleId, menuId, now, now);
    }

    private record LoginBody(String tenantCode, String username, String password) {
    }
}
