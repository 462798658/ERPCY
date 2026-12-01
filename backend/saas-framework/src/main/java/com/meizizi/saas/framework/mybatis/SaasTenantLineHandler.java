package com.meizizi.saas.framework.mybatis;

import com.baomidou.mybatisplus.extension.plugins.handler.TenantLineHandler;
import com.meizizi.saas.framework.tenant.TenantContext;
import com.meizizi.saas.framework.tenant.TenantContextMissingException;
import net.sf.jsqlparser.expression.Expression;
import net.sf.jsqlparser.expression.LongValue;

import java.util.Set;

/**
 * 共享库共享表租户隔离：所有业务表自动追加 tenant_id。
 */
public class SaasTenantLineHandler implements TenantLineHandler {

    private static final Set<String> IGNORE_TABLES = Set.of(
            "plat_tenant",
            "plat_tenant_package",
            "plat_tenant_subscription",
            "plat_user",
            "plat_operation_log",
            "sys_menu",
            "sys_dict_type",
            "sys_dict_item",
            "flyway_schema_history"
    );

    @Override
    public Expression getTenantId() {
        Long tenantId = TenantContext.getTenantId();
        if (tenantId == null) {
            throw new TenantContextMissingException();
        }
        return new LongValue(tenantId);
    }

    @Override
    public String getTenantIdColumn() {
        return "tenant_id";
    }

    @Override
    public boolean ignoreTable(String tableName) {
        if (tableName == null || tableName.isBlank()) {
            return true;
        }
        String name = tableName.toLowerCase();
        return IGNORE_TABLES.contains(name)
                || name.startsWith("qrtz_")
                || name.startsWith("xxl_job_");
    }
}
