package com.meizizi.saas.security;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.meizizi.saas.common.api.ApiResponse;
import com.meizizi.saas.common.error.BizException;
import com.meizizi.saas.common.error.ErrorCode;
import com.meizizi.saas.framework.security.JwtClaims;
import com.meizizi.saas.framework.security.JwtService;
import com.meizizi.saas.framework.tenant.TenantContext;
import com.meizizi.saas.module.auth.service.AccessSnapshot;
import com.meizizi.saas.module.auth.service.AuthSessionService;
import com.meizizi.saas.module.auth.service.UserAccessService;
import com.meizizi.saas.module.tenant.service.TenantService;
import io.jsonwebtoken.JwtException;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.http.MediaType;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.web.authentication.WebAuthenticationDetailsSource;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;

/**
 * 解析 JWT → 校验 Redis 会话/回源 → 校验租户状态 → 校验 X-Store-Id →
 * 写入 TenantContext / SecurityContext。
 * 不注册为 Servlet Bean，避免与 Security FilterChain 重复执行。
 */
public class JwtAuthenticationFilter extends OncePerRequestFilter {

    private static final String BEARER_PREFIX = "Bearer ";
    private static final String STORE_HEADER = "X-Store-Id";

    private final JwtService jwtService;
    private final AuthSessionService authSessionService;
    private final UserAccessService userAccessService;
    private final TenantService tenantService;
    private final ObjectMapper objectMapper;

    public JwtAuthenticationFilter(JwtService jwtService,
                                   AuthSessionService authSessionService,
                                   UserAccessService userAccessService,
                                   TenantService tenantService,
                                   ObjectMapper objectMapper) {
        this.jwtService = jwtService;
        this.authSessionService = authSessionService;
        this.userAccessService = userAccessService;
        this.tenantService = tenantService;
        this.objectMapper = objectMapper;
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response,
                                    FilterChain filterChain) throws ServletException, IOException {
        String token = resolveToken(request);
        if (token == null) {
            filterChain.doFilter(request, response);
            return;
        }

        JwtClaims claims;
        try {
            claims = jwtService.parse(token);
        } catch (JwtException | IllegalArgumentException ex) {
            writeError(response, HttpServletResponse.SC_UNAUTHORIZED,
                    ErrorCode.UNAUTHORIZED.getCode(), "登录状态无效，请重新登录");
            return;
        }

        if (claims.tenantId() == null || claims.userId() == null || claims.jti() == null) {
            writeError(response, HttpServletResponse.SC_UNAUTHORIZED,
                    ErrorCode.UNAUTHORIZED.getCode(), "登录状态无效，请重新登录");
            return;
        }

        try {
            tenantService.requireActive(claims.tenantId());
        } catch (BizException ex) {
            writeError(response, HttpServletResponse.SC_FORBIDDEN, ex.getCode(), ex.getMessage());
            return;
        }

        // 预置租户上下文，供回源查询（角色/门店/菜单）时租户拦截器使用
        TenantContext.set(new TenantContext.Holder(
                claims.tenantId(), claims.userId(), claims.username(),
                claims.roles() == null ? List.of() : claims.roles(),
                List.of(), null, claims.platformAdmin(), claims.jti()));

        try {
            AccessSnapshot snapshot;
            if (authSessionService.isSessionStoreEnabled()) {
                snapshot = authSessionService.load(claims);
                if (snapshot == null) {
                    writeError(response, HttpServletResponse.SC_UNAUTHORIZED,
                            ErrorCode.UNAUTHORIZED.getCode(), "登录已失效，请重新登录");
                    return;
                }
            } else {
                try {
                    snapshot = userAccessService.resolve(claims.userId());
                } catch (BizException ex) {
                    writeError(response, HttpServletResponse.SC_UNAUTHORIZED,
                            ErrorCode.UNAUTHORIZED.getCode(), ex.getMessage());
                    return;
                }
            }

            Long currentStoreId;
            try {
                currentStoreId = resolveCurrentStore(request, snapshot.storeIds());
            } catch (BizException ex) {
                writeError(response, HttpServletResponse.SC_FORBIDDEN, ex.getCode(), ex.getMessage());
                return;
            }

            TenantContext.set(new TenantContext.Holder(
                    claims.tenantId(), claims.userId(), claims.username(),
                    snapshot.roles(), snapshot.storeIds(), currentStoreId,
                    claims.platformAdmin(), claims.jti()));

            UsernamePasswordAuthenticationToken authentication =
                    new UsernamePasswordAuthenticationToken(claims.username(), null,
                            authorities(snapshot));
            authentication.setDetails(new WebAuthenticationDetailsSource().buildDetails(request));
            SecurityContextHolder.getContext().setAuthentication(authentication);

            filterChain.doFilter(request, response);
        } finally {
            TenantContext.clear();
        }
    }

    private List<GrantedAuthority> authorities(AccessSnapshot snapshot) {
        List<GrantedAuthority> authorities = new ArrayList<>();
        if (snapshot.roles() != null) {
            snapshot.roles().forEach(role ->
                    authorities.add(new SimpleGrantedAuthority("ROLE_" + role)));
        }
        if (snapshot.permissions() != null) {
            snapshot.permissions().forEach(permission ->
                    authorities.add(new SimpleGrantedAuthority(permission)));
        }
        return authorities;
    }

    private Long resolveCurrentStore(HttpServletRequest request, List<Long> storeIds) {
        String header = request.getHeader(STORE_HEADER);
        if (header == null || header.isBlank()) {
            return null;
        }
        long storeId;
        try {
            storeId = Long.parseLong(header.trim());
        } catch (NumberFormatException ex) {
            throw new BizException(ErrorCode.FORBIDDEN.getCode(), "门店参数无效");
        }
        if (storeIds == null || !storeIds.contains(storeId)) {
            throw new BizException(ErrorCode.FORBIDDEN.getCode(), "无权访问该门店");
        }
        return storeId;
    }

    private String resolveToken(HttpServletRequest request) {
        String header = request.getHeader("Authorization");
        if (header == null || !header.startsWith(BEARER_PREFIX)) {
            return null;
        }
        String token = header.substring(BEARER_PREFIX.length()).trim();
        return token.isEmpty() ? null : token;
    }

    private void writeError(HttpServletResponse response, int httpStatus,
                            String code, String message) throws IOException {
        response.setStatus(httpStatus);
        response.setCharacterEncoding(StandardCharsets.UTF_8.name());
        response.setContentType(MediaType.APPLICATION_JSON_VALUE);
        objectMapper.writeValue(response.getWriter(), ApiResponse.fail(code, message));
    }
}
