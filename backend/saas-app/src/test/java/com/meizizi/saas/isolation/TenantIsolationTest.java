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

    @MockBean
    private StringRedisTemplate stringRedisTemplate;

    private long relationId = 9000L;

    @BeforeEach
    void setUp() {
        for (String table : List.of("sys_role_menu", "sys_user_store", "sys_user_role",
                "sys_login_log", "sys_user", "sys_role", "biz_store", "sys_menu", "plat_tenant")) {
            jdbcTemplate.update("DELETE FROM " + table);
        }

        Timestamp now = Timestamp.valueOf(LocalDateTime.now());
        Timestamp expire = Timestamp.valueOf(LocalDateTime.now().plusYears(1));

        jdbcTemplate.update("INSERT INTO plat_tenant(id, code, name, status, expire_at, created_at, updated_at, created_by, updated_by, deleted) VALUES (?,?,?,?,?,?,?,0,0,0)",
                1L, TENANT_A, "租户A", 1, expire, now, now);
        jdbcTemplate.update("INSERT INTO plat_tenant(id, code, name, status, expire_at, created_at, updated_at, created_by, updated_by, deleted) VALUES (?,?,?,?,?,?,?,0,0,0)",
                2L, TENANT_B, "租户B", 1, expire, now, now);

        insertMenu(1001L, 0L, "工作台", "MENU", "/dashboard", "dashboard:view", 10);
        insertMenu(2001L, 2000L, "员工管理", "MENU", "/system/users", "system:user:list", 91);
        insertMenu(2004L, 0L, "门店管理", "MENU", "/stores", "store:list", 20);

        insertRole(11L, 1L, "总部管理员", "ALL");
        insertRole(21L, 2L, "总部管理员", "ALL");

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
            insertRoleMenu(11L, menuId, now);
            insertRoleMenu(21L, menuId, now);
        }
    }

    @Test
    void loginReturnsOnlyOwnStores() throws Exception {
        String token = login(TENANT_A, "aadmin");
        mockMvc.perform(get("/api/v1/stores").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.length()").value(2))
                .andExpect(jsonPath("$.data[0].id").value("101"))
                .andExpect(jsonPath("$.data[1].id").value("102"));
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

    private void insertMenu(Long id, Long parentId, String name, String type,
                            String path, String permission, int sort) {
        Timestamp now = Timestamp.valueOf(LocalDateTime.now());
        jdbcTemplate.update("INSERT INTO sys_menu(id, parent_id, name, menu_type, path, permission, icon, sort_no, status, created_at, updated_at, created_by, updated_by, deleted) VALUES (?,?,?,?,?,?,NULL,?,1,?,?,0,0,0)",
                id, parentId, name, type, path, permission, sort, now, now);
    }

    private void insertRole(Long id, Long tenantId, String name, String dataScope) {
        Timestamp now = Timestamp.valueOf(LocalDateTime.now());
        jdbcTemplate.update("INSERT INTO sys_role(id, tenant_id, code, name, data_scope, built_in, status, created_at, updated_at, created_by, updated_by, deleted) VALUES (?,?,?,?,?,1,1,?,?,0,0,0)",
                id, tenantId, "HQ_ADMIN", name, dataScope, now, now);
    }

    private void insertStore(Long id, Long tenantId, String code, String name, Timestamp now) {
        jdbcTemplate.update("INSERT INTO biz_store(id, tenant_id, store_code, name, address, phone, status, created_at, updated_at, created_by, updated_by, deleted) VALUES (?,?,?,?,NULL,NULL,1,?,?,0,0,0)",
                id, tenantId, code, name, now, now);
    }

    private void insertUser(Long id, Long tenantId, String username, String displayName,
                            String password, Timestamp now) {
        jdbcTemplate.update("INSERT INTO sys_user(id, tenant_id, username, password, display_name, phone, status, is_admin, created_at, updated_at, created_by, updated_by, deleted) VALUES (?,?,?,?,?,NULL,1,1,?,?,0,0,0)",
                id, tenantId, username, password, displayName, now, now);
    }

    private void insertUserRole(Long userId, Long roleId, Timestamp now) {
        jdbcTemplate.update("INSERT INTO sys_user_role(id, tenant_id, user_id, role_id, created_at, updated_at, created_by, updated_by, deleted) VALUES (?,?,?,?,?,?,0,0,0)",
                relationId++, userId == 1L ? 1L : 2L, userId, roleId, now, now);
    }

    private void insertUserStore(Long userId, Long storeId, Timestamp now) {
        jdbcTemplate.update("INSERT INTO sys_user_store(id, tenant_id, user_id, store_id, created_at, updated_at, created_by, updated_by, deleted) VALUES (?,?,?,?,?,?,0,0,0)",
                relationId++, userId == 1L ? 1L : 2L, userId, storeId, now, now);
    }

    private void insertRoleMenu(Long roleId, Long menuId, Timestamp now) {
        jdbcTemplate.update("INSERT INTO sys_role_menu(id, tenant_id, role_id, menu_id, created_at, updated_at, created_by, updated_by, deleted) VALUES (?,?,?,?,?,?,0,0,0)",
                relationId++, roleId == 11L ? 1L : 2L, roleId, menuId, now, now);
    }

    private record LoginBody(String tenantCode, String username, String password) {
    }
}
