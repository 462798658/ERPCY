-- V3: 门店扩展、桌台、菜品、规格/做法、单位等基础资料
-- 全部为租户业务表，含 tenant_id，由多租户拦截器自动隔离

ALTER TABLE biz_store
    ADD COLUMN open_time     TIME        NULL COMMENT '营业开始时间',
    ADD COLUMN close_time    TIME        NULL COMMENT '营业结束时间',
    ADD COLUMN business_days VARCHAR(32) NULL COMMENT '营业日:1-7 逗号分隔';

CREATE TABLE IF NOT EXISTS biz_table_area (
    id         BIGINT      NOT NULL,
    tenant_id  BIGINT      NOT NULL COMMENT '租户ID',
    store_id   BIGINT      NOT NULL COMMENT '门店ID',
    name       VARCHAR(64) NOT NULL COMMENT '区域名称',
    sort_no    INT         NOT NULL DEFAULT 0 COMMENT '排序',
    status     TINYINT     NOT NULL DEFAULT 1 COMMENT '状态:1启用,0停用',
    created_at DATETIME    NOT NULL,
    updated_at DATETIME    NOT NULL,
    created_by BIGINT      NOT NULL DEFAULT 0,
    updated_by BIGINT      NOT NULL DEFAULT 0,
    deleted    TINYINT     NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_table_area_store_name (tenant_id, store_id, name),
    KEY idx_table_area_store (tenant_id, store_id)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COMMENT = '桌台区域';

CREATE TABLE IF NOT EXISTS biz_table (
    id         BIGINT       NOT NULL,
    tenant_id  BIGINT       NOT NULL COMMENT '租户ID',
    store_id   BIGINT       NOT NULL COMMENT '门店ID',
    area_id    BIGINT       NULL COMMENT '区域ID',
    table_no   VARCHAR(32)  NOT NULL COMMENT '桌台号',
    name       VARCHAR(64)  NULL COMMENT '桌台名称',
    seats      INT          NOT NULL DEFAULT 4 COMMENT '座位数',
    qr_code    VARCHAR(128) NULL COMMENT '二维码内容',
    status     TINYINT      NOT NULL DEFAULT 1 COMMENT '状态:1启用,0停用',
    created_at DATETIME     NOT NULL,
    updated_at DATETIME     NOT NULL,
    created_by BIGINT       NOT NULL DEFAULT 0,
    updated_by BIGINT       NOT NULL DEFAULT 0,
    deleted    TINYINT      NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_table_store_no (tenant_id, store_id, table_no),
    KEY idx_table_store (tenant_id, store_id),
    KEY idx_table_area (tenant_id, area_id)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COMMENT = '桌台';

CREATE TABLE IF NOT EXISTS biz_dish_category (
    id         BIGINT      NOT NULL,
    tenant_id  BIGINT      NOT NULL COMMENT '租户ID',
    parent_id  BIGINT      NOT NULL DEFAULT 0 COMMENT '父级ID，0为根',
    name       VARCHAR(64) NOT NULL COMMENT '分类名称',
    sort_no    INT         NOT NULL DEFAULT 0 COMMENT '排序',
    status     TINYINT     NOT NULL DEFAULT 1 COMMENT '状态:1启用,0停用',
    created_at DATETIME    NOT NULL,
    updated_at DATETIME    NOT NULL,
    created_by BIGINT      NOT NULL DEFAULT 0,
    updated_by BIGINT      NOT NULL DEFAULT 0,
    deleted    TINYINT     NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    KEY idx_dish_category_tenant (tenant_id),
    KEY idx_dish_category_parent (tenant_id, parent_id)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COMMENT = '菜品分类';

CREATE TABLE IF NOT EXISTS biz_unit (
    id           BIGINT       NOT NULL,
    tenant_id    BIGINT       NOT NULL COMMENT '租户ID',
    name         VARCHAR(32)  NOT NULL COMMENT '单位名称',
    symbol       VARCHAR(16)  NULL COMMENT '单位符号',
    ratio        DECIMAL(12, 3) NOT NULL DEFAULT 1.000 COMMENT '换算比例',
    base_unit_id BIGINT       NULL COMMENT '基准单位ID',
    status       TINYINT      NOT NULL DEFAULT 1 COMMENT '状态:1启用,0停用',
    created_at   DATETIME     NOT NULL,
    updated_at   DATETIME     NOT NULL,
    created_by   BIGINT       NOT NULL DEFAULT 0,
    updated_by   BIGINT       NOT NULL DEFAULT 0,
    deleted      TINYINT      NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_unit_tenant_name (tenant_id, name)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COMMENT = '菜品单位';

CREATE TABLE IF NOT EXISTS biz_attr_group (
    id            BIGINT      NOT NULL,
    tenant_id     BIGINT      NOT NULL COMMENT '租户ID',
    type          VARCHAR(16) NOT NULL COMMENT '类型:SPEC规格,METHOD做法',
    name          VARCHAR(64) NOT NULL COMMENT '分组名称',
    required_flag TINYINT     NOT NULL DEFAULT 0 COMMENT '是否必选',
    sort_no       INT         NOT NULL DEFAULT 0 COMMENT '排序',
    status        TINYINT     NOT NULL DEFAULT 1 COMMENT '状态:1启用,0停用',
    created_at    DATETIME    NOT NULL,
    updated_at    DATETIME    NOT NULL,
    created_by    BIGINT      NOT NULL DEFAULT 0,
    updated_by    BIGINT      NOT NULL DEFAULT 0,
    deleted       TINYINT     NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    KEY idx_attr_group_tenant_type (tenant_id, type)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COMMENT = '规格/做法分组';

CREATE TABLE IF NOT EXISTS biz_attr_item (
    id          BIGINT       NOT NULL,
    tenant_id   BIGINT       NOT NULL COMMENT '租户ID',
    group_id    BIGINT       NOT NULL COMMENT '分组ID',
    name        VARCHAR(64)  NOT NULL COMMENT '选项名称',
    price_delta DECIMAL(12, 2) NOT NULL DEFAULT 0.00 COMMENT '加价',
    default_flag TINYINT     NOT NULL DEFAULT 0 COMMENT '是否默认',
    sort_no     INT          NOT NULL DEFAULT 0 COMMENT '排序',
    status      TINYINT      NOT NULL DEFAULT 1 COMMENT '状态:1启用,0停用',
    created_at  DATETIME     NOT NULL,
    updated_at  DATETIME     NOT NULL,
    created_by  BIGINT       NOT NULL DEFAULT 0,
    updated_by  BIGINT       NOT NULL DEFAULT 0,
    deleted     TINYINT      NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    KEY idx_attr_item_group (tenant_id, group_id)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COMMENT = '规格/做法选项';

CREATE TABLE IF NOT EXISTS biz_dish (
    id               BIGINT       NOT NULL,
    tenant_id        BIGINT       NOT NULL COMMENT '租户ID',
    category_id      BIGINT       NOT NULL COMMENT '分类ID',
    unit_id          BIGINT       NULL COMMENT '单位ID',
    dish_code        VARCHAR(64)  NULL COMMENT '菜品编码',
    name             VARCHAR(128) NOT NULL COMMENT '菜品名称',
    price            DECIMAL(12, 2) NOT NULL DEFAULT 0.00 COMMENT '售价',
    cost             DECIMAL(12, 2) NOT NULL DEFAULT 0.00 COMMENT '成本',
    image_url        VARCHAR(512) NULL COMMENT '图片地址',
    description      VARCHAR(512) NULL COMMENT '描述',
    finance_category VARCHAR(64)  NULL COMMENT '财务分类',
    sold_out         TINYINT      NOT NULL DEFAULT 0 COMMENT '是否沽清',
    status           TINYINT      NOT NULL DEFAULT 1 COMMENT '状态:1上架,0下架',
    sort_no          INT          NOT NULL DEFAULT 0 COMMENT '排序',
    created_at       DATETIME     NOT NULL,
    updated_at       DATETIME     NOT NULL,
    created_by       BIGINT       NOT NULL DEFAULT 0,
    updated_by       BIGINT       NOT NULL DEFAULT 0,
    deleted          TINYINT      NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_dish_tenant_code (tenant_id, dish_code),
    KEY idx_dish_category (tenant_id, category_id)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COMMENT = '菜品';

CREATE TABLE IF NOT EXISTS biz_dish_attr (
    id         BIGINT   NOT NULL,
    tenant_id  BIGINT   NOT NULL COMMENT '租户ID',
    dish_id    BIGINT   NOT NULL COMMENT '菜品ID',
    group_id   BIGINT   NOT NULL COMMENT '规格/做法分组ID',
    created_at DATETIME NOT NULL,
    updated_at DATETIME NOT NULL,
    created_by BIGINT   NOT NULL DEFAULT 0,
    updated_by BIGINT   NOT NULL DEFAULT 0,
    deleted    TINYINT  NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_dish_attr (tenant_id, dish_id, group_id),
    KEY idx_dish_attr_dish (tenant_id, dish_id)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COMMENT = '菜品规格做法关联';

INSERT INTO sys_menu (id, parent_id, name, menu_type, path, permission, icon, sort_no, status,
                      created_at, updated_at, created_by, updated_by, deleted)
VALUES
    -- 门店操作按钮
    (2301, 2004, '新增门店', 'BUTTON', NULL, 'store:create', NULL, 1, 1, NOW(), NOW(), 0, 0, 0),
    (2302, 2004, '编辑门店', 'BUTTON', NULL, 'store:update', NULL, 2, 1, NOW(), NOW(), 0, 0, 0),
    (2303, 2004, '删除门店', 'BUTTON', NULL, 'store:delete', NULL, 3, 1, NOW(), NOW(), 0, 0, 0),
    (2304, 2004, '查看门店', 'BUTTON', NULL, 'store:view', NULL, 4, 1, NOW(), NOW(), 0, 0, 0),
    -- 桌台
    (2005, 0, '桌台管理', 'MENU', '/stores/tables', 'table:list', 'Grid', 21, 1, NOW(), NOW(), 0, 0, 0),
    (2401, 2005, '新增桌台', 'BUTTON', NULL, 'table:create', NULL, 1, 1, NOW(), NOW(), 0, 0, 0),
    (2402, 2005, '编辑桌台', 'BUTTON', NULL, 'table:update', NULL, 2, 1, NOW(), NOW(), 0, 0, 0),
    (2403, 2005, '删除桌台', 'BUTTON', NULL, 'table:delete', NULL, 3, 1, NOW(), NOW(), 0, 0, 0),
    (2404, 2005, '批量生成桌台', 'BUTTON', NULL, 'table:batch', NULL, 4, 1, NOW(), NOW(), 0, 0, 0),
    -- 菜品
    (3000, 0, '菜品管理', 'DIR', '/menu', NULL, 'Food', 30, 1, NOW(), NOW(), 0, 0, 0),
    (3001, 3000, '菜品分类', 'MENU', '/menu/categories', 'dish:category:list', 'Folder', 1, 1, NOW(), NOW(), 0, 0, 0),
    (3002, 3000, '菜品列表', 'MENU', '/menu/dishes', 'dish:list', 'Dish', 2, 1, NOW(), NOW(), 0, 0, 0),
    (3003, 3000, '规格与做法', 'MENU', '/menu/attributes', 'dish:attr:list', 'SetUp', 3, 1, NOW(), NOW(), 0, 0, 0),
    (3101, 3001, '新增分类', 'BUTTON', NULL, 'dish:category:create', NULL, 1, 1, NOW(), NOW(), 0, 0, 0),
    (3102, 3001, '编辑分类', 'BUTTON', NULL, 'dish:category:update', NULL, 2, 1, NOW(), NOW(), 0, 0, 0),
    (3103, 3001, '删除分类', 'BUTTON', NULL, 'dish:category:delete', NULL, 3, 1, NOW(), NOW(), 0, 0, 0),
    (3201, 3002, '新增菜品', 'BUTTON', NULL, 'dish:create', NULL, 1, 1, NOW(), NOW(), 0, 0, 0),
    (3202, 3002, '编辑菜品', 'BUTTON', NULL, 'dish:update', NULL, 2, 1, NOW(), NOW(), 0, 0, 0),
    (3203, 3002, '删除菜品', 'BUTTON', NULL, 'dish:delete', NULL, 3, 1, NOW(), NOW(), 0, 0, 0),
    (3204, 3002, '上下架/沽清', 'BUTTON', NULL, 'dish:status', NULL, 4, 1, NOW(), NOW(), 0, 0, 0),
    (3301, 3003, '维护规格做法', 'BUTTON', NULL, 'dish:attr:manage', NULL, 1, 1, NOW(), NOW(), 0, 0, 0),
    (3302, 3003, '维护单位', 'BUTTON', NULL, 'dish:unit:manage', NULL, 2, 1, NOW(), NOW(), 0, 0, 0);
