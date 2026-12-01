package com.meizizi.saas.framework.tenant;

public class TenantContextMissingException extends RuntimeException {

    public TenantContextMissingException() {
        super("租户上下文缺失");
    }
}
