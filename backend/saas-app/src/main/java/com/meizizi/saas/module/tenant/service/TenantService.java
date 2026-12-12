package com.meizizi.saas.module.tenant.service;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.meizizi.saas.common.error.BizException;
import com.meizizi.saas.common.error.ErrorCode;
import com.meizizi.saas.module.tenant.entity.PlatTenant;
import com.meizizi.saas.module.tenant.mapper.PlatTenantMapper;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;

@Service
public class TenantService {

    private final PlatTenantMapper tenantMapper;

    public TenantService(PlatTenantMapper tenantMapper) {
        this.tenantMapper = tenantMapper;
    }

    public PlatTenant requireActive(String code) {
        PlatTenant tenant = tenantMapper.selectOne(
                Wrappers.<PlatTenant>lambdaQuery().eq(PlatTenant::getTenantNo, code).last("limit 1")
        );
        if (tenant == null) {
            throw new BizException(ErrorCode.TENANT_DISABLED.getCode(), "租户不存在或已停用");
        }
        assertActive(tenant);
        return tenant;
    }

    public PlatTenant requireActive(Long tenantId) {
        PlatTenant tenant = tenantMapper.selectById(tenantId);
        if (tenant == null) {
            throw new BizException(ErrorCode.TENANT_DISABLED.getCode(), "租户不存在或已停用");
        }
        assertActive(tenant);
        return tenant;
    }

    private void assertActive(PlatTenant tenant) {
        boolean expired = tenant.getExpireAt() != null && tenant.getExpireAt().isBefore(LocalDateTime.now());
        if (tenant.getStatus() == null || tenant.getStatus() != 1 || expired) {
            throw new BizException(ErrorCode.TENANT_DISABLED);
        }
    }
}
