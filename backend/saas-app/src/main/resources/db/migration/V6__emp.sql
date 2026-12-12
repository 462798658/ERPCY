-- ============================================================================
-- 文件：12-emp.sql
-- 用途：连锁餐饮 SaaS 收银后台 —— 员工与权限域建表脚本（DDL）
-- 域：emp_ 员工、登录账号、角色、权限资源、角色权限、用户角色、用户门店数据范围、操作日志
-- 表数量：8
-- 生成日期：2026-12-12
-- 基准文档：docs/02-数据库设计/00-设计规范与表清单.md（§2 命名 / §3 公共字段 / §4 数据类型 / §5 外键策略 / §6 全局枚举）
-- 说明：1) 不声明 FOREIGN KEY 物理约束，关系由 [FK→表.列] 注释 + 索引表达；
--       2) 加载顺序：10-sys.sql → 11-org.sql → 本文件 → 13-cfg.sql；
--       3) 业务默认值不使用 NULL，统一使用 0 / '' / '1970-01-01'。
-- ============================================================================

SET NAMES utf8mb4;

-- ----------------------------------------------------------------------------
-- 1. emp_employee 员工档案（门店级：tenant_id + store_id）
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `emp_employee` (
  `id`                bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`         bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '所属门店ID，0=总部/全域 [FK→org_store.id]',
  `emp_no`            varchar(32)      NOT NULL DEFAULT ''     COMMENT '员工工号',
  `emp_name`          varchar(64)      NOT NULL DEFAULT ''     COMMENT '员工姓名',
  `phone`             varchar(20)      NOT NULL DEFAULT ''     COMMENT '手机号',
  `id_card_cipher`    varchar(512)     NOT NULL DEFAULT ''     COMMENT '身份证号密文（AES-256 加密存储，禁止明文落库）',
  `id_card_mask`      varchar(32)      NOT NULL DEFAULT ''     COMMENT '身份证号脱敏展示，如3101**********1234',
  `gender`            tinyint unsigned NOT NULL DEFAULT 0      COMMENT '性别：0未知 1男 2女',
  `birthday`          date             NOT NULL DEFAULT '1970-01-01' COMMENT '出生日期，1970-01-01=未填写',
  `dept_name`         varchar(64)      NOT NULL DEFAULT ''     COMMENT '所属部门名称',
  `position`          varchar(64)      NOT NULL DEFAULT ''     COMMENT '岗位/职位',
  `emp_type`          tinyint unsigned NOT NULL DEFAULT 1      COMMENT '用工类型：1全职 2兼职 3小时工 4实习',
  `entry_date`        date             NOT NULL DEFAULT '1970-01-01' COMMENT '入职日期',
  `leave_date`        date             NOT NULL DEFAULT '1970-01-01' COMMENT '离职日期，1970-01-01=在职',
  `work_status`       tinyint unsigned NOT NULL DEFAULT 1      COMMENT '在职状态：0离职 1在职 2试用 3停薪留职',
  `status`            tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`            varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`        tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`           int unsigned     NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_emp_no` (`tenant_id`,`emp_no`),
  KEY `idx_phone` (`tenant_id`,`phone`),
  KEY `idx_store_status` (`tenant_id`,`store_id`,`status`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='员工档案';

-- ----------------------------------------------------------------------------
-- 2. emp_user 登录账号（租户级：tenant_id，store_id=0）
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `emp_user` (
  `id`                bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`         bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '所属门店ID，0=总部/全域 [FK→org_store.id]',
  `employee_id`       bigint unsigned  NOT NULL DEFAULT 0      COMMENT '关联员工ID，0=未绑定员工 [FK→emp_employee.id]',
  `username`          varchar(64)      NOT NULL DEFAULT ''     COMMENT '登录账号',
  `password_hash`     varchar(128)     NOT NULL DEFAULT ''     COMMENT '密码哈希（BCrypt/Argon2 摘要，禁止明文与可逆加密）',
  `salt`              varchar(64)      NOT NULL DEFAULT ''     COMMENT '密码盐值',
  `real_name`         varchar(64)      NOT NULL DEFAULT ''     COMMENT '真实姓名',
  `phone`             varchar(20)      NOT NULL DEFAULT ''     COMMENT '手机号',
  `avatar`            varchar(255)     NOT NULL DEFAULT ''     COMMENT '头像地址',
  `user_type`         tinyint unsigned NOT NULL DEFAULT 2      COMMENT '账号类型：1总部 2门店',
  `is_super`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否超级管理员：0否 1是',
  `login_fail_times`  tinyint unsigned NOT NULL DEFAULT 0      COMMENT '连续登录失败次数',
  `locked_until`      datetime         NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '锁定截止时间，1970-01-01 00:00:00=未锁定',
  `last_login_at`     datetime         NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '最后登录时间，1970-01-01 00:00:00=从未登录',
  `last_login_ip`     varchar(64)      NOT NULL DEFAULT ''     COMMENT '最后登录IP',
  `pwd_updated_at`    datetime         NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '密码最后修改时间，1970-01-01 00:00:00=从未修改',
  `status`            tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`            varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`        tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`           int unsigned     NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_username` (`tenant_id`,`username`),
  KEY `idx_employee` (`tenant_id`,`employee_id`),
  KEY `idx_phone` (`tenant_id`,`phone`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='登录账号';

-- ----------------------------------------------------------------------------
-- 3. emp_role 角色（租户级）
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `emp_role` (
  `id`                bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`         bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '所属门店ID，0=总部/全域 [FK→org_store.id]',
  `role_code`         varchar(32)      NOT NULL DEFAULT ''     COMMENT '角色编码',
  `role_name`         varchar(64)      NOT NULL DEFAULT ''     COMMENT '角色名称',
  `role_type`         tinyint unsigned NOT NULL DEFAULT 2      COMMENT '角色类型：1总部 2门店',
  `data_scope`        tinyint unsigned NOT NULL DEFAULT 4      COMMENT '数据范围：1全部 2本区域 3本门店 4本人',
  `is_system`         tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否系统内置角色：0否 1是（内置角色不可删除）',
  `sort_no`           int unsigned     NOT NULL DEFAULT 0      COMMENT '排序号，越小越靠前',
  `status`            tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`            varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`        tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`           int unsigned     NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_role_code` (`tenant_id`,`role_code`),
  KEY `idx_role_type` (`tenant_id`,`role_type`,`status`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='角色';

-- ----------------------------------------------------------------------------
-- 4. emp_permission 权限资源（菜单/按钮/接口，树形，租户级）
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `emp_permission` (
  `id`                bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`         bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '所属门店ID，0=总部/全域 [FK→org_store.id]',
  `parent_id`         bigint unsigned  NOT NULL DEFAULT 0      COMMENT '父权限ID，0=根节点 [FK→emp_permission.id]',
  `perm_code`         varchar(64)      NOT NULL DEFAULT ''     COMMENT '权限编码，如 emp:user:add',
  `perm_name`         varchar(64)      NOT NULL DEFAULT ''     COMMENT '权限名称',
  `perm_type`         tinyint unsigned NOT NULL DEFAULT 2      COMMENT '权限类型：1目录 2菜单 3按钮 4接口',
  `path`              varchar(255)     NOT NULL DEFAULT ''     COMMENT '前端路由地址',
  `component`         varchar(255)     NOT NULL DEFAULT ''     COMMENT '前端组件路径',
  `api_path`          varchar(255)     NOT NULL DEFAULT ''     COMMENT '后端接口路径，如 /api/emp/user/list',
  `http_method`       varchar(16)      NOT NULL DEFAULT ''     COMMENT '接口请求方式：GET/POST/PUT/DELETE，空=不限',
  `icon`              varchar(64)      NOT NULL DEFAULT ''     COMMENT '图标标识',
  `sort_no`           int unsigned     NOT NULL DEFAULT 0      COMMENT '同级排序号，越小越靠前',
  `is_visible`        tinyint unsigned NOT NULL DEFAULT 1      COMMENT '是否显示：0隐藏 1显示',
  `is_cache`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否缓存：0否 1是',
  `level`             tinyint unsigned NOT NULL DEFAULT 1      COMMENT '层级：1一级 2二级 3三级',
  `status`            tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`            varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`        tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`           int unsigned     NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_perm_code` (`tenant_id`,`perm_code`),
  KEY `idx_parent` (`tenant_id`,`parent_id`,`sort_no`),
  KEY `idx_perm_type` (`tenant_id`,`perm_type`,`status`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='权限资源（菜单/按钮/接口）';

-- ----------------------------------------------------------------------------
-- 5. emp_role_permission 角色权限（租户级）
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `emp_role_permission` (
  `id`                bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`         bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '所属门店ID，0=总部/全域 [FK→org_store.id]',
  `role_id`           bigint unsigned  NOT NULL DEFAULT 0      COMMENT '角色ID [FK→emp_role.id]',
  `permission_id`     bigint unsigned  NOT NULL DEFAULT 0      COMMENT '权限ID [FK→emp_permission.id]',
  `remark`            varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`        tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`           int unsigned     NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_role_perm` (`tenant_id`,`role_id`,`permission_id`),
  KEY `idx_permission` (`tenant_id`,`permission_id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='角色权限关联';

-- ----------------------------------------------------------------------------
-- 6. emp_user_role 用户角色（租户级）
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `emp_user_role` (
  `id`                bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`         bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '所属门店ID，0=总部/全域 [FK→org_store.id]',
  `user_id`           bigint unsigned  NOT NULL DEFAULT 0      COMMENT '用户ID [FK→emp_user.id]',
  `role_id`           bigint unsigned  NOT NULL DEFAULT 0      COMMENT '角色ID [FK→emp_role.id]',
  `remark`            varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`        tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`           int unsigned     NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_user_role` (`tenant_id`,`user_id`,`role_id`),
  KEY `idx_role` (`tenant_id`,`role_id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='用户角色关联';

-- ----------------------------------------------------------------------------
-- 7. emp_user_store 用户门店数据范围（租户级，授权到具体门店）
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `emp_user_store` (
  `id`                bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`         bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '授权门店ID，0=总部/全域 [FK→org_store.id]',
  `user_id`           bigint unsigned  NOT NULL DEFAULT 0      COMMENT '用户ID [FK→emp_user.id]',
  `is_default`        tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否默认登录门店：0否 1是',
  `remark`            varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`        tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`           int unsigned     NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_user_store` (`tenant_id`,`user_id`,`store_id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='用户门店数据范围';

-- ----------------------------------------------------------------------------
-- 8. emp_oper_log 操作日志（高写入流水表，按 oper_at 归档，保留 12 个月）
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `emp_oper_log` (
  `id`                bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`         bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `user_id`           bigint unsigned  NOT NULL DEFAULT 0      COMMENT '操作人用户ID，0=系统任务 [FK→emp_user.id]',
  `user_name`         varchar(64)      NOT NULL DEFAULT ''     COMMENT '操作人姓名（冗余快照）',
  `module`            varchar(64)      NOT NULL DEFAULT ''     COMMENT '操作模块，如 emp:user、ord:order',
  `oper_type`         tinyint unsigned NOT NULL DEFAULT 0      COMMENT '操作类型：1新增 2修改 3删除 4查询 5导出 6导入 7登录 8登出 9审核 10其他',
  `biz_type`          varchar(64)      NOT NULL DEFAULT ''     COMMENT '业务类型，如 emp_user、ord_order',
  `biz_id`            bigint unsigned  NOT NULL DEFAULT 0      COMMENT '业务主键ID',
  `request_url`       varchar(512)     NOT NULL DEFAULT ''     COMMENT '请求地址',
  `request_method`    varchar(16)      NOT NULL DEFAULT ''     COMMENT '请求方式：GET/POST/PUT/DELETE',
  `request_param`     text             NOT NULL                COMMENT '请求参数（敏感字段脱敏后记录）',
  `response_code`     int unsigned     NOT NULL DEFAULT 0      COMMENT '响应状态码',
  `response_msg`      varchar(255)     NOT NULL DEFAULT ''     COMMENT '响应消息摘要',
  `ip`                varchar(64)      NOT NULL DEFAULT ''     COMMENT '客户端IP',
  `user_agent`        varchar(512)     NOT NULL DEFAULT ''     COMMENT '客户端User-Agent',
  `cost_ms`           int unsigned     NOT NULL DEFAULT 0      COMMENT '耗时（毫秒）',
  `oper_at`           datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '操作时间',
  `created_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_t_store_at` (`tenant_id`,`store_id`,`oper_at`),
  KEY `idx_t_biz` (`tenant_id`,`biz_type`,`biz_id`),
  KEY `idx_user_at` (`tenant_id`,`user_id`,`oper_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='操作日志';

-- 12-emp.sql 结束（8 张表）
