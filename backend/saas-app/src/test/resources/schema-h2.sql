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
    id            BIGINT       NOT NULL,
    tenant_id     BIGINT       NOT NULL,
    store_code    VARCHAR(64)  NOT NULL,
    name          VARCHAR(128) NOT NULL,
    address       VARCHAR(255) NULL,
    phone         VARCHAR(32)  NULL,
    open_time     TIME         NULL,
    close_time    TIME         NULL,
    business_days VARCHAR(32)  NULL,
    status        TINYINT      NOT NULL DEFAULT 1,
    created_at    DATETIME     NOT NULL,
    updated_at    DATETIME     NOT NULL,
    created_by    BIGINT       NOT NULL DEFAULT 0,
    updated_by    BIGINT       NOT NULL DEFAULT 0,
    deleted       TINYINT      NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_biz_store_tenant_code (tenant_id, store_code)
);

CREATE TABLE IF NOT EXISTS biz_table_area (
    id         BIGINT      NOT NULL,
    tenant_id  BIGINT      NOT NULL,
    store_id   BIGINT      NOT NULL,
    name       VARCHAR(64) NOT NULL,
    sort_no    INT         NOT NULL DEFAULT 0,
    status     TINYINT     NOT NULL DEFAULT 1,
    created_at DATETIME    NOT NULL,
    updated_at DATETIME    NOT NULL,
    created_by BIGINT      NOT NULL DEFAULT 0,
    updated_by BIGINT      NOT NULL DEFAULT 0,
    deleted    TINYINT     NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_table_area_store_name (tenant_id, store_id, name)
);

CREATE TABLE IF NOT EXISTS biz_table (
    id         BIGINT       NOT NULL,
    tenant_id  BIGINT       NOT NULL,
    store_id   BIGINT       NOT NULL,
    area_id    BIGINT       NULL,
    table_no   VARCHAR(32)  NOT NULL,
    name       VARCHAR(64)  NULL,
    seats      INT          NOT NULL DEFAULT 4,
    qr_code    VARCHAR(128) NULL,
    status     TINYINT      NOT NULL DEFAULT 1,
    created_at DATETIME     NOT NULL,
    updated_at DATETIME     NOT NULL,
    created_by BIGINT       NOT NULL DEFAULT 0,
    updated_by BIGINT       NOT NULL DEFAULT 0,
    deleted    TINYINT      NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_table_store_no (tenant_id, store_id, table_no)
);

CREATE TABLE IF NOT EXISTS biz_dish_category (
    id         BIGINT      NOT NULL,
    tenant_id  BIGINT      NOT NULL,
    parent_id  BIGINT      NOT NULL DEFAULT 0,
    name       VARCHAR(64) NOT NULL,
    sort_no    INT         NOT NULL DEFAULT 0,
    status     TINYINT     NOT NULL DEFAULT 1,
    created_at DATETIME    NOT NULL,
    updated_at DATETIME    NOT NULL,
    created_by BIGINT      NOT NULL DEFAULT 0,
    updated_by BIGINT      NOT NULL DEFAULT 0,
    deleted    TINYINT     NOT NULL DEFAULT 0,
    PRIMARY KEY (id)
);

CREATE TABLE IF NOT EXISTS biz_unit (
    id           BIGINT         NOT NULL,
    tenant_id    BIGINT         NOT NULL,
    name         VARCHAR(32)    NOT NULL,
    symbol       VARCHAR(16)    NULL,
    ratio        DECIMAL(12, 3) NOT NULL DEFAULT 1.000,
    base_unit_id BIGINT         NULL,
    status       TINYINT        NOT NULL DEFAULT 1,
    created_at   DATETIME       NOT NULL,
    updated_at   DATETIME       NOT NULL,
    created_by   BIGINT         NOT NULL DEFAULT 0,
    updated_by   BIGINT         NOT NULL DEFAULT 0,
    deleted      TINYINT        NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_unit_tenant_name (tenant_id, name)
);

CREATE TABLE IF NOT EXISTS biz_attr_group (
    id            BIGINT      NOT NULL,
    tenant_id     BIGINT      NOT NULL,
    type          VARCHAR(16) NOT NULL,
    name          VARCHAR(64) NOT NULL,
    required_flag TINYINT     NOT NULL DEFAULT 0,
    sort_no       INT         NOT NULL DEFAULT 0,
    status        TINYINT     NOT NULL DEFAULT 1,
    created_at    DATETIME    NOT NULL,
    updated_at    DATETIME    NOT NULL,
    created_by    BIGINT      NOT NULL DEFAULT 0,
    updated_by    BIGINT      NOT NULL DEFAULT 0,
    deleted       TINYINT     NOT NULL DEFAULT 0,
    PRIMARY KEY (id)
);

CREATE TABLE IF NOT EXISTS biz_attr_item (
    id           BIGINT         NOT NULL,
    tenant_id    BIGINT         NOT NULL,
    group_id     BIGINT         NOT NULL,
    name         VARCHAR(64)    NOT NULL,
    price_delta  DECIMAL(12, 2) NOT NULL DEFAULT 0.00,
    default_flag TINYINT        NOT NULL DEFAULT 0,
    sort_no      INT            NOT NULL DEFAULT 0,
    status       TINYINT        NOT NULL DEFAULT 1,
    created_at   DATETIME       NOT NULL,
    updated_at   DATETIME       NOT NULL,
    created_by   BIGINT         NOT NULL DEFAULT 0,
    updated_by   BIGINT         NOT NULL DEFAULT 0,
    deleted      TINYINT        NOT NULL DEFAULT 0,
    PRIMARY KEY (id)
);

CREATE TABLE IF NOT EXISTS biz_dish (
    id               BIGINT         NOT NULL,
    tenant_id        BIGINT         NOT NULL,
    category_id      BIGINT         NOT NULL,
    unit_id          BIGINT         NULL,
    dish_code        VARCHAR(64)    NULL,
    name             VARCHAR(128)   NOT NULL,
    price            DECIMAL(12, 2) NOT NULL DEFAULT 0.00,
    cost             DECIMAL(12, 2) NOT NULL DEFAULT 0.00,
    image_url        VARCHAR(512)   NULL,
    description      VARCHAR(512)   NULL,
    finance_category VARCHAR(64)    NULL,
    sold_out         TINYINT        NOT NULL DEFAULT 0,
    status           TINYINT        NOT NULL DEFAULT 1,
    sort_no          INT            NOT NULL DEFAULT 0,
    created_at       DATETIME       NOT NULL,
    updated_at       DATETIME       NOT NULL,
    created_by       BIGINT         NOT NULL DEFAULT 0,
    updated_by       BIGINT         NOT NULL DEFAULT 0,
    deleted          TINYINT        NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_dish_tenant_code (tenant_id, dish_code)
);

CREATE TABLE IF NOT EXISTS biz_dish_attr (
    id         BIGINT   NOT NULL,
    tenant_id  BIGINT   NOT NULL,
    dish_id    BIGINT   NOT NULL,
    group_id   BIGINT   NOT NULL,
    created_at DATETIME NOT NULL,
    updated_at DATETIME NOT NULL,
    created_by BIGINT   NOT NULL DEFAULT 0,
    updated_by BIGINT   NOT NULL DEFAULT 0,
    deleted    TINYINT  NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_dish_attr (tenant_id, dish_id, group_id)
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
