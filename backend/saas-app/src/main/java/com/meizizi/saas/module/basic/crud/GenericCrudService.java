package com.meizizi.saas.module.basic.crud;

import com.baomidou.mybatisplus.core.toolkit.IdWorker;
import com.meizizi.saas.common.error.BizException;
import com.meizizi.saas.common.error.ErrorCode;
import com.meizizi.saas.framework.tenant.TenantContext;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.sql.Date;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * 配置类基础资料的通用读写：表名、字段名全部来自 {@link BasicResourceRegistry} 白名单，
 * 租户与门店范围由登录上下文强制注入，避免各页面重复实现。
 */
@Service
public class GenericCrudService {

    private final JdbcTemplate jdbcTemplate;
    private final BasicResourceRegistry registry;

    public GenericCrudService(JdbcTemplate jdbcTemplate, BasicResourceRegistry registry) {
        this.jdbcTemplate = jdbcTemplate;
        this.registry = registry;
    }

    public List<Map<String, Object>> list(String key, String keyword, Integer status) {
        BasicResourceRegistry.Resource resource = registry.require(key);
        Scope scope = scope(resource);
        StringBuilder sql = new StringBuilder("SELECT * FROM ").append(resource.table())
                .append(" WHERE tenant_id = ? AND store_id = ? AND is_deleted = 0");
        List<Object> args = new ArrayList<>();
        args.add(scope.tenantId());
        args.add(scope.storeId());
        if (keyword != null && !keyword.isBlank() && !resource.keywordColumns().isEmpty()) {
            sql.append(" AND (");
            for (int i = 0; i < resource.keywordColumns().size(); i++) {
                if (i > 0) {
                    sql.append(" OR ");
                }
                sql.append(resource.keywordColumns().get(i)).append(" LIKE ?");
                args.add("%" + keyword.trim() + "%");
            }
            sql.append(")");
        }
        if (status != null && resource.hasField("status")) {
            sql.append(" AND status = ?");
            args.add(status);
        }
        sql.append(" ORDER BY ").append(resource.orderBy());
        return jdbcTemplate.queryForList(sql.toString(), args.toArray()).stream()
                .map(this::camelize)
                .toList();
    }

    @Transactional(rollbackFor = Exception.class)
    public Map<String, Object> create(String key, Map<String, Object> body) {
        BasicResourceRegistry.Resource resource = registry.require(key);
        Scope scope = scope(resource);
        Map<String, Object> values = normalize(resource, body, true);
        if (resource.uniqueColumn() != null) {
            assertUnique(resource, scope, values.get(resource.uniqueColumn()), null);
        }
        long id = IdWorker.getId();
        List<String> columns = new ArrayList<>(values.keySet());
        List<Object> args = new ArrayList<>(values.values());
        StringBuilder sql = new StringBuilder("INSERT INTO ").append(resource.table()).append(" (")
                .append(String.join(", ", columns))
                .append(", id, tenant_id, store_id, created_at, updated_at, created_by, updated_by, is_deleted, version")
                .append(") VALUES (")
                .append(String.join(", ", Collections.nCopies(columns.size(), "?")))
                .append(", ?, ?, ?, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, 0, 0, 0, 0)");
        args.add(id);
        args.add(scope.tenantId());
        args.add(scope.storeId());
        jdbcTemplate.update(sql.toString(), args.toArray());
        return find(resource, scope, id);
    }

    @Transactional(rollbackFor = Exception.class)
    public Map<String, Object> update(String key, Long id, Map<String, Object> body) {
        BasicResourceRegistry.Resource resource = registry.require(key);
        Scope scope = scope(resource);
        requireRow(resource, scope, id);
        Map<String, Object> values = normalize(resource, body, false);
        if (values.isEmpty()) {
            throw new BizException(ErrorCode.PARAM_INVALID.getCode(), "没有可更新的字段");
        }
        if (resource.uniqueColumn() != null && values.containsKey(resource.uniqueColumn())) {
            assertUnique(resource, scope, values.get(resource.uniqueColumn()), id);
        }
        StringBuilder sql = new StringBuilder("UPDATE ").append(resource.table()).append(" SET ");
        List<Object> args = new ArrayList<>();
        values.forEach((column, value) -> {
            sql.append(column).append(" = ?, ");
            args.add(value);
        });
        sql.append("updated_at = CURRENT_TIMESTAMP WHERE id = ? AND tenant_id = ? AND store_id = ? AND is_deleted = 0");
        args.add(id);
        args.add(scope.tenantId());
        args.add(scope.storeId());
        jdbcTemplate.update(sql.toString(), args.toArray());
        return find(resource, scope, id);
    }

    @Transactional(rollbackFor = Exception.class)
    public void delete(String key, Long id) {
        BasicResourceRegistry.Resource resource = registry.require(key);
        Scope scope = scope(resource);
        requireRow(resource, scope, id);
        jdbcTemplate.update("UPDATE " + resource.table()
                        + " SET is_deleted = 1, updated_at = CURRENT_TIMESTAMP"
                        + " WHERE id = ? AND tenant_id = ? AND store_id = ? AND is_deleted = 0",
                id, scope.tenantId(), scope.storeId());
    }

    public Map<String, Object> getForm(String key) {
        BasicResourceRegistry.Resource resource = registry.require(key);
        Scope scope = scope(resource);
        List<Map<String, Object>> rows = jdbcTemplate.queryForList(
                "SELECT * FROM " + resource.table()
                        + " WHERE tenant_id = ? AND store_id = ? AND is_deleted = 0 ORDER BY id LIMIT 1",
                scope.tenantId(), scope.storeId());
        return rows.isEmpty() ? new LinkedHashMap<>() : camelize(rows.get(0));
    }

    @Transactional(rollbackFor = Exception.class)
    public Map<String, Object> saveForm(String key, Map<String, Object> body) {
        BasicResourceRegistry.Resource resource = registry.require(key);
        Scope scope = scope(resource);
        List<Map<String, Object>> rows = jdbcTemplate.queryForList(
                "SELECT id FROM " + resource.table()
                        + " WHERE tenant_id = ? AND store_id = ? AND is_deleted = 0 ORDER BY id LIMIT 1",
                scope.tenantId(), scope.storeId());
        Map<String, Object> values = normalize(resource, body, false);
        if (rows.isEmpty()) {
            long id = IdWorker.getId();
            List<String> columns = new ArrayList<>(values.keySet());
            List<Object> args = new ArrayList<>(values.values());
            StringBuilder sql = new StringBuilder("INSERT INTO ").append(resource.table()).append(" (")
                    .append(String.join(", ", columns))
                    .append(", id, tenant_id, store_id, created_at, updated_at, created_by, updated_by, is_deleted, version")
                    .append(") VALUES (")
                    .append(String.join(", ", Collections.nCopies(columns.size(), "?")))
                    .append(", ?, ?, ?, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, 0, 0, 0, 0)");
            args.add(id);
            args.add(scope.tenantId());
            args.add(scope.storeId());
            jdbcTemplate.update(sql.toString(), args.toArray());
        } else if (!values.isEmpty()) {
            Object id = rows.get(0).get("id");
            StringBuilder sql = new StringBuilder("UPDATE ").append(resource.table()).append(" SET ");
            List<Object> args = new ArrayList<>();
            values.forEach((column, value) -> {
                sql.append(column).append(" = ?, ");
                args.add(value);
            });
            sql.append("updated_at = CURRENT_TIMESTAMP WHERE id = ?");
            args.add(id);
            jdbcTemplate.update(sql.toString(), args.toArray());
        }
        return getForm(key);
    }

    private Map<String, Object> normalize(BasicResourceRegistry.Resource resource,
                                          Map<String, Object> body, boolean requireAll) {
        Map<String, Object> values = new LinkedHashMap<>();
        for (BasicResourceRegistry.Field field : resource.fields()) {
            Object raw = body.get(field.name());
            if (raw == null) {
                raw = body.get(toCamel(field.name()));
            }
            boolean present = body.containsKey(field.name()) || body.containsKey(toCamel(field.name()));
            if (!present) {
                if (requireAll && field.required()) {
                    throw new BizException(ErrorCode.PARAM_INVALID.getCode(), "缺少必填字段：" + field.name());
                }
                continue;
            }
            Object value = convert(field, raw);
            if (value == null || (value instanceof String text && text.isBlank())) {
                if (field.required()) {
                    throw new BizException(ErrorCode.PARAM_INVALID.getCode(), "缺少必填字段：" + field.name());
                }
                continue;
            }
            values.put(field.name(), value);
        }
        return values;
    }

    private Object convert(BasicResourceRegistry.Field field, Object raw) {
        if (raw == null) {
            return null;
        }
        return switch (field.type()) {
            case STRING -> String.valueOf(raw).trim();
            case INT -> raw instanceof Number number ? number.longValue() : Long.valueOf(String.valueOf(raw).trim());
            case DECIMAL -> raw instanceof BigDecimal decimal ? decimal : new BigDecimal(String.valueOf(raw).trim());
            case DATE -> {
                String text = String.valueOf(raw).trim();
                if (text.length() < 10) {
                    throw new BizException(ErrorCode.PARAM_INVALID.getCode(), "日期格式应为 yyyy-MM-dd：" + field.name());
                }
                yield Date.valueOf(LocalDate.parse(text.substring(0, 10)));
            }
        };
    }

    private void assertUnique(BasicResourceRegistry.Resource resource, Scope scope,
                              Object value, Long excludeId) {
        if (value == null) {
            return;
        }
        StringBuilder sql = new StringBuilder("SELECT COUNT(*) FROM ").append(resource.table())
                .append(" WHERE tenant_id = ? AND store_id = ? AND is_deleted = 0 AND ")
                .append(resource.uniqueColumn()).append(" = ?");
        List<Object> args = new ArrayList<>(List.of(scope.tenantId(), scope.storeId(), value));
        if (excludeId != null) {
            sql.append(" AND id <> ?");
            args.add(excludeId);
        }
        Long count = jdbcTemplate.queryForObject(sql.toString(), Long.class, args.toArray());
        if (count != null && count > 0) {
            throw new BizException(ErrorCode.CONFLICT.getCode(), "编码或名称已存在");
        }
    }

    private void requireRow(BasicResourceRegistry.Resource resource, Scope scope, Long id) {
        Long count = jdbcTemplate.queryForObject("SELECT COUNT(*) FROM " + resource.table()
                        + " WHERE id = ? AND tenant_id = ? AND store_id = ? AND is_deleted = 0",
                Long.class, id, scope.tenantId(), scope.storeId());
        if (count == null || count == 0) {
            throw new BizException(ErrorCode.NOT_FOUND.getCode(), "记录不存在或不属于当前门店");
        }
    }

    private Map<String, Object> find(BasicResourceRegistry.Resource resource, Scope scope, Long id) {
        List<Map<String, Object>> rows = jdbcTemplate.queryForList(
                "SELECT * FROM " + resource.table()
                        + " WHERE id = ? AND tenant_id = ? AND store_id = ? AND is_deleted = 0",
                id, scope.tenantId(), scope.storeId());
        if (rows.isEmpty()) {
            throw new BizException(ErrorCode.NOT_FOUND.getCode(), "记录不存在");
        }
        return camelize(rows.get(0));
    }

    private Map<String, Object> camelize(Map<String, Object> row) {
        Map<String, Object> result = new LinkedHashMap<>();
        row.forEach((column, value) -> result.put(toCamel(column), value));
        return result;
    }

    private String toCamel(String column) {
        StringBuilder builder = new StringBuilder(column.length());
        boolean upper = false;
        for (char ch : column.toCharArray()) {
            if (ch == '_') {
                upper = true;
                continue;
            }
            builder.append(upper ? Character.toUpperCase(ch) : ch);
            upper = false;
        }
        return builder.toString();
    }

    private Scope scope(BasicResourceRegistry.Resource resource) {
        Long tenantId = TenantContext.getTenantId();
        if (tenantId == null) {
            throw new BizException(ErrorCode.UNAUTHORIZED.getCode(), "登录已失效，请重新登录");
        }
        if (!resource.storeScoped()) {
            return new Scope(tenantId, 0L);
        }
        Long storeId = TenantContext.getCurrentStoreId();
        if (storeId == null) {
            throw new BizException(ErrorCode.PARAM_INVALID.getCode(), "请先在顶部选择门店");
        }
        return new Scope(tenantId, storeId);
    }

    private record Scope(Long tenantId, Long storeId) {
    }
}
