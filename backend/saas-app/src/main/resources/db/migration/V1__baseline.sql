-- V1 baseline: 平台租户、认证授权、门店基础表
-- 约定：平台表使用 plat_ 前缀且无 tenant_id；租户业务表必须包含 tenant_id

CREATE TABLE IF NOT EXISTS plat_tenant (
    id          BIGINT       NOT NULL COMMENT '主键',
    code        VARCHAR(64)  NOT NULL COMMENT '租户编码',
    name        VARCHAR(128) NOT NULL COMMENT '租户名称',
    status      TINYINT      NOT NULL DEFAULT 1 COMMENT '状态:1启用,0停用',
    expire_at   DATETIME     NULL COMMENT '到期时间',
    created_at  DATETIME     NOT NULL COMMENT '创建时间',
    updated_at  DATETIME     NOT NULL COMMENT '更新时间',
    created_by  BIGINT       NOT NULL DEFAULT 0 COMMENT '创建人',
    updated_by  BIGINT       NOT NULL DEFAULT 0 COMMENT '更新人',
    deleted     TINYINT      NOT NULL DEFAULT 0 COMMENT '逻辑删除:0否,1是',
    PRIMARY KEY (id),
    UNIQUE KEY uk_plat_tenant_code (code)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COMMENT = '租户';

CREATE TABLE IF NOT EXISTS sys_user (
    id           BIGINT       NOT NULL COMMENT '主键',
    tenant_id    BIGINT       NOT NULL COMMENT '租户ID',
    username     VARCHAR(64)  NOT NULL COMMENT '登录账号',
    password     VARCHAR(100) NOT NULL COMMENT 'BCrypt 密码',
    display_name VARCHAR(64)  NULL COMMENT '显示名称',
    phone        VARCHAR(32)  NULL COMMENT '手机号',
    status       TINYINT      NOT NULL DEFAULT 1 COMMENT '状态:1启用,0停用',
    is_admin     TINYINT      NOT NULL DEFAULT 0 COMMENT '是否超级管理员',
    created_at   DATETIME     NOT NULL,
    updated_at   DATETIME     NOT NULL,
    created_by   BIGINT       NOT NULL DEFAULT 0,
    updated_by   BIGINT       NOT NULL DEFAULT 0,
    deleted      TINYINT      NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_sys_user_tenant_username (tenant_id, username),
    KEY idx_sys_user_tenant (tenant_id)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COMMENT = '用户';

CREATE TABLE IF NOT EXISTS sys_role (
    id         BIGINT      NOT NULL,
    tenant_id  BIGINT      NOT NULL COMMENT '租户ID',
    code       VARCHAR(64) NOT NULL COMMENT '角色编码',
    name       VARCHAR(64) NOT NULL COMMENT '角色名称',
    data_scope VARCHAR(16) NOT NULL DEFAULT 'STORE' COMMENT '数据范围:ALL/STORE/SELF',
    built_in   TINYINT     NOT NULL DEFAULT 0 COMMENT '是否内置角色',
    status     TINYINT     NOT NULL DEFAULT 1 COMMENT '状态:1启用,0停用',
    created_at DATETIME    NOT NULL,
    updated_at DATETIME    NOT NULL,
    created_by BIGINT      NOT NULL DEFAULT 0,
    updated_by BIGINT      NOT NULL DEFAULT 0,
    deleted    TINYINT     NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_sys_role_tenant_code (tenant_id, code),
    KEY idx_sys_role_tenant (tenant_id)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COMMENT = '角色';

CREATE TABLE IF NOT EXISTS sys_user_role (
    id         BIGINT   NOT NULL,
    tenant_id  BIGINT   NOT NULL COMMENT '租户ID',
    user_id    BIGINT   NOT NULL,
    role_id    BIGINT   NOT NULL,
    created_at DATETIME NOT NULL,
    updated_at DATETIME NOT NULL,
    created_by BIGINT   NOT NULL DEFAULT 0,
    updated_by BIGINT   NOT NULL DEFAULT 0,
    deleted    TINYINT  NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_sys_user_role (tenant_id, user_id, role_id),
    KEY idx_sys_user_role_tenant (tenant_id)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COMMENT = '用户角色关系';

CREATE TABLE IF NOT EXISTS sys_user_store (
    id         BIGINT   NOT NULL,
    tenant_id  BIGINT   NOT NULL COMMENT '租户ID',
    user_id    BIGINT   NOT NULL,
    store_id   BIGINT   NOT NULL,
    created_at DATETIME NOT NULL,
    updated_at DATETIME NOT NULL,
    created_by BIGINT   NOT NULL DEFAULT 0,
    updated_by BIGINT   NOT NULL DEFAULT 0,
    deleted    TINYINT  NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_sys_user_store (tenant_id, user_id, store_id),
    KEY idx_sys_user_store_tenant (tenant_id)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COMMENT = '用户门店授权';

CREATE TABLE IF NOT EXISTS sys_login_log (
    id         BIGINT       NOT NULL,
    tenant_id  BIGINT       NOT NULL COMMENT '租户ID',
    user_id    BIGINT       NULL,
    username   VARCHAR(64)  NULL,
    ip         VARCHAR(64)  NULL,
    status     TINYINT      NOT NULL DEFAULT 0 COMMENT '结果:1成功,0失败',
    message    VARCHAR(255) NULL,
    created_at DATETIME     NOT NULL,
    updated_at DATETIME     NOT NULL,
    created_by BIGINT       NOT NULL DEFAULT 0,
    updated_by BIGINT       NOT NULL DEFAULT 0,
    deleted    TINYINT      NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    KEY idx_sys_login_log_tenant_time (tenant_id, created_at)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COMMENT = '登录日志';

CREATE TABLE IF NOT EXISTS biz_store (
    id         BIGINT       NOT NULL,
    tenant_id  BIGINT       NOT NULL COMMENT '租户ID',
    store_code VARCHAR(64)  NOT NULL COMMENT '门店编码',
    name       VARCHAR(128) NOT NULL COMMENT '门店名称',
    address    VARCHAR(255) NULL,
    phone      VARCHAR(32)  NULL,
    status     TINYINT      NOT NULL DEFAULT 1 COMMENT '状态:1营业,0停用',
    created_at DATETIME     NOT NULL,
    updated_at DATETIME     NOT NULL,
    created_by BIGINT       NOT NULL DEFAULT 0,
    updated_by BIGINT       NOT NULL DEFAULT 0,
    deleted    TINYINT      NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_biz_store_tenant_code (tenant_id, store_code),
    KEY idx_biz_store_tenant (tenant_id)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COMMENT = '门店';
