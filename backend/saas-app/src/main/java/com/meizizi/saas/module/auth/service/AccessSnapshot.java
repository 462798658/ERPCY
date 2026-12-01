package com.meizizi.saas.module.auth.service;

import java.util.List;

/**
 * 登录会话快照：写入 Redis 后供过滤器快速构建权限，无需每次回源数据库。
 */
public record AccessSnapshot(
        List<String> roles,
        List<String> permissions,
        List<Long> storeIds
) {
}
