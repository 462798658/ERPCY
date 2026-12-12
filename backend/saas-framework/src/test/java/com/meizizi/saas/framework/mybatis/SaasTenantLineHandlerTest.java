package com.meizizi.saas.framework.mybatis;

import com.meizizi.saas.framework.tenant.TenantContext;
import com.meizizi.saas.framework.tenant.TenantContextMissingException;
import net.sf.jsqlparser.expression.LongValue;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

class SaasTenantLineHandlerTest {

    private final SaasTenantLineHandler handler = new SaasTenantLineHandler();

    @AfterEach
    void tearDown() {
        TenantContext.clear();
    }

    @Test
    void ignoresPlatformAndGlobalTables() {
        assertTrue(handler.ignoreTable("sys_tenant"));
        assertTrue(handler.ignoreTable("sys_platform_user"));
        assertTrue(handler.ignoreTable("sys_dict_item"));
        assertTrue(handler.ignoreTable("flyway_schema_history"));
    }

    @Test
    void appliesToTenantBusinessTables() {
        assertFalse(handler.ignoreTable("org_store"));
        assertFalse(handler.ignoreTable("emp_user"));
        assertFalse(handler.ignoreTable("dish_info"));
    }

    @Test
    void rejectsMissingTenantContext() {
        TenantContext.clear();
        assertThrows(TenantContextMissingException.class, handler::getTenantId);
    }

    @Test
    void returnsCurrentTenantId() {
        TenantContext.set(new TenantContext.Holder(
                1001L, 1L, "admin", List.of("HQ_ADMIN"), List.of(), null, false, "jti-1"));

        LongValue value = (LongValue) handler.getTenantId();
        assertEquals(1001L, value.getValue());
    }
}
