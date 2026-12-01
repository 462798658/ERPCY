-- V2: RBAC 菜单与角色菜单关系
-- sys_menu 为全局表（无 tenant_id），由平台统一维护；sys_role_menu 为租户表

CREATE TABLE IF NOT EXISTS sys_menu (
    id         BIGINT       NOT NULL COMMENT '主键',
    parent_id  BIGINT       NOT NULL DEFAULT 0 COMMENT '父级ID，0为根',
    name       VARCHAR(64)  NOT NULL COMMENT '菜单名称',
    menu_type  VARCHAR(16)  NOT NULL COMMENT '类型:DIR/MENU/BUTTON',
    path       VARCHAR(128) NULL COMMENT '前端路由',
    permission VARCHAR(128) NULL COMMENT '权限标识',
    icon       VARCHAR(64)  NULL COMMENT '图标',
    sort_no    INT          NOT NULL DEFAULT 0 COMMENT '排序',
    status     TINYINT      NOT NULL DEFAULT 1 COMMENT '状态:1启用,0停用',
    created_at DATETIME     NOT NULL,
    updated_at DATETIME     NOT NULL,
    created_by BIGINT       NOT NULL DEFAULT 0,
    updated_by BIGINT       NOT NULL DEFAULT 0,
    deleted    TINYINT      NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    KEY idx_sys_menu_parent (parent_id)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COMMENT = '菜单与按钮权限';

CREATE TABLE IF NOT EXISTS sys_role_menu (
    id         BIGINT   NOT NULL,
    tenant_id  BIGINT   NOT NULL COMMENT '租户ID',
    role_id    BIGINT   NOT NULL,
    menu_id    BIGINT   NOT NULL,
    created_at DATETIME NOT NULL,
    updated_at DATETIME NOT NULL,
    created_by BIGINT   NOT NULL DEFAULT 0,
    updated_by BIGINT   NOT NULL DEFAULT 0,
    deleted    TINYINT  NOT NULL DEFAULT 0,
    PRIMARY KEY (id),
    UNIQUE KEY uk_sys_role_menu (tenant_id, role_id, menu_id),
    KEY idx_sys_role_menu_tenant (tenant_id)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COMMENT = '角色菜单关系';

INSERT INTO sys_menu (id, parent_id, name, menu_type, path, permission, icon, sort_no, status,
                      created_at, updated_at, created_by, updated_by, deleted)
VALUES (1001, 0, '工作台', 'MENU', '/dashboard', 'dashboard:view', 'Odometer', 10, 1, NOW(), NOW(), 0, 0, 0),
       (2000, 0, '系统管理', 'DIR', '/system', NULL, 'Setting', 90, 1, NOW(), NOW(), 0, 0, 0),
       (2001, 2000, '员工管理', 'MENU', '/system/users', 'system:user:list', 'User', 91, 1, NOW(), NOW(), 0, 0, 0),
       (2002, 2000, '角色权限', 'MENU', '/system/roles', 'system:role:list', 'Avatar', 92, 1, NOW(), NOW(), 0, 0, 0),
       (2004, 0, '门店管理', 'MENU', '/stores', 'store:list', 'Shop', 20, 1, NOW(), NOW(), 0, 0, 0),
       (2101, 2001, '新增员工', 'BUTTON', NULL, 'system:user:create', NULL, 1, 1, NOW(), NOW(), 0, 0, 0),
       (2102, 2001, '编辑员工', 'BUTTON', NULL, 'system:user:update', NULL, 2, 1, NOW(), NOW(), 0, 0, 0),
       (2103, 2001, '删除员工', 'BUTTON', NULL, 'system:user:delete', NULL, 3, 1, NOW(), NOW(), 0, 0, 0),
       (2104, 2001, '重置密码', 'BUTTON', NULL, 'system:user:reset', NULL, 4, 1, NOW(), NOW(), 0, 0, 0),
       (2105, 2001, '分配门店', 'BUTTON', NULL, 'system:user:assign', NULL, 5, 1, NOW(), NOW(), 0, 0, 0),
       (2201, 2002, '新增角色', 'BUTTON', NULL, 'system:role:create', NULL, 1, 1, NOW(), NOW(), 0, 0, 0),
       (2202, 2002, '编辑角色', 'BUTTON', NULL, 'system:role:update', NULL, 2, 1, NOW(), NOW(), 0, 0, 0),
       (2203, 2002, '删除角色', 'BUTTON', NULL, 'system:role:delete', NULL, 3, 1, NOW(), NOW(), 0, 0, 0),
       (2204, 2002, '分配权限', 'BUTTON', NULL, 'system:role:assign', NULL, 4, 1, NOW(), NOW(), 0, 0, 0);
