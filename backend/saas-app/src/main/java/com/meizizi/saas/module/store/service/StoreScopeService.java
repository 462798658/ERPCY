package com.meizizi.saas.module.store.service;

import com.meizizi.saas.common.error.BizException;
import com.meizizi.saas.common.error.ErrorCode;
import com.meizizi.saas.framework.tenant.TenantContext;
import org.springframework.stereotype.Service;

import java.util.List;

/**
 * 门店数据范围校验：总部管理员可访问全部门店，其余用户仅能访问已授权门店。
 */
@Service
public class StoreScopeService {

    private static final String ROLE_HQ_ADMIN = "HQ_ADMIN";

    public boolean hasAllScope() {
        TenantContext.Holder holder = TenantContext.get();
        if (holder == null) {
            return false;
        }
        return holder.platformAdmin()
                || (holder.roles() != null && holder.roles().contains(ROLE_HQ_ADMIN));
    }

    public List<Long> visibleStoreIds() {
        return TenantContext.getStoreIds();
    }

    public void assertAccess(Long storeId) {
        if (storeId == null) {
            throw new BizException(ErrorCode.PARAM_INVALID.getCode(), "门店不能为空");
        }
        if (hasAllScope()) {
            return;
        }
        if (!TenantContext.getStoreIds().contains(storeId)) {
            throw new BizException(ErrorCode.FORBIDDEN.getCode(), "无权访问该门店");
        }
    }
}
