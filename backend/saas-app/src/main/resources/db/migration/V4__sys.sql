-- =====================================================================================
-- 文件：10-sys.sql
-- 用途：连锁餐饮 SaaS 收银后台 —— 平台与租户域数据库结构定义（DDL）
-- 域：sys_ 平台与租户（租户、套餐、订阅、模块、配额、数据源、开通日志、平台账号权限、
--      字典、行政区划、文件、导入导出与清理任务、公告、告警、待办、意见反馈）
-- 表数量：23 张
-- 数据库：MySQL 8.0.32+ / InnoDB / utf8mb4 / utf8mb4_0900_ai_ci / ROW_FORMAT=DYNAMIC
-- 约定：依据《00-设计规范与表清单.md》§2 命名规范、§3 公共字段、§4 数据类型、§5 外键策略
--       - 不声明 FOREIGN KEY 物理约束，关系通过 [FK→表.列] 注释 + 索引表达
--       - 平台级表不含 tenant_id 与 idx_t_store，改用业务普通索引
--       - 金额 decimal(14,2)、单价 decimal(12,4)、数量 decimal(12,4)、比率 decimal(9,6)
--       - 状态/类型 tinyint unsigned，取值在字段注释中写全
-- 加载顺序：第 1 个脚本（需在 11-org.sql 之前执行）
-- 生成日期：2026-12-12
-- =====================================================================================

SET NAMES utf8mb4;

-- -------------------------------------------------------------------------------------
-- 1. sys_tenant 租户（商户）
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_tenant` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `tenant_no`            varchar(32)     NOT NULL DEFAULT ''                              COMMENT '租户编码，全局唯一，规则 T+yyyyMMdd+6位序列',
  `tenant_name`          varchar(64)     NOT NULL DEFAULT ''                              COMMENT '租户名称（商户品牌全称）',
  `short_name`           varchar(32)     NOT NULL DEFAULT ''                              COMMENT '租户简称，用于小票抬头与列表展示',
  `contact_name`         varchar(64)     NOT NULL DEFAULT ''                              COMMENT '联系人姓名',
  `contact_phone`        varchar(20)     NOT NULL DEFAULT ''                              COMMENT '联系人手机号，用于登录与业务通知',
  `contact_email`        varchar(128)    NOT NULL DEFAULT ''                              COMMENT '联系人邮箱，用于账单与告警通知',
  `industry_type`        tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '餐饮业态：0未设置 1正餐 2快餐 3火锅 4团餐 5茶饮 9其他',
  `package_id`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '当前生效套餐ID [FK→sys_tenant_package.id]',
  `status`               tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '租户状态：0待开通 1正常 2欠费停用 3已注销',
  `db_mode`              tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '数据库模式：0共享库 1独立库',
  `db_name`              varchar(64)     NOT NULL DEFAULT ''                              COMMENT '独立库数据库名，db_mode=0 时为空',
  `expire_at`            datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'            COMMENT '服务到期时间，1970-01-01 表示永久',
  `open_at`              datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'            COMMENT '正式开通时间，未开通为 1970-01-01',
  `province_code`        varchar(12)     NOT NULL DEFAULT ''                              COMMENT '所在省份行政区划编码 [FK→sys_region.region_code]',
  `city_code`            varchar(12)     NOT NULL DEFAULT ''                              COMMENT '所在城市行政区划编码 [FK→sys_region.region_code]',
  `district_code`        varchar(12)     NOT NULL DEFAULT ''                              COMMENT '所在区县行政区划编码 [FK→sys_region.region_code]',
  `address`              varchar(255)    NOT NULL DEFAULT ''                              COMMENT '详细地址',
  `logo_url`             varchar(500)    NOT NULL DEFAULT ''                              COMMENT '品牌LOGO地址',
  `sale_user_id`         bigint unsigned NOT NULL DEFAULT 0                               COMMENT '归属销售/客户成功经理ID [FK→sys_platform_user.id]',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→sys_platform_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→sys_platform_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_no` (`tenant_no`),
  KEY `idx_tenant_name` (`tenant_name`),
  KEY `idx_contact_phone` (`contact_phone`),
  KEY `idx_status` (`status`,`expire_at`),
  KEY `idx_package` (`package_id`),
  KEY `idx_sale_user` (`sale_user_id`),
  KEY `idx_region_code` (`province_code`,`city_code`,`district_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='租户（商户）';

-- -------------------------------------------------------------------------------------
-- 2. sys_tenant_package 租户套餐/版本
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_tenant_package` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `package_code`         varchar(32)     NOT NULL DEFAULT ''                              COMMENT '套餐编码，全局唯一，如 BASIC/PRO/FLAGSHIP',
  `package_name`         varchar(64)     NOT NULL DEFAULT ''                              COMMENT '套餐名称，如 基础版/专业版/旗舰版',
  `package_type`         tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '套餐类型：1标准版 2行业版 3定制版 4试用版',
  `price_amount`         decimal(12,4)   NOT NULL DEFAULT 0.0000                          COMMENT '套餐单价（元/年）',
  `store_limit`          int unsigned    NOT NULL DEFAULT 0                               COMMENT '可开门店数上限，0=不限',
  `user_limit`           int unsigned    NOT NULL DEFAULT 0                               COMMENT '可开账号数上限，0=不限',
  `device_limit`         int unsigned    NOT NULL DEFAULT 0                               COMMENT '可绑设备数上限，0=不限',
  `module_json`          json            DEFAULT NULL                                     COMMENT '开通模块清单JSON，如 ["POS","KDS","MBR"]',
  `trial_days`           int unsigned    NOT NULL DEFAULT 0                               COMMENT '试用天数，0=不支持试用',
  `sort_no`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '排序号，升序',
  `is_default`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '是否默认套餐：0否 1是',
  `status`               tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '状态：0停用 1启用',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→sys_platform_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→sys_platform_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_package_code` (`package_code`),
  KEY `idx_status_sort` (`status`,`sort_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='租户套餐/版本';

-- -------------------------------------------------------------------------------------
-- 3. sys_tenant_subscription 租户订阅记录
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_tenant_subscription` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `subscription_no`      varchar(32)     NOT NULL DEFAULT ''                              COMMENT '订阅单号，全局唯一，规则 SUB+yyyyMMdd+6位序列',
  `tenant_id`            bigint unsigned NOT NULL DEFAULT 0                               COMMENT '租户ID [FK→sys_tenant.id]',
  `package_id`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '套餐ID [FK→sys_tenant_package.id]',
  `start_date`           date            NOT NULL DEFAULT '1970-01-01'                    COMMENT '订阅开始日期',
  `end_date`             date            NOT NULL DEFAULT '1970-01-01'                    COMMENT '订阅结束日期',
  `pay_amount`           decimal(14,2)   NOT NULL DEFAULT 0.00                            COMMENT '实付金额（元）',
  `discount_amount`      decimal(14,2)   NOT NULL DEFAULT 0.00                            COMMENT '优惠金额（元）',
  `pay_status`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '支付状态：0未支付 1支付中 2已支付 3部分退款 4全额退款 5支付失败',
  `pay_code`             varchar(32)     NOT NULL DEFAULT ''                              COMMENT '付款方式编码：CASH现金 WECHAT微信 ALIPAY支付宝 BANK银行卡 CREDIT企业挂账 OTHER其他',
  `trade_no`             varchar(64)     NOT NULL DEFAULT ''                              COMMENT '支付渠道交易号',
  `pay_at`               datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'            COMMENT '支付完成时间，未支付为 1970-01-01',
  `renew_type`           tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '订阅类型：1新购 2续费 3升级 4降级 5赠送 6试用',
  `operator_id`          bigint unsigned NOT NULL DEFAULT 0                               COMMENT '经办人ID [FK→sys_platform_user.id]',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→sys_platform_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→sys_platform_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_sub_no` (`tenant_id`,`subscription_no`),
  KEY `idx_tenant_package` (`tenant_id`,`package_id`),
  KEY `idx_tenant_date` (`tenant_id`,`start_date`,`end_date`),
  KEY `idx_pay_status` (`pay_status`),
  KEY `idx_operator` (`tenant_id`,`operator_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='租户订阅记录';

-- -------------------------------------------------------------------------------------
-- 4. sys_tenant_module 租户模块开通
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_tenant_module` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `tenant_id`            bigint unsigned NOT NULL DEFAULT 0                               COMMENT '租户ID [FK→sys_tenant.id]',
  `module_code`          varchar(32)     NOT NULL DEFAULT ''                              COMMENT '模块编码，如 POS/KDS/MBR/INV/O2O',
  `module_name`          varchar(64)     NOT NULL DEFAULT ''                              COMMENT '模块名称',
  `module_type`          tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '模块类型：1基础模块 2增值模块 3试用模块',
  `is_open`              tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '是否开通：0否 1是',
  `open_at`              datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'            COMMENT '开通时间，未开通为 1970-01-01',
  `expire_at`            datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'            COMMENT '模块到期时间，1970-01-01 表示永久',
  `source_type`          tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '开通来源：1套餐默认 2单独购买 3运营赠送 4试用',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→sys_platform_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→sys_platform_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_module` (`tenant_id`,`module_code`),
  KEY `idx_tenant_open` (`tenant_id`,`is_open`,`expire_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='租户模块开通';

-- -------------------------------------------------------------------------------------
-- 5. sys_tenant_quota 租户配额使用
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_tenant_quota` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `tenant_id`            bigint unsigned NOT NULL DEFAULT 0                               COMMENT '租户ID [FK→sys_tenant.id]',
  `quota_code`           varchar(32)     NOT NULL DEFAULT ''                              COMMENT '配额编码，如 STORE_QTY/USER_QTY/DEVICE_QTY/SMS_QTY/STORAGE_MB',
  `quota_name`           varchar(64)     NOT NULL DEFAULT ''                              COMMENT '配额名称',
  `quota_unit`           varchar(16)     NOT NULL DEFAULT ''                              COMMENT '配额单位，如 个/台/条/MB',
  `used_value`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '已使用量',
  `limit_value`          bigint unsigned NOT NULL DEFAULT 0                               COMMENT '配额上限，0=不限',
  `warn_rate`            decimal(9,6)    NOT NULL DEFAULT 0.800000                        COMMENT '预警阈值比率，达到该比率触发告警',
  `stat_date`            date            NOT NULL DEFAULT '1970-01-01'                    COMMENT '统计日期',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→sys_platform_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→sys_platform_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_quota_date` (`tenant_id`,`quota_code`,`stat_date`),
  KEY `idx_tenant_stat` (`tenant_id`,`stat_date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='租户配额使用';

-- -------------------------------------------------------------------------------------
-- 6. sys_tenant_datasource 租户数据源路由
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_tenant_datasource` (
  `id`                    bigint unsigned NOT NULL AUTO_INCREMENT                         COMMENT '主键ID',
  `tenant_id`             bigint unsigned NOT NULL DEFAULT 0                              COMMENT '租户ID [FK→sys_tenant.id]',
  `db_mode`               tinyint unsigned NOT NULL DEFAULT 0                             COMMENT '数据库模式：0共享库 1独立库',
  `db_name`               varchar(64)     NOT NULL DEFAULT ''                             COMMENT '数据库名',
  `jdbc_url`              varchar(500)    NOT NULL DEFAULT ''                             COMMENT 'JDBC连接串',
  `db_driver`             varchar(128)    NOT NULL DEFAULT 'com.mysql.cj.jdbc.Driver'      COMMENT '数据库驱动类名',
  `db_user`               varchar(64)     NOT NULL DEFAULT ''                             COMMENT '数据库账号',
  `db_password_cipher`    varchar(512)    NOT NULL DEFAULT ''                             COMMENT '数据库密码密文（AES 加密存储）',
  `shard_key`             varchar(64)     NOT NULL DEFAULT ''                             COMMENT '分片键，默认 tenant_id',
  `shard_count`           tinyint unsigned NOT NULL DEFAULT 0                             COMMENT '分表数量，0=不分表',
  `pool_max_size`         int unsigned    NOT NULL DEFAULT 20                             COMMENT '连接池最大连接数',
  `is_default`            tinyint unsigned NOT NULL DEFAULT 0                             COMMENT '是否默认数据源：0否 1是',
  `status`                tinyint unsigned NOT NULL DEFAULT 1                             COMMENT '状态：0停用 1启用',
  `remark`                varchar(255)    NOT NULL DEFAULT ''                             COMMENT '备注',
  `created_by`            bigint unsigned NOT NULL DEFAULT 0                              COMMENT '创建人用户ID [FK→sys_platform_user.id]',
  `created_at`            datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP               COMMENT '创建时间',
  `updated_by`            bigint unsigned NOT NULL DEFAULT 0                              COMMENT '更新人用户ID [FK→sys_platform_user.id]',
  `updated_at`            datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`            tinyint unsigned NOT NULL DEFAULT 0                             COMMENT '删除标记：0否 1是',
  `version`               int unsigned    NOT NULL DEFAULT 0                              COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_db` (`tenant_id`,`db_name`),
  KEY `idx_tenant_status` (`tenant_id`,`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='租户数据源路由';

-- -------------------------------------------------------------------------------------
-- 7. sys_tenant_provision_log 租户开通初始化日志
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_tenant_provision_log` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `tenant_id`            bigint unsigned NOT NULL DEFAULT 0                               COMMENT '租户ID [FK→sys_tenant.id]',
  `batch_no`             varchar(32)     NOT NULL DEFAULT ''                              COMMENT '开通批次号，同一次开通各步骤共用',
  `step_code`            varchar(32)     NOT NULL DEFAULT ''                              COMMENT '步骤编码，如 CREATE_DB/INIT_SCHEMA/INIT_DATA/BIND_PACKAGE',
  `step_name`            varchar(64)     NOT NULL DEFAULT ''                              COMMENT '步骤名称',
  `step_seq`             tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '步骤序号，从1开始',
  `status`               tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '执行状态：0待执行 1执行中 2成功 3失败 4已跳过',
  `message`              varchar(1000)   NOT NULL DEFAULT ''                              COMMENT '执行结果描述/失败原因',
  `cost_ms`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '耗时（毫秒）',
  `started_at`           datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'            COMMENT '开始时间',
  `finished_at`          datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'            COMMENT '结束时间',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→sys_platform_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→sys_platform_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  KEY `idx_tenant_batch` (`tenant_id`,`batch_no`,`step_seq`),
  KEY `idx_tenant_status` (`tenant_id`,`status`),
  KEY `idx_created` (`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='租户开通初始化日志';

-- -------------------------------------------------------------------------------------
-- 8. sys_platform_user 平台管理员
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_platform_user` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `username`             varchar(64)     NOT NULL DEFAULT ''                              COMMENT '登录账号，全局唯一',
  `password_hash`        varchar(255)    NOT NULL DEFAULT ''                              COMMENT '密码哈希（BCrypt）',
  `salt`                 varchar(32)     NOT NULL DEFAULT ''                              COMMENT '密码盐值',
  `real_name`            varchar(64)     NOT NULL DEFAULT ''                              COMMENT '真实姓名',
  `phone`                varchar(20)     NOT NULL DEFAULT ''                              COMMENT '手机号，用于二次验证',
  `email`                varchar(128)    NOT NULL DEFAULT ''                              COMMENT '邮箱',
  `avatar_url`           varchar(500)    NOT NULL DEFAULT ''                              COMMENT '头像地址',
  `dept_name`            varchar(64)     NOT NULL DEFAULT ''                              COMMENT '所属部门名称',
  `user_type`            tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '账号类型：1超级管理员 2运营 3财务 4客服 5销售',
  `is_super`             tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '是否超级管理员：0否 1是',
  `status`               tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '状态：0停用 1启用 2锁定',
  `last_login_at`        datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'            COMMENT '最后登录时间',
  `last_login_ip`        varchar(64)     NOT NULL DEFAULT ''                              COMMENT '最后登录IP',
  `pwd_updated_at`       datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'            COMMENT '密码最后修改时间',
  `login_fail_times`     tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '连续登录失败次数',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→sys_platform_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→sys_platform_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_username` (`username`),
  KEY `idx_phone` (`phone`),
  KEY `idx_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='平台管理员';

-- -------------------------------------------------------------------------------------
-- 9. sys_platform_role 平台角色
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_platform_role` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `role_code`            varchar(32)     NOT NULL DEFAULT ''                              COMMENT '角色编码，全局唯一，如 SUPER_ADMIN/OPERATOR/FINANCE/SERVICE',
  `role_name`            varchar(64)     NOT NULL DEFAULT ''                              COMMENT '角色名称',
  `data_scope`           tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '数据范围：1全部租户 2指定租户 3本部门 4仅本人',
  `is_system`            tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '是否系统内置角色：0否 1是（内置角色不可删除）',
  `sort_no`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '排序号，升序',
  `status`               tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '状态：0停用 1启用',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→sys_platform_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→sys_platform_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_role_code` (`role_code`),
  KEY `idx_status_sort` (`status`,`sort_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='平台角色';

-- -------------------------------------------------------------------------------------
-- 10. sys_platform_permission 平台权限资源
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_platform_permission` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `parent_id`            bigint unsigned NOT NULL DEFAULT 0                               COMMENT '父级权限ID，0=顶级 [FK→sys_platform_permission.id]',
  `perm_code`            varchar(128)    NOT NULL DEFAULT ''                              COMMENT '权限编码，全局唯一，如 sys:tenant:list',
  `perm_name`            varchar(64)     NOT NULL DEFAULT ''                              COMMENT '权限名称',
  `perm_type`            tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '权限类型：1目录 2菜单 3按钮 4接口',
  `path`                 varchar(255)    NOT NULL DEFAULT ''                              COMMENT '前端路由路径',
  `component`            varchar(255)    NOT NULL DEFAULT ''                              COMMENT '前端组件路径',
  `api_path`             varchar(255)    NOT NULL DEFAULT ''                              COMMENT '后端接口路径，perm_type=4 时使用',
  `icon`                 varchar(64)     NOT NULL DEFAULT ''                              COMMENT '菜单图标',
  `sort_no`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '排序号，升序',
  `is_visible`           tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '是否可见：0隐藏 1显示',
  `is_cache`             tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '是否缓存页面：0否 1是',
  `status`               tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '状态：0停用 1启用',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→sys_platform_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→sys_platform_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_perm_code` (`perm_code`),
  KEY `idx_parent_sort` (`parent_id`,`sort_no`),
  KEY `idx_perm_type` (`perm_type`,`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='平台权限资源';

-- -------------------------------------------------------------------------------------
-- 11. sys_platform_role_permission 平台角色权限
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_platform_role_permission` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `role_id`              bigint unsigned NOT NULL DEFAULT 0                               COMMENT '角色ID [FK→sys_platform_role.id]',
  `permission_id`        bigint unsigned NOT NULL DEFAULT 0                               COMMENT '权限ID [FK→sys_platform_permission.id]',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→sys_platform_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→sys_platform_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_role_perm` (`role_id`,`permission_id`),
  KEY `idx_permission` (`permission_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='平台角色权限';

-- -------------------------------------------------------------------------------------
-- 12. sys_platform_user_role 平台用户角色
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_platform_user_role` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `user_id`              bigint unsigned NOT NULL DEFAULT 0                               COMMENT '平台用户ID [FK→sys_platform_user.id]',
  `role_id`              bigint unsigned NOT NULL DEFAULT 0                               COMMENT '角色ID [FK→sys_platform_role.id]',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→sys_platform_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→sys_platform_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_user_role` (`user_id`,`role_id`),
  KEY `idx_role` (`role_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='平台用户角色';

-- -------------------------------------------------------------------------------------
-- 13. sys_dict_type 字典类型
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_dict_type` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `dict_code`            varchar(64)     NOT NULL DEFAULT ''                              COMMENT '字典编码，全局唯一，如 order_type/store_type',
  `dict_name`            varchar(64)     NOT NULL DEFAULT ''                              COMMENT '字典名称',
  `dict_group`           varchar(32)     NOT NULL DEFAULT 'biz'                           COMMENT '字典分组，如 biz业务 sys系统 枚举全局',
  `is_system`            tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '是否系统内置：0否 1是（内置字典不可删除）',
  `is_editable`          tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '是否允许租户维护：0否 1是',
  `status`               tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '状态：0停用 1启用',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→sys_platform_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→sys_platform_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_dict_code` (`dict_code`),
  KEY `idx_status_group` (`status`,`dict_group`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='字典类型';

-- -------------------------------------------------------------------------------------
-- 14. sys_dict_item 字典项
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_dict_item` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `dict_id`              bigint unsigned NOT NULL DEFAULT 0                               COMMENT '字典类型ID [FK→sys_dict_type.id]',
  `dict_code`            varchar(64)     NOT NULL DEFAULT ''                              COMMENT '字典编码（冗余，便于免关联查询）',
  `item_code`            varchar(64)     NOT NULL DEFAULT ''                              COMMENT '字典项编码',
  `item_name`            varchar(128)    NOT NULL DEFAULT ''                              COMMENT '字典项名称',
  `item_value`           varchar(255)    NOT NULL DEFAULT ''                              COMMENT '字典项存储值',
  `item_color`           varchar(16)     NOT NULL DEFAULT ''                              COMMENT '标签颜色，如 #FF6600',
  `sort_no`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '排序号，升序',
  `is_default`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '是否默认项：0否 1是',
  `status`               tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '状态：0停用 1启用',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→sys_platform_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→sys_platform_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_dict_item_code` (`dict_id`,`item_code`),
  KEY `idx_dict_code_sort` (`dict_code`,`status`,`sort_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='字典项';

-- -------------------------------------------------------------------------------------
-- 15. sys_region 行政区划
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_region` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `region_code`          varchar(12)     NOT NULL DEFAULT ''                              COMMENT '行政区划编码，全局唯一，如 330106',
  `region_name`          varchar(64)     NOT NULL DEFAULT ''                              COMMENT '行政区划名称',
  `parent_code`          varchar(12)     NOT NULL DEFAULT ''                              COMMENT '父级行政区划编码，顶级为空 [FK→sys_region.region_code]',
  `level`                tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '层级：1省 2市 3区县 4街道乡镇',
  `full_name`            varchar(255)    NOT NULL DEFAULT ''                              COMMENT '全称路径，如 浙江省/杭州市/西湖区',
  `short_name`           varchar(64)     NOT NULL DEFAULT ''                              COMMENT '简称',
  `lng`                  decimal(10,6)   NOT NULL DEFAULT 0.000000                        COMMENT '中心点经度',
  `lat`                  decimal(10,6)   NOT NULL DEFAULT 0.000000                        COMMENT '中心点纬度',
  `is_hot`               tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '是否热门城市：0否 1是',
  `sort_no`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '排序号，升序',
  `status`               tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '状态：0停用 1启用',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→sys_platform_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→sys_platform_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_region_code` (`region_code`),
  KEY `idx_parent` (`parent_code`,`sort_no`),
  KEY `idx_level_status` (`level`,`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='行政区划';

-- -------------------------------------------------------------------------------------
-- 16. sys_file 文件附件（租户级）
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_file` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `tenant_id`            bigint unsigned NOT NULL DEFAULT 0                               COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`             bigint unsigned NOT NULL DEFAULT 0                               COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `biz_type`             varchar(32)     NOT NULL DEFAULT ''                              COMMENT '业务类型：store_logo/store_license/dish_image/import_file/export_file',
  `biz_id`               bigint unsigned NOT NULL DEFAULT 0                               COMMENT '业务主键ID，与 biz_type 组合定位',
  `file_name`            varchar(255)    NOT NULL DEFAULT ''                              COMMENT '原始文件名',
  `file_ext`             varchar(16)     NOT NULL DEFAULT ''                              COMMENT '文件扩展名，如 jpg/png/xlsx',
  `file_url`             varchar(500)    NOT NULL DEFAULT ''                              COMMENT '文件访问地址',
  `file_size`            bigint unsigned NOT NULL DEFAULT 0                               COMMENT '文件大小（字节）',
  `mime_type`            varchar(128)    NOT NULL DEFAULT ''                              COMMENT '文件MIME类型',
  `file_md5`             varchar(64)     NOT NULL DEFAULT ''                              COMMENT '文件MD5，用于秒传去重',
  `storage_type`         tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '存储类型：1本地磁盘 2阿里云OSS 3腾讯云COS 4七牛 9其他',
  `bucket_name`          varchar(128)    NOT NULL DEFAULT ''                              COMMENT '存储桶/目录名',
  `sort_no`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '排序号，升序',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_t_biz` (`tenant_id`,`biz_type`,`biz_id`),
  KEY `idx_t_md5` (`tenant_id`,`file_md5`),
  KEY `idx_t_created` (`tenant_id`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='文件附件';

-- -------------------------------------------------------------------------------------
-- 17. sys_export_task 导出任务（租户级）
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_export_task` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `tenant_id`            bigint unsigned NOT NULL DEFAULT 0                               COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`             bigint unsigned NOT NULL DEFAULT 0                               COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `task_no`              varchar(32)     NOT NULL DEFAULT ''                              COMMENT '导出任务号，租户内唯一',
  `biz_type`             varchar(32)     NOT NULL DEFAULT ''                              COMMENT '导出业务类型：order/dish/stock/member/fin_report',
  `param_json`           json            DEFAULT NULL                                     COMMENT '导出查询条件JSON快照',
  `file_id`              bigint unsigned NOT NULL DEFAULT 0                               COMMENT '导出结果文件ID [FK→sys_file.id]',
  `file_name`            varchar(255)    NOT NULL DEFAULT ''                              COMMENT '导出文件名',
  `row_count`            int unsigned    NOT NULL DEFAULT 0                               COMMENT '导出行数',
  `status`               tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '任务状态：0待处理 1处理中 2成功 3失败 4已取消',
  `error_msg`            varchar(1000)   NOT NULL DEFAULT ''                              COMMENT '失败原因',
  `started_at`           datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'            COMMENT '开始处理时间',
  `finished_at`          datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'            COMMENT '完成时间',
  `expire_at`            datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'            COMMENT '文件过期时间，过期后可清理',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_task_no` (`tenant_id`,`task_no`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_t_status` (`tenant_id`,`status`,`created_at`),
  KEY `idx_t_file` (`tenant_id`,`file_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='导出任务';

-- -------------------------------------------------------------------------------------
-- 18. sys_import_task 导入任务（租户级）
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_import_task` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `tenant_id`            bigint unsigned NOT NULL DEFAULT 0                               COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`             bigint unsigned NOT NULL DEFAULT 0                               COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `task_no`              varchar(32)     NOT NULL DEFAULT ''                              COMMENT '导入任务号，租户内唯一',
  `biz_type`             varchar(32)     NOT NULL DEFAULT ''                              COMMENT '导入业务类型：dish/material/member/supplier',
  `file_id`              bigint unsigned NOT NULL DEFAULT 0                               COMMENT '导入源文件ID [FK→sys_file.id]',
  `file_name`            varchar(255)    NOT NULL DEFAULT ''                              COMMENT '导入源文件名',
  `total_rows`           int unsigned    NOT NULL DEFAULT 0                               COMMENT '总行数',
  `success_rows`         int unsigned    NOT NULL DEFAULT 0                               COMMENT '成功行数',
  `fail_rows`            int unsigned    NOT NULL DEFAULT 0                               COMMENT '失败行数',
  `fail_json`            json            DEFAULT NULL                                     COMMENT '失败行明细JSON，含行号与错误原因',
  `status`               tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '任务状态：0待处理 1处理中 2全部成功 3部分成功 4全部失败 5已取消',
  `error_msg`            varchar(1000)   NOT NULL DEFAULT ''                              COMMENT '失败原因',
  `started_at`           datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'            COMMENT '开始处理时间',
  `finished_at`          datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'            COMMENT '完成时间',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_task_no` (`tenant_id`,`task_no`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_t_status` (`tenant_id`,`status`,`created_at`),
  KEY `idx_t_file` (`tenant_id`,`file_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='导入任务';

-- -------------------------------------------------------------------------------------
-- 19. sys_data_clean_task 数据清理任务（租户级）
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_data_clean_task` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `tenant_id`            bigint unsigned NOT NULL DEFAULT 0                               COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`             bigint unsigned NOT NULL DEFAULT 0                               COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `task_name`            varchar(64)     NOT NULL DEFAULT ''                              COMMENT '任务名称',
  `biz_type`             varchar(32)     NOT NULL DEFAULT ''                              COMMENT '清理业务类型：oper_log/order_log/o2o_sync_log/export_file',
  `keep_months`          tinyint unsigned NOT NULL DEFAULT 12                             COMMENT '保留月数，超过则清理',
  `cron_expr`            varchar(64)     NOT NULL DEFAULT ''                              COMMENT '调度表达式，如 0 30 3 * * ?',
  `batch_size`           int unsigned    NOT NULL DEFAULT 1000                            COMMENT '单批清理条数',
  `last_run_at`          datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'            COMMENT '上次执行时间',
  `last_clean_rows`      int unsigned    NOT NULL DEFAULT 0                               COMMENT '上次清理行数',
  `next_run_at`          datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'            COMMENT '下次执行时间',
  `run_result`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '上次执行结果：0未执行 1成功 2失败',
  `status`               tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '状态：0停用 1启用',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_t_status` (`tenant_id`,`status`,`next_run_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='数据清理任务';

-- -------------------------------------------------------------------------------------
-- 20. sys_notice 平台公告
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_notice` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `title`                varchar(128)    NOT NULL DEFAULT ''                              COMMENT '公告标题',
  `content`              text            NOT NULL                                         COMMENT '公告正文（支持富文本HTML）',
  `notice_type`          tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '公告类型：1系统公告 2版本更新 3维护通知 4运营活动 5紧急通知',
  `target_type`          tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '投放范围：1全部租户 2指定租户',
  `target_tenant_ids`    varchar(1000)   NOT NULL DEFAULT ''                              COMMENT '指定租户ID列表，逗号分隔，target_type=2 时有值',
  `is_top`               tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '是否置顶：0否 1是',
  `status`               tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '状态：0草稿 1已发布 2已下线',
  `publish_at`           datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'            COMMENT '发布时间',
  `expire_at`            datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'            COMMENT '失效时间，1970-01-01 表示长期有效',
  `read_qty`             int unsigned    NOT NULL DEFAULT 0                               COMMENT '已读租户数',
  `publisher_id`         bigint unsigned NOT NULL DEFAULT 0                               COMMENT '发布人ID [FK→sys_platform_user.id]',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→sys_platform_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→sys_platform_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  KEY `idx_status_publish` (`status`,`is_top`,`publish_at`),
  KEY `idx_notice_type` (`notice_type`,`status`),
  KEY `idx_publisher` (`publisher_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='平台公告';

-- -------------------------------------------------------------------------------------
-- 21. sys_alert 告警事件（租户级）
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_alert` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `tenant_id`            bigint unsigned NOT NULL DEFAULT 0                               COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`             bigint unsigned NOT NULL DEFAULT 0                               COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `alert_type`           tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '告警类型：1门店未营业 2设备离线 3大额退款 4库存低 5对账差异',
  `alert_title`          varchar(128)    NOT NULL DEFAULT ''                              COMMENT '告警标题',
  `level`                tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '告警级别：1提示 2警告 3严重',
  `biz_type`             varchar(32)     NOT NULL DEFAULT ''                              COMMENT '关联业务类型：store/dev_device/ord_order/inv_stock/fin_reconcile_bill',
  `biz_id`               bigint unsigned NOT NULL DEFAULT 0                               COMMENT '关联业务主键ID',
  `content`              varchar(1000)   NOT NULL DEFAULT ''                              COMMENT '告警内容',
  `alert_at`             datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'            COMMENT '告警发生时间',
  `status`               tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '处理状态：0未处理 1已处理 2已忽略',
  `handled_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '处理人用户ID [FK→emp_user.id]',
  `handled_at`           datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'            COMMENT '处理时间',
  `handle_remark`        varchar(500)    NOT NULL DEFAULT ''                              COMMENT '处理说明',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_t_status` (`tenant_id`,`status`,`level`,`alert_at`),
  KEY `idx_t_biz` (`tenant_id`,`biz_type`,`biz_id`),
  KEY `idx_t_handled` (`tenant_id`,`handled_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='告警事件';

-- -------------------------------------------------------------------------------------
-- 22. sys_todo 待办消息（租户级）
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_todo` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `tenant_id`            bigint unsigned NOT NULL DEFAULT 0                               COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`             bigint unsigned NOT NULL DEFAULT 0                               COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `todo_type`            tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '待办类型：1订单异常 2退款审核 3库存预警 4证照到期 5对账差异 6日报未读 9其他',
  `title`                varchar(128)    NOT NULL DEFAULT ''                              COMMENT '待办标题',
  `content`              varchar(1000)   NOT NULL DEFAULT ''                              COMMENT '待办内容',
  `biz_type`             varchar(32)     NOT NULL DEFAULT ''                              COMMENT '关联业务类型：ord_order/fin_credit_bill/inv_stock/org_store_license',
  `biz_id`               bigint unsigned NOT NULL DEFAULT 0                               COMMENT '关联业务主键ID',
  `receiver_id`          bigint unsigned NOT NULL DEFAULT 0                               COMMENT '接收人用户ID [FK→emp_user.id]',
  `receiver_role_id`     bigint unsigned NOT NULL DEFAULT 0                               COMMENT '接收角色ID [FK→emp_role.id]',
  `level`                tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '紧急程度：1普通 2重要 3紧急',
  `status`               tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '处理状态：0待处理 1已完成 2已忽略',
  `due_at`               datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'            COMMENT '截止时间，1970-01-01 表示无截止',
  `read_at`              datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'            COMMENT '阅读时间',
  `done_at`              datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'            COMMENT '完成时间',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_t_receiver` (`tenant_id`,`receiver_id`,`status`,`created_at`),
  KEY `idx_t_biz` (`tenant_id`,`biz_type`,`biz_id`),
  KEY `idx_t_receiver_role` (`tenant_id`,`receiver_role_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='待办消息';

-- -------------------------------------------------------------------------------------
-- 23. sys_feedback 意见反馈（门店级）
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `sys_feedback` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `tenant_id`            bigint unsigned NOT NULL DEFAULT 0                               COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`             bigint unsigned NOT NULL DEFAULT 0                               COMMENT '门店ID [FK→org_store.id]',
  `feedback_no`          varchar(32)     NOT NULL DEFAULT ''                              COMMENT '反馈单号，租户内唯一',
  `order_id`             bigint unsigned NOT NULL DEFAULT 0                               COMMENT '关联订单ID，0=无关联 [FK→ord_order.id]',
  `order_no`             varchar(32)     NOT NULL DEFAULT ''                              COMMENT '关联订单号（冗余）',
  `member_id`            bigint unsigned NOT NULL DEFAULT 0                               COMMENT '反馈会员ID，0=非会员 [FK→mbr_info.id]',
  `feedback_type`        tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '反馈类型：1菜品质量 2服务态度 3环境卫生 4等待时长 5收银结算 6设备故障 9其他',
  `content`              varchar(1000)   NOT NULL DEFAULT ''                              COMMENT '反馈内容',
  `images`               varchar(2000)   NOT NULL DEFAULT ''                              COMMENT '图片地址列表，逗号分隔，最多9张',
  `contact`              varchar(64)     NOT NULL DEFAULT ''                              COMMENT '联系方式（手机号/微信）',
  `source_type`          tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '反馈来源：1扫码反馈 2小程序 3收银机 4电话回访',
  `status`               tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '处理状态：0待处理 1处理中 2已回复 3已关闭',
  `reply_content`        varchar(1000)   NOT NULL DEFAULT ''                              COMMENT '回复内容',
  `reply_by`             bigint unsigned NOT NULL DEFAULT 0                               COMMENT '回复人用户ID [FK→emp_user.id]',
  `reply_at`             datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'            COMMENT '回复时间',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_feedback_no` (`tenant_id`,`feedback_no`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_t_status` (`tenant_id`,`status`,`created_at`),
  KEY `idx_t_order` (`tenant_id`,`order_id`),
  KEY `idx_t_member` (`tenant_id`,`member_id`),
  KEY `idx_t_reply` (`tenant_id`,`reply_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='意见反馈';

-- =====================================================================================
-- 10-sys.sql 结束：共 23 张表
-- =====================================================================================
