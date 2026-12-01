-- H2 测试库结构（MODE=MySQL），不包含 COMMENT / ENGINE，供隔离测试使用
CREATE TABLE IF NOT EXISTS plat_tenant (
    id         BIGINT      NOT NULL,
    code       VARCHAR(64) NOT NULL,
    name       VARCHAR(128) NOT NULL,
    status     TINYINT     NOT NULL DEFAULT 1,
    expire_at  DATETIME    NULL,
    created_at DATETIME    NOT NULL,
    updated_at DATETIME    NOT NULL,
    created_by BIGINT      NOT NULL DEFAULT 0,
    updated_by BIGINT      NOT NULL DEFAULT 0,
    deleted    TINYINT     NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_plat_tenant_code (code)
);

CREATE TABLE IF NOT EXISTS sys_user (
    id           BIGINT       NOT NULL,
    tenant_id    BIGINT       NOT NULL,
    username     VARCHAR(64)  NOT NULL,
    password     VARCHAR(100) NOT NULL,
    display_name VARCHAR(64)  NULL,
    phone        VARCHAR(32)  NULL,
    status       TINYINT      NOT NULL DEFAULT 1,
    is_admin     TINYINT      NOT NULL DEFAULT 0,
    created_at   DATETIME     NOT NULL,
    updated_at   DATETIME     NOT NULL,
    created_by   BIGINT       NOT NULL DEFAULT 0,
    updated_by   BIGINT       NOT NULL DEFAULT 0,
    deleted      TINYINT      NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_sys_user_tenant_username (tenant_id, username)
);

CREATE TABLE IF NOT EXISTS sys_role (
    id         BIGINT      NOT NULL,
    tenant_id  BIGINT      NOT NULL,
    code       VARCHAR(64) NOT NULL,
    name       VARCHAR(64) NOT NULL,
    data_scope VARCHAR(16) NOT NULL DEFAULT 'STORE',
    built_in   TINYINT     NOT NULL DEFAULT 0,
    status     TINYINT     NOT NULL DEFAULT 1,
    created_at DATETIME    NOT NULL,
    updated_at DATETIME    NOT NULL,
    created_by BIGINT      NOT NULL DEFAULT 0,
    updated_by BIGINT      NOT NULL DEFAULT 0,
    deleted    TINYINT     NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_sys_role_tenant_code (tenant_id, code)
);

CREATE TABLE IF NOT EXISTS sys_user_role (
    id         BIGINT   NOT NULL,
    tenant_id  BIGINT   NOT NULL,
    user_id    BIGINT   NOT NULL,
    role_id    BIGINT   NOT NULL,
    created_at DATETIME NOT NULL,
    updated_at DATETIME NOT NULL,
    created_by BIGINT   NOT NULL DEFAULT 0,
    updated_by BIGINT   NOT NULL DEFAULT 0,
    deleted    TINYINT  NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_sys_user_role (tenant_id, user_id, role_id)
);

CREATE TABLE IF NOT EXISTS sys_user_store (
    id         BIGINT   NOT NULL,
    tenant_id  BIGINT   NOT NULL,
    user_id    BIGINT   NOT NULL,
    store_id   BIGINT   NOT NULL,
    created_at DATETIME NOT NULL,
    updated_at DATETIME NOT NULL,
    created_by BIGINT   NOT NULL DEFAULT 0,
    updated_by BIGINT   NOT NULL DEFAULT 0,
    deleted    TINYINT  NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_sys_user_store (tenant_id, user_id, store_id)
);

CREATE TABLE IF NOT EXISTS sys_login_log (
    id         BIGINT       NOT NULL,
    tenant_id  BIGINT       NOT NULL,
    user_id    BIGINT       NULL,
    username   VARCHAR(64)  NULL,
    ip         VARCHAR(64)  NULL,
    status     TINYINT      NOT NULL DEFAULT 0,
    message    VARCHAR(255) NULL,
    created_at DATETIME     NOT NULL,
    updated_at DATETIME     NOT NULL,
    created_by BIGINT       NOT NULL DEFAULT 0,
    updated_by BIGINT       NOT NULL DEFAULT 0,
    deleted    TINYINT      NOT NULL DEFAULT 0,
    PRIMARY KEY (id)
);

CREATE TABLE IF NOT EXISTS biz_store (
    id         BIGINT       NOT NULL,
    tenant_id  BIGINT       NOT NULL,
    store_code VARCHAR(64)  NOT NULL,
    name       VARCHAR(128) NOT NULL,
    address    VARCHAR(255) NULL,
    phone      VARCHAR(32)  NULL,
    status     TINYINT      NOT NULL DEFAULT 1,
    created_at DATETIME     NOT NULL,
    updated_at DATETIME     NOT NULL,
    created_by BIGINT       NOT NULL DEFAULT 0,
    updated_by BIGINT       NOT NULL DEFAULT 0,
    deleted    TINYINT      NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_biz_store_tenant_code (tenant_id, store_code)
);

CREATE TABLE IF NOT EXISTS sys_menu (
    id         BIGINT       NOT NULL,
    parent_id  BIGINT       NOT NULL DEFAULT 0,
    name       VARCHAR(64)  NOT NULL,
    menu_type  VARCHAR(16)  NOT NULL,
    path       VARCHAR(128) NULL,
    permission VARCHAR(128) NULL,
    icon       VARCHAR(64)  NULL,
    sort_no    INT          NOT NULL DEFAULT 0,
    status     TINYINT      NOT NULL DEFAULT 1,
    created_at DATETIME     NOT NULL,
    updated_at DATETIME     NOT NULL,
    created_by BIGINT       NOT NULL DEFAULT 0,
    updated_by BIGINT       NOT NULL DEFAULT 0,
    deleted    TINYINT      NOT NULL DEFAULT 0,
    PRIMARY KEY (id)
);

CREATE TABLE IF NOT EXISTS sys_role_menu (
    id         BIGINT   NOT NULL,
    tenant_id  BIGINT   NOT NULL,
    role_id    BIGINT   NOT NULL,
    menu_id    BIGINT   NOT NULL,
    created_at DATETIME NOT NULL,
    updated_at DATETIME NOT NULL,
    created_by BIGINT   NOT NULL DEFAULT 0,
    updated_by BIGINT   NOT NULL DEFAULT 0,
    deleted    TINYINT  NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_sys_role_menu (tenant_id, role_id, menu_id)
);
