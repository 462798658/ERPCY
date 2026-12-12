package com.meizizi.saas.basic;

import com.meizizi.saas.common.error.BizException;
import com.meizizi.saas.framework.tenant.TenantContext;
import com.meizizi.saas.module.basic.crud.GenericCrudService;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.ActiveProfiles;

import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * 通用配置资料服务测试：总部级资源、门店级资源、唯一校验与软删除。
 */
@SpringBootTest
@ActiveProfiles("test")
class GenericCrudServiceTest {

    private static final Long TENANT_ID = 2L;
    private static final Long STORE_ID = 201L;

    @Autowired
    private GenericCrudService crudService;

    @Autowired
    private JdbcTemplate jdbcTemplate;

    @BeforeEach
    void setUp() {
        jdbcTemplate.update("DELETE FROM dish_unit");
        jdbcTemplate.update("DELETE FROM tbl_surcharge");
        login(STORE_ID);
    }

    @AfterEach
    void tearDown() {
        TenantContext.clear();
    }

    @Test
    void unitCrudKeepsHeadquarterScope() {
        Map<String, Object> created = crudService.create("unit", Map.of(
                "unitCode", "TEST_FEN", "unitName", "测试份", "unitType", 1,
                "isDecimal", 0, "sortNo", 1, "status", 1));
        Number id = (Number) created.get("id");
        assertEquals(0, ((Number) created.get("storeId")).intValue());

        List<Map<String, Object>> rows = crudService.list("unit", "测试份", 1);
        assertEquals(1, rows.size());

        assertThrows(BizException.class, () -> crudService.create("unit", Map.of(
                "unitCode", "TEST_FEN", "unitName", "重复编码")));

        crudService.update("unit", id.longValue(), Map.of("unitName", "测试份改"));
        assertEquals("测试份改", crudService.list("unit", null, null).get(0).get("unitName"));

        crudService.delete("unit", id.longValue());
        assertTrue(crudService.list("unit", null, null).isEmpty());
        Integer deleted = jdbcTemplate.queryForObject(
                "SELECT is_deleted FROM dish_unit WHERE id = ?", Integer.class, id.longValue());
        assertEquals(1, deleted);
    }

    @Test
    void surchargeIsIsolatedByStore() {
        crudService.create("surcharge", Map.of(
                "surchargeCode", "TEST_TEA", "surchargeName", "测试茶位费",
                "surchargeType", 1, "calcType", 1, "amount", 2, "status", 1));
        assertEquals(1, crudService.list("surcharge", null, null).size());

        login(202L);
        assertTrue(crudService.list("surcharge", null, null).isEmpty());
        assertFalse(crudService.list("surcharge", null, null).stream()
                .anyMatch(row -> "TEST_TEA".equals(row.get("surchargeCode"))));
    }

    private void login(Long storeId) {
        TenantContext.set(new TenantContext.Holder(
                TENANT_ID, 1L, "tester", List.of("HQ_ADMIN"), List.of(storeId),
                storeId, false, "jti-crud"));
    }
}
