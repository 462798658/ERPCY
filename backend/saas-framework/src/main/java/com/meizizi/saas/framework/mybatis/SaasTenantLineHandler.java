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

    /** 平台级表（无 tenant_id），由运营平台统一维护 */
    private static final Set<String> IGNORE_TABLES = Set.of(
            "sys_tenant",
            "sys_tenant_package",
            "sys_tenant_subscription",
            "sys_tenant_module",
            "sys_tenant_quota",
            "sys_tenant_datasource",
            "sys_tenant_provision_log",
            "sys_platform_user",
            "sys_platform_role",
            "sys_platform_permission",
            "sys_platform_role_permission",
            "sys_platform_user_role",
            "sys_dict_type",
            "sys_dict_item",
            "sys_region",
            "sys_notice",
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
