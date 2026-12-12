package com.meizizi.saas.module.auth.service;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.meizizi.saas.common.error.BizException;
import com.meizizi.saas.common.error.ErrorCode;
import com.meizizi.saas.framework.security.JwtClaims;
import com.meizizi.saas.framework.security.JwtService;
import com.meizizi.saas.framework.tenant.TenantContext;
import com.meizizi.saas.module.auth.dto.CurrentUserResponse;
import com.meizizi.saas.module.auth.dto.LoginRequest;
import com.meizizi.saas.module.auth.dto.LoginResponse;
import com.meizizi.saas.module.auth.dto.MenuVO;
import com.meizizi.saas.module.auth.dto.UserInfo;
import com.meizizi.saas.module.auth.entity.SysLoginLog;
import com.meizizi.saas.module.auth.entity.SysRole;
import com.meizizi.saas.module.auth.entity.SysUser;
import com.meizizi.saas.module.auth.mapper.SysLoginLogMapper;
import com.meizizi.saas.module.auth.mapper.SysUserMapper;
import com.meizizi.saas.module.store.dto.StoreVO;
import com.meizizi.saas.module.tenant.entity.PlatTenant;
import com.meizizi.saas.module.tenant.service.TenantService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.util.List;

@Service
public class AuthService {

    private static final Logger log = LoggerFactory.getLogger(AuthService.class);

    private final TenantService tenantService;
    private final SysUserMapper userMapper;
    private final SysLoginLogMapper loginLogMapper;
    private final UserPermissionService permissionService;
    private final MenuService menuService;
    private final CaptchaService captchaService;
    private final LoginAttemptService loginAttemptService;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;
    private final AuthSessionService authSessionService;

    public AuthService(TenantService tenantService,
                       SysUserMapper userMapper,
                       SysLoginLogMapper loginLogMapper,
                       UserPermissionService permissionService,
                       MenuService menuService,
                       CaptchaService captchaService,
                       LoginAttemptService loginAttemptService,
                       PasswordEncoder passwordEncoder,
                       JwtService jwtService,
                       AuthSessionService authSessionService) {
        this.tenantService = tenantService;
        this.userMapper = userMapper;
        this.loginLogMapper = loginLogMapper;
        this.permissionService = permissionService;
        this.menuService = menuService;
        this.captchaService = captchaService;
        this.loginAttemptService = loginAttemptService;
        this.passwordEncoder = passwordEncoder;
        this.jwtService = jwtService;
        this.authSessionService = authSessionService;
    }

    public LoginResponse login(LoginRequest request, String clientIp) {
        captchaService.validate(request.captchaId(), request.captchaCode());

        PlatTenant tenant = tenantService.requireActive(request.tenantCode());
        Long tenantId = tenant.getId();
        loginAttemptService.assertNotLocked(tenantId, request.username());

        TenantContext.set(new TenantContext.Holder(
                tenantId, null, null, List.of(), List.of(), null, false, null));

        try {
            SysUser user = userMapper.selectOne(
                    Wrappers.<SysUser>lambdaQuery()
                            .eq(SysUser::getUsername, request.username())
                            .last("limit 1")
            );
            if (user == null || !passwordEncoder.matches(request.password(), user.getPassword())) {
                recordLoginLog(tenantId, user == null ? null : user.getId(),
                        request.username(), clientIp, 0, "账号或密码错误");
                loginAttemptService.recordFailure(tenantId, request.username());
                throw new BizException(ErrorCode.UNAUTHORIZED.getCode(), "账号或密码错误");
            }
            if (user.getStatus() == null || user.getStatus() != 1) {
                recordLoginLog(tenantId, user.getId(), request.username(), clientIp, 0, "账号已停用");
                throw new BizException(ErrorCode.UNAUTHORIZED.getCode(), "账号已停用");
            }

            loginAttemptService.clear(tenantId, request.username());

            boolean admin = Boolean.TRUE.equals(user.getIsAdmin());
            List<SysRole> roles = permissionService.loadRoles(user.getId());
            List<String> roleCodes = UserPermissionService.roleCodes(roles);
            List<StoreVO> stores = permissionService.loadStores(user.getId(), admin, roles);
            List<String> permissions = menuService.permissionsForRoles(admin, roles);
            List<MenuVO> menus = menuService.routableTree(admin, roles);

            String token = jwtService.createToken(tenant.getId(), user.getId(),
                    user.getUsername(), roleCodes, admin);
            JwtClaims claims = jwtService.parse(token);
            AccessSnapshot snapshot = new AccessSnapshot(roleCodes, permissions,
                    stores.stream().map(StoreVO::id).toList());
            authSessionService.register(claims, snapshot, jwtService.getExpiresInSeconds());

            recordLoginLog(tenantId, user.getId(), request.username(), clientIp, 1, "登录成功");

            UserInfo userInfo = new UserInfo(user.getId(), user.getUsername(), user.getDisplayName(),
                    tenant.getId(), tenant.getTenantName(), roleCodes, admin);
            return new LoginResponse(token, jwtService.getExpiresInSeconds(), userInfo,
                    stores, menus, permissions, null);
        } finally {
            TenantContext.clear();
        }
    }

    public CurrentUserResponse current() {
        Long tenantId = TenantContext.getTenantId();
        Long userId = TenantContext.getUserId();
        if (tenantId == null || userId == null) {
            throw new BizException(ErrorCode.UNAUTHORIZED);
        }

        SysUser user = userMapper.selectById(userId);
        if (user == null) {
            throw new BizException(ErrorCode.UNAUTHORIZED);
        }
        PlatTenant tenant = tenantService.requireActive(tenantId);

        boolean admin = Boolean.TRUE.equals(user.getIsAdmin());
        List<SysRole> roles = permissionService.loadRoles(userId);
        List<String> roleCodes = UserPermissionService.roleCodes(roles);
        List<StoreVO> stores = permissionService.loadStores(userId, admin, roles);
        List<String> permissions = menuService.permissionsForRoles(admin, roles);
        List<MenuVO> menus = menuService.routableTree(admin, roles);

        AccessSnapshot snapshot = new AccessSnapshot(roleCodes, permissions,
                stores.stream().map(StoreVO::id).toList());
        authSessionService.refresh(tenantId, userId, TenantContext.getJti(), snapshot,
                jwtService.getExpiresInSeconds());

        UserInfo userInfo = new UserInfo(user.getId(), user.getUsername(), user.getDisplayName(),
                tenantId, tenant.getTenantName(), roleCodes, admin);
        return new CurrentUserResponse(userInfo, stores, menus, permissions,
                TenantContext.getCurrentStoreId());
    }

    public void logout() {
        Long tenantId = TenantContext.getTenantId();
        Long userId = TenantContext.getUserId();
        String jti = TenantContext.getJti();
        if (tenantId != null && userId != null && jti != null) {
            authSessionService.revoke(tenantId, userId, jti);
        }
    }

    private void recordLoginLog(Long tenantId, Long userId, String username,
                                String clientIp, int status, String message) {
        try {
            SysLoginLog loginLog = new SysLoginLog();
            loginLog.setUserId(userId);
            loginLog.setUserName(username);
            loginLog.setModule("auth");
            loginLog.setOperType(7);
            loginLog.setRequestUrl("/api/v1/auth/login");
            loginLog.setRequestMethod("POST");
            loginLog.setRequestParam("");
            loginLog.setResponseCode(status == 1 ? 200 : 401);
            loginLog.setResponseMsg(message);
            loginLog.setIp(clientIp == null ? "" : clientIp);
            loginLog.setUserAgent("");
            loginLog.setCostMs(0);
            loginLog.setOperAt(LocalDateTime.now());
            loginLogMapper.insert(loginLog);
        } catch (Exception ex) {
            log.warn("记录登录日志失败: tenantId={}, username={}, reason={}",
                    tenantId, username, ex.getMessage());
        }
    }
}
