package com.meizizi.saas.security;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.meizizi.saas.common.api.ApiResponse;
import com.meizizi.saas.common.error.BizException;
import com.meizizi.saas.common.error.ErrorCode;
import com.meizizi.saas.framework.security.JwtClaims;
import com.meizizi.saas.framework.security.JwtService;
import com.meizizi.saas.framework.tenant.TenantContext;
import com.meizizi.saas.module.auth.service.AuthSessionService;
import com.meizizi.saas.module.tenant.service.TenantService;
import io.jsonwebtoken.JwtException;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.http.MediaType;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.web.authentication.WebAuthenticationDetailsSource;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.util.List;

/**
 * 解析 JWT → 校验 Redis 会话 → 校验租户状态 → 写入 TenantContext / SecurityContext。
 * 不注册为 Servlet Bean，避免与 Security FilterChain 重复执行。
 */
public class JwtAuthenticationFilter extends OncePerRequestFilter {

    private static final String BEARER_PREFIX = "Bearer ";

    private final JwtService jwtService;
    private final AuthSessionService authSessionService;
    private final TenantService tenantService;
    private final ObjectMapper objectMapper;

    public JwtAuthenticationFilter(JwtService jwtService,
                                   AuthSessionService authSessionService,
                                   TenantService tenantService,
                                   ObjectMapper objectMapper) {
        this.jwtService = jwtService;
        this.authSessionService = authSessionService;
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
            if (!authSessionService.isActive(claims)) {
                writeError(response, HttpServletResponse.SC_UNAUTHORIZED,
                        ErrorCode.UNAUTHORIZED.getCode(), "登录已失效，请重新登录");
                return;
            }
            tenantService.requireActive(claims.tenantId());
        } catch (BizException ex) {
            writeError(response, HttpServletResponse.SC_FORBIDDEN, ex.getCode(), ex.getMessage());
            return;
        }

        try {
            List<String> roles = claims.roles() == null ? List.of() : claims.roles();
            TenantContext.set(new TenantContext.Holder(
                    claims.tenantId(), claims.userId(), claims.username(), roles,
                    List.of(), null, claims.platformAdmin(), claims.jti()));

            List<SimpleGrantedAuthority> authorities = roles.stream()
                    .map(role -> new SimpleGrantedAuthority("ROLE_" + role))
                    .toList();
            UsernamePasswordAuthenticationToken authentication =
                    new UsernamePasswordAuthenticationToken(claims.username(), null, authorities);
            authentication.setDetails(new WebAuthenticationDetailsSource().buildDetails(request));
            SecurityContextHolder.getContext().setAuthentication(authentication);

            filterChain.doFilter(request, response);
        } finally {
            TenantContext.clear();
        }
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
