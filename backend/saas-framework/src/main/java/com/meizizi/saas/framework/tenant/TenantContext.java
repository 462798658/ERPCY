package com.meizizi.saas.framework.tenant;

import java.util.List;

/**
 * 租户上下文。只允许从 JWT/登录态写入，业务代码禁止从请求参数读取 tenantId。
 */
public final class TenantContext {

    private static final ThreadLocal<Holder> HOLDER = new ThreadLocal<>();

    private TenantContext() {
    }

    public static void set(Holder holder) {
        HOLDER.set(holder);
    }

    public static Holder get() {
        return HOLDER.get();
    }

    public static Long getTenantId() {
        Holder holder = HOLDER.get();
        return holder == null ? null : holder.tenantId();
    }

    public static Long getUserId() {
        Holder holder = HOLDER.get();
        return holder == null ? null : holder.userId();
    }

    public static String getJti() {
        Holder holder = HOLDER.get();
        return holder == null ? null : holder.jti();
    }

    public static List<Long> getStoreIds() {
        Holder holder = HOLDER.get();
        return holder == null || holder.storeIds() == null ? List.of() : holder.storeIds();
    }

    public static Long getCurrentStoreId() {
        Holder holder = HOLDER.get();
        return holder == null ? null : holder.currentStoreId();
    }

    public static void clear() {
        HOLDER.remove();
    }

    public record Holder(
            Long tenantId,
            Long userId,
            String username,
            List<String> roles,
            List<Long> storeIds,
            Long currentStoreId,
            boolean platformAdmin,
            String jti
    ) {
    }
}
