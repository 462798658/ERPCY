-- =====================================================================
-- 文件：14-dish.sql
-- 用途：连锁餐饮 SaaS 收银后台 —— 菜品域（dish_）数据库 DDL 脚本
-- 域  ：菜品（分类、单位、规格、做法、财务分类、菜品SPU/SKU、门店配置、价格变更、
--        套餐、角标、一菜多吃、提成、必点、敏感操作日志、销售渠道）
-- 表数量：22
-- 依赖：sys_tenant(id)、org_store(id)、emp_user(id)，仅以注释标注关系，不建物理外键
-- 规范：遵循《00-设计规范与表清单.md》§2 命名规范、§3 公共字段、§4 数据类型、
--       §5 外键策略（[FK→表.列] 注释 + 必建索引，不声明物理外键）、§6 全局枚举、§7.5 表清单
-- 环境：MySQL 8.0.32+ / InnoDB / utf8mb4 / utf8mb4_0900_ai_ci / ROW_FORMAT=DYNAMIC
-- 生成日期：2026-12-12
-- 说明：本脚本只含建表语句，不含 INSERT 数据、不含物理外键约束
-- =====================================================================

SET NAMES utf8mb4;

-- ---------------------------------------------------------------------
-- 1. dish_category 菜品分类
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `dish_category` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部统一定义 [FK→org_store.id]',
  `category_no`         varchar(32)     NOT NULL DEFAULT ''     COMMENT '分类编码，租户/门店内唯一',
  `category_name`       varchar(64)     NOT NULL DEFAULT ''     COMMENT '分类名称',
  `parent_id`           bigint unsigned NOT NULL DEFAULT 0      COMMENT '父分类ID，0=顶级分类 [FK→dish_category.id]',
  `level`               tinyint unsigned NOT NULL DEFAULT 1     COMMENT '分类层级：1一级 2二级 3三级',
  `image_url`           varchar(255)    NOT NULL DEFAULT ''     COMMENT '分类图片URL',
  `sort_no`             int unsigned    NOT NULL DEFAULT 0      COMMENT '排序号，越小越靠前',
  `is_show_app`         tinyint unsigned NOT NULL DEFAULT 1     COMMENT '点餐端是否展示：0否 1是',
  `status`              tinyint unsigned NOT NULL DEFAULT 1     COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0     COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_category_no` (`tenant_id`,`store_id`,`category_no`),
  KEY `idx_parent` (`tenant_id`,`parent_id`,`sort_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='菜品分类';

-- ---------------------------------------------------------------------
-- 2. dish_unit 单位
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `dish_unit` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部统一定义 [FK→org_store.id]',
  `unit_code`           varchar(32)     NOT NULL DEFAULT ''     COMMENT '单位编码，如 FEN、G、ML',
  `unit_name`           varchar(64)     NOT NULL DEFAULT ''     COMMENT '单位名称，如 份、斤、毫升',
  `unit_type`           tinyint unsigned NOT NULL DEFAULT 1     COMMENT '单位类型：1计数 2重量 3容量',
  `is_decimal`          tinyint unsigned NOT NULL DEFAULT 0     COMMENT '是否允许小数：0否 1是（重量/容量单位）',
  `sort_no`             int unsigned    NOT NULL DEFAULT 0      COMMENT '排序号，越小越靠前',
  `status`              tinyint unsigned NOT NULL DEFAULT 1     COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0     COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_unit_code` (`tenant_id`,`unit_code`),
  KEY `idx_unit_type` (`tenant_id`,`unit_type`,`sort_no`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='单位';

-- ---------------------------------------------------------------------
-- 3. dish_spec_group 规格组
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `dish_spec_group` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部统一定义 [FK→org_store.id]',
  `group_name`          varchar(64)     NOT NULL DEFAULT ''     COMMENT '规格组名称，如 份量、杯型',
  `is_multiple`         tinyint unsigned NOT NULL DEFAULT 0     COMMENT '是否多选：0单选 1多选',
  `sort_no`             int unsigned    NOT NULL DEFAULT 0      COMMENT '排序号，越小越靠前',
  `status`              tinyint unsigned NOT NULL DEFAULT 1     COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0     COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_spec_group_name` (`tenant_id`,`group_name`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='规格组';

-- ---------------------------------------------------------------------
-- 4. dish_spec_item 规格项
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `dish_spec_item` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部统一定义 [FK→org_store.id]',
  `group_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '规格组ID [FK→dish_spec_group.id]',
  `item_name`           varchar(64)     NOT NULL DEFAULT ''     COMMENT '规格项名称，如 大份、中杯',
  `price_diff`          decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '与菜品基准价的差价（元），可为负数表示减价',
  `sort_no`             int unsigned    NOT NULL DEFAULT 0      COMMENT '排序号，越小越靠前',
  `is_default`          tinyint unsigned NOT NULL DEFAULT 0     COMMENT '是否默认选中：0否 1是',
  `status`              tinyint unsigned NOT NULL DEFAULT 1     COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0     COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_spec_item` (`tenant_id`,`group_id`,`item_name`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='规格项';

-- ---------------------------------------------------------------------
-- 5. dish_flavor_group 做法组
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `dish_flavor_group` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部统一定义 [FK→org_store.id]',
  `group_name`          varchar(64)     NOT NULL DEFAULT ''     COMMENT '做法组名称，如 辣度、忌口、加料',
  `is_required`         tinyint unsigned NOT NULL DEFAULT 0     COMMENT '是否必选：0否 1是',
  `is_multiple`         tinyint unsigned NOT NULL DEFAULT 0     COMMENT '是否多选：0单选 1多选',
  `max_select`          tinyint unsigned NOT NULL DEFAULT 0     COMMENT '最多可选数量，0=不限',
  `sort_no`             int unsigned    NOT NULL DEFAULT 0      COMMENT '排序号，越小越靠前',
  `status`              tinyint unsigned NOT NULL DEFAULT 1     COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0     COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_flavor_group_name` (`tenant_id`,`group_name`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='做法组';

-- ---------------------------------------------------------------------
-- 6. dish_flavor_item 做法项
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `dish_flavor_item` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部统一定义 [FK→org_store.id]',
  `group_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '做法组ID [FK→dish_flavor_group.id]',
  `item_name`           varchar(64)     NOT NULL DEFAULT ''     COMMENT '做法项名称，如 微辣、不要葱',
  `price_diff`          decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '做法加价（元），可为负数表示减价',
  `make_time_add`       int unsigned    NOT NULL DEFAULT 0      COMMENT '加制作时长（秒），用于 KDS 预估出品时间累加',
  `sort_no`             int unsigned    NOT NULL DEFAULT 0      COMMENT '排序号，越小越靠前',
  `is_default`          tinyint unsigned NOT NULL DEFAULT 0     COMMENT '是否默认选中：0否 1是',
  `status`              tinyint unsigned NOT NULL DEFAULT 1     COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0     COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_flavor_item` (`tenant_id`,`group_id`,`item_name`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='做法项';

-- ---------------------------------------------------------------------
-- 7. dish_finance_category 财务分类
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `dish_finance_category` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部统一定义 [FK→org_store.id]',
  `finance_code`        varchar(32)     NOT NULL DEFAULT ''     COMMENT '财务分类编码，如 FOOD、DRINK',
  `finance_name`        varchar(64)     NOT NULL DEFAULT ''     COMMENT '财务分类名称，如 菜品收入、酒水收入',
  `tax_rate`            decimal(9,6)    NOT NULL DEFAULT 0.000000 COMMENT '税率，0.060000=6%',
  `sort_no`             int unsigned    NOT NULL DEFAULT 0      COMMENT '排序号，越小越靠前',
  `status`              tinyint unsigned NOT NULL DEFAULT 1     COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0     COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_finance_code` (`tenant_id`,`finance_code`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='财务分类';

-- ---------------------------------------------------------------------
-- 8. dish_info 菜品（SPU）
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `dish_info` (
  `id`                    bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`             bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`              bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部菜品；owner_type=2 时为所属门店 [FK→org_store.id]',
  `dish_no`               varchar(32)     NOT NULL DEFAULT ''     COMMENT '菜品编码，租户内唯一，如 DD20261212001000001',
  `dish_name`             varchar(128)    NOT NULL DEFAULT ''     COMMENT '菜品名称',
  `category_id`           bigint unsigned NOT NULL DEFAULT 0      COMMENT '菜品分类ID [FK→dish_category.id]',
  `finance_category_id`   bigint unsigned NOT NULL DEFAULT 0      COMMENT '财务分类ID [FK→dish_finance_category.id]',
  `unit_id`               bigint unsigned NOT NULL DEFAULT 0      COMMENT '计量单位ID [FK→dish_unit.id]',
  `owner_type`            tinyint unsigned NOT NULL DEFAULT 1     COMMENT '归属类型：1总部统一 2门店独立',
  `source_dish_id`        bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店菜品关联的总部来源菜品ID，0=无 [FK→dish_info.id]',
  `dish_type`             tinyint unsigned NOT NULL DEFAULT 1     COMMENT '菜品类型：1普通 2套餐 3称重 4自助餐',
  `price_mode`            tinyint unsigned NOT NULL DEFAULT 1     COMMENT '定价模式：1统一价（总部定价，门店不可改） 2门店定价（门店可覆盖）',
  `sale_price`            decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '销售价（元），称重菜为单价',
  `member_price`          decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '会员价（元），0=不设会员价',
  `cost_price`            decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '成本价（元），由成本核算或 BOM 回写',
  `package_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '套餐ID，dish_type=2 时有效 [FK→dish_package.id]',
  `image_url`             varchar(255)    NOT NULL DEFAULT ''     COMMENT '菜品主图URL',
  `description`           varchar(512)    NOT NULL DEFAULT ''     COMMENT '菜品描述/卖点',
  `is_weigh`              tinyint unsigned NOT NULL DEFAULT 0     COMMENT '是否称重菜：0否 1是（下单按实际重量计价）',
  `is_sell_out`           tinyint unsigned NOT NULL DEFAULT 0     COMMENT '总部级是否售罄：0否 1是（门店级售罄见 dish_store_config.is_sold_out）',
  `is_allow_discount`     tinyint unsigned NOT NULL DEFAULT 1     COMMENT '是否允许参与折扣/优惠：0否 1是',
  `sale_time_json`        json            DEFAULT NULL            COMMENT '总部可售时段JSON，如 [{"start":"10:00","end":"14:00","week_days":[1,2]}]，NULL=全时段',
  `sort_no`               int unsigned    NOT NULL DEFAULT 0      COMMENT '排序号，越小越靠前',
  `status`                tinyint unsigned NOT NULL DEFAULT 1     COMMENT '状态：0停用 1启用',
  `audit_status`          tinyint unsigned NOT NULL DEFAULT 0     COMMENT '审核状态：0草稿 1待审核 2已审核 3已驳回 4已作废',
  `remark`                varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`            datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`            datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`            tinyint unsigned NOT NULL DEFAULT 0     COMMENT '删除标记：0否 1是',
  `version`               int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_dish_no` (`tenant_id`,`dish_no`),
  KEY `idx_category` (`tenant_id`,`store_id`,`category_id`,`status`,`sort_no`),
  KEY `idx_finance_category` (`tenant_id`,`finance_category_id`,`status`),
  KEY `idx_unit` (`tenant_id`,`unit_id`),
  KEY `idx_source_dish` (`tenant_id`,`source_dish_id`),
  KEY `idx_package` (`tenant_id`,`package_id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='菜品（SPU）';

-- ---------------------------------------------------------------------
-- 9. dish_sku 菜品规格（SKU）
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `dish_sku` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部统一定义 [FK→org_store.id]',
  `dish_id`             bigint unsigned NOT NULL DEFAULT 0      COMMENT '菜品ID [FK→dish_info.id]',
  `sku_code`            varchar(32)     NOT NULL DEFAULT ''     COMMENT '规格编码（SKU），租户内唯一',
  `spec_json`           json            DEFAULT NULL            COMMENT '规格组合JSON，如 [{"group_id":1,"item_id":2}]，NULL=无规格',
  `spec_text`           varchar(255)    NOT NULL DEFAULT ''     COMMENT '规格展示文本，如 大份/微辣',
  `sale_price`          decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '销售价（元），已含规格差价',
  `member_price`        decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '会员价（元），0=不设会员价',
  `cost_price`          decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '成本价（元）',
  `barcode`             varchar(64)     NOT NULL DEFAULT ''     COMMENT '条形码，空=未设置',
  `status`              tinyint unsigned NOT NULL DEFAULT 1     COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0     COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_sku_code` (`tenant_id`,`sku_code`),
  KEY `idx_dish` (`tenant_id`,`dish_id`,`status`),
  KEY `idx_barcode` (`tenant_id`,`barcode`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='菜品规格（SKU）';

-- ---------------------------------------------------------------------
-- 10. dish_store_config 门店菜品配置
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `dish_store_config` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部兜底配置 [FK→org_store.id]',
  `dish_id`             bigint unsigned NOT NULL DEFAULT 0      COMMENT '菜品ID [FK→dish_info.id]',
  `sku_id`              bigint unsigned NOT NULL DEFAULT 0      COMMENT '菜品规格ID，0=整个菜品维度（无规格） [FK→dish_sku.id]',
  `sale_price`          decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '门店销售价（元），price_mode=2 时生效',
  `member_price`        decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '门店会员价（元），0=沿用总部',
  `is_on_sale`          tinyint unsigned NOT NULL DEFAULT 1     COMMENT '是否上架：0下架 1上架',
  `is_sold_out`         tinyint unsigned NOT NULL DEFAULT 0     COMMENT '是否售罄：0否 1是',
  `stock_qty`           decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '可售库存数量（称重菜支持小数），-1=不限量',
  `daily_limit_qty`     decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '每日限量数量，0=不限',
  `sale_time_json`      json            DEFAULT NULL            COMMENT '门店可售时段覆盖JSON，NULL=沿用总部配置',
  `sort_no`             int unsigned    NOT NULL DEFAULT 0      COMMENT '门店内排序号，越小越靠前',
  `version_no`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '配置版本号，总部下发时自增，门店上报携带用于冲突检测',
  `status`              tinyint unsigned NOT NULL DEFAULT 1     COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0     COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_store_dish` (`tenant_id`,`store_id`,`dish_id`,`sku_id`),
  KEY `idx_dish` (`tenant_id`,`dish_id`,`status`),
  KEY `idx_sku` (`tenant_id`,`sku_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='门店菜品配置';

-- ---------------------------------------------------------------------
-- 11. dish_price_log 菜品价格变更记录
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `dish_price_log` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部调价 [FK→org_store.id]',
  `dish_id`             bigint unsigned NOT NULL DEFAULT 0      COMMENT '菜品ID [FK→dish_info.id]',
  `sku_id`              bigint unsigned NOT NULL DEFAULT 0      COMMENT '菜品规格ID，0=菜品维度 [FK→dish_sku.id]',
  `price_type`          tinyint unsigned NOT NULL DEFAULT 1     COMMENT '价格类型：1销售价 2会员价 3成本价 4套餐价',
  `old_price`           decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '变更前价格（元）',
  `new_price`           decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '变更后价格（元）',
  `change_reason`       varchar(255)    NOT NULL DEFAULT ''     COMMENT '变更原因',
  `source_type`         tinyint unsigned NOT NULL DEFAULT 2     COMMENT '变更来源：1总部下发 2门店修改 3批量导入 4成本核算回写',
  `operator_id`         bigint unsigned NOT NULL DEFAULT 0      COMMENT '操作人用户ID [FK→emp_user.id]',
  `changed_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '价格变更生效时间',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '记录创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_dish` (`tenant_id`,`store_id`,`dish_id`,`changed_at`),
  KEY `idx_sku` (`tenant_id`,`sku_id`,`changed_at`),
  KEY `idx_operator` (`tenant_id`,`operator_id`,`changed_at`),
  KEY `idx_time` (`tenant_id`,`store_id`,`changed_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='菜品价格变更记录';

-- ---------------------------------------------------------------------
-- 12. dish_package 套餐
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `dish_package` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部统一定义 [FK→org_store.id]',
  `package_no`          varchar(32)     NOT NULL DEFAULT ''     COMMENT '套餐编码，租户内唯一',
  `package_name`        varchar(128)    NOT NULL DEFAULT ''     COMMENT '套餐名称',
  `package_type`        tinyint unsigned NOT NULL DEFAULT 1     COMMENT '套餐类型：1固定套餐 2可选套餐',
  `sale_price`          decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '套餐销售价（元）',
  `original_price`      decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '套餐原价/划线价（元）',
  `cost_price`          decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '套餐成本价（元），由明细成本汇总',
  `image_url`           varchar(255)    NOT NULL DEFAULT ''     COMMENT '套餐图片URL',
  `description`         varchar(512)    NOT NULL DEFAULT ''     COMMENT '套餐描述',
  `valid_from`          date            NOT NULL DEFAULT '1970-01-01' COMMENT '有效期开始日期，默认1970-01-01=不限',
  `valid_to`            date            NOT NULL DEFAULT '2099-12-31' COMMENT '有效期结束日期，默认2099-12-31=不限',
  `sort_no`             int unsigned    NOT NULL DEFAULT 0      COMMENT '排序号，越小越靠前',
  `status`              tinyint unsigned NOT NULL DEFAULT 1     COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0     COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_package_no` (`tenant_id`,`package_no`),
  KEY `idx_status` (`tenant_id`,`status`,`sort_no`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='套餐';

-- ---------------------------------------------------------------------
-- 13. dish_package_group 套餐分组
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `dish_package_group` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部统一定义 [FK→org_store.id]',
  `package_id`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '套餐ID [FK→dish_package.id]',
  `group_name`          varchar(64)     NOT NULL DEFAULT ''     COMMENT '分组名称，如 主食任选1、饮品任选2',
  `select_min`          tinyint unsigned NOT NULL DEFAULT 0     COMMENT '分组最少选择数量，固定套餐为0',
  `select_max`          tinyint unsigned NOT NULL DEFAULT 0     COMMENT '分组最多选择数量，0=不限',
  `sort_no`             int unsigned    NOT NULL DEFAULT 0      COMMENT '排序号，越小越靠前',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_pkg_group` (`tenant_id`,`store_id`,`package_id`,`group_name`),
  KEY `idx_package` (`tenant_id`,`package_id`,`sort_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='套餐分组';

-- ---------------------------------------------------------------------
-- 14. dish_package_item 套餐明细
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `dish_package_item` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部统一定义 [FK→org_store.id]',
  `package_id`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '套餐ID [FK→dish_package.id]',
  `group_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '套餐分组ID，0=固定套餐明细（无分组） [FK→dish_package_group.id]',
  `dish_id`             bigint unsigned NOT NULL DEFAULT 0      COMMENT '菜品ID [FK→dish_info.id]',
  `sku_id`              bigint unsigned NOT NULL DEFAULT 0      COMMENT '菜品规格ID，0=不指定规格 [FK→dish_sku.id]',
  `qty`                 decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '包含数量',
  `price_diff`          decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '明细加价（元），可选分组升级时加价',
  `is_default`          tinyint unsigned NOT NULL DEFAULT 0     COMMENT '是否默认选中：0否 1是',
  `sort_no`             int unsigned    NOT NULL DEFAULT 0      COMMENT '排序号，越小越靠前',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_pkg_item` (`tenant_id`,`store_id`,`package_id`,`group_id`,`dish_id`,`sku_id`),
  KEY `idx_dish` (`tenant_id`,`dish_id`),
  KEY `idx_sku` (`tenant_id`,`sku_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='套餐明细';

-- ---------------------------------------------------------------------
-- 15. dish_tag 菜品角标
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `dish_tag` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部统一定义 [FK→org_store.id]',
  `tag_name`            varchar(64)     NOT NULL DEFAULT ''     COMMENT '角标名称，如 招牌、新品',
  `tag_color`           varchar(16)     NOT NULL DEFAULT ''     COMMENT '角标颜色（十六进制），如 #FF4D4F',
  `tag_icon`            varchar(255)    NOT NULL DEFAULT ''     COMMENT '角标图标URL',
  `tag_type`            tinyint unsigned NOT NULL DEFAULT 9     COMMENT '角标类型：1推荐 2新品 3招牌 4优惠 9自定义',
  `sort_no`             int unsigned    NOT NULL DEFAULT 0      COMMENT '排序号，越小越靠前',
  `status`              tinyint unsigned NOT NULL DEFAULT 1     COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0     COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tag_name` (`tenant_id`,`tag_name`),
  KEY `idx_tag_type` (`tenant_id`,`tag_type`,`sort_no`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='菜品角标';

-- ---------------------------------------------------------------------
-- 16. dish_tag_rel 菜品角标关联
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `dish_tag_rel` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部全域生效 [FK→org_store.id]',
  `dish_id`             bigint unsigned NOT NULL DEFAULT 0      COMMENT '菜品ID [FK→dish_info.id]',
  `tag_id`              bigint unsigned NOT NULL DEFAULT 0      COMMENT '角标ID [FK→dish_tag.id]',
  `start_at`            datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '生效开始时间，默认立即生效',
  `end_at`              datetime        NOT NULL DEFAULT '2099-12-31 23:59:59' COMMENT '生效结束时间，默认长期有效',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_dish_tag` (`tenant_id`,`store_id`,`dish_id`,`tag_id`),
  KEY `idx_tag` (`tenant_id`,`tag_id`,`start_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='菜品角标关联';

-- ---------------------------------------------------------------------
-- 17. dish_multi_eat 一菜多吃方案
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `dish_multi_eat` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部统一定义 [FK→org_store.id]',
  `dish_id`             bigint unsigned NOT NULL DEFAULT 0      COMMENT '菜品ID [FK→dish_info.id]',
  `plan_name`           varchar(64)     NOT NULL DEFAULT ''     COMMENT '方案名称，如 一鱼两吃',
  `plan_price`          decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '方案整体价格（元），0=按菜品原价',
  `is_default`          tinyint unsigned NOT NULL DEFAULT 0     COMMENT '是否默认方案：0否 1是',
  `status`              tinyint unsigned NOT NULL DEFAULT 1     COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0     COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_multi_eat_plan` (`tenant_id`,`store_id`,`dish_id`,`plan_name`),
  KEY `idx_dish` (`tenant_id`,`dish_id`,`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='一菜多吃方案';

-- ---------------------------------------------------------------------
-- 18. dish_multi_eat_item 一菜多吃明细
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `dish_multi_eat_item` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部统一定义 [FK→org_store.id]',
  `plan_id`             bigint unsigned NOT NULL DEFAULT 0      COMMENT '一菜多吃方案ID [FK→dish_multi_eat.id]',
  `eat_name`            varchar(64)     NOT NULL DEFAULT ''     COMMENT '吃法名称，如 剁椒鱼头、鱼头汤',
  `flavor_group_id`     bigint unsigned NOT NULL DEFAULT 0      COMMENT '关联做法组ID，0=不绑定做法 [FK→dish_flavor_group.id]',
  `price_diff`          decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '吃法加价（元）',
  `sort_no`             int unsigned    NOT NULL DEFAULT 0      COMMENT '排序号，越小越靠前',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  KEY `idx_plan` (`tenant_id`,`store_id`,`plan_id`,`sort_no`),
  KEY `idx_flavor_group` (`tenant_id`,`flavor_group_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='一菜多吃明细';

-- ---------------------------------------------------------------------
-- 19. dish_commission_rule 菜品提成规则
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `dish_commission_rule` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部统一规则 [FK→org_store.id]',
  `dish_id`             bigint unsigned NOT NULL DEFAULT 0      COMMENT '菜品ID，0=不限定菜品 [FK→dish_info.id]',
  `category_id`         bigint unsigned NOT NULL DEFAULT 0      COMMENT '菜品分类ID，0=不限定分类 [FK→dish_category.id]',
  `rule_name`           varchar(128)    NOT NULL DEFAULT ''     COMMENT '规则名称',
  `calc_type`           tinyint unsigned NOT NULL DEFAULT 1     COMMENT '计算方式：1固定额 2比例',
  `commission_value`    decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '提成值：calc_type=1 为固定金额（元/份）；calc_type=2 为比例（0.050000=5%）',
  `apply_role`          tinyint unsigned NOT NULL DEFAULT 9     COMMENT '适用角色：1收银员 2服务员 3点菜员 9全部',
  `valid_from`          date            NOT NULL DEFAULT '1970-01-01' COMMENT '规则生效开始日期，默认1970-01-01=不限',
  `valid_to`            date            NOT NULL DEFAULT '2099-12-31' COMMENT '规则生效结束日期，默认2099-12-31=不限',
  `status`              tinyint unsigned NOT NULL DEFAULT 1     COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0     COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_rule_name` (`tenant_id`,`store_id`,`rule_name`),
  KEY `idx_dish` (`tenant_id`,`store_id`,`dish_id`),
  KEY `idx_category` (`tenant_id`,`store_id`,`category_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='菜品提成规则';

-- ---------------------------------------------------------------------
-- 20. dish_must_order 必点菜设置
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `dish_must_order` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部统一设置 [FK→org_store.id]',
  `dish_id`             bigint unsigned NOT NULL DEFAULT 0      COMMENT '菜品ID [FK→dish_info.id]',
  `must_type`           tinyint unsigned NOT NULL DEFAULT 1     COMMENT '必点类型：1必点 2推荐',
  `min_qty`             decimal(12,4)   NOT NULL DEFAULT 1.0000 COMMENT '最少点购数量',
  `apply_scope`         tinyint unsigned NOT NULL DEFAULT 1     COMMENT '适用范围：1全部 2餐段 3桌台',
  `scope_json`          json            DEFAULT NULL            COMMENT '范围明细JSON（餐段ID/桌台ID等），NULL=全部范围',
  `status`              tinyint unsigned NOT NULL DEFAULT 1     COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0     COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_store_dish` (`tenant_id`,`store_id`,`dish_id`),
  KEY `idx_scope` (`tenant_id`,`store_id`,`apply_scope`,`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='必点菜设置';

-- ---------------------------------------------------------------------
-- 21. dish_operation_log 菜品敏感操作日志
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `dish_operation_log` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部操作 [FK→org_store.id]',
  `dish_id`             bigint unsigned NOT NULL DEFAULT 0      COMMENT '菜品ID [FK→dish_info.id]',
  `oper_type`           tinyint unsigned NOT NULL DEFAULT 0     COMMENT '操作类型：1改价 2改成本 3上下架 4删除 5改分类',
  `before_json`         json            DEFAULT NULL            COMMENT '变更前快照JSON',
  `after_json`          json            DEFAULT NULL            COMMENT '变更后快照JSON',
  `operator_id`         bigint unsigned NOT NULL DEFAULT 0      COMMENT '操作人用户ID [FK→emp_user.id]',
  `oper_at`             datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '操作时间',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注/操作说明',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '记录创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_dish` (`tenant_id`,`dish_id`,`oper_at`),
  KEY `idx_store` (`tenant_id`,`store_id`,`oper_at`),
  KEY `idx_operator` (`tenant_id`,`operator_id`,`oper_at`),
  KEY `idx_oper_type` (`tenant_id`,`oper_type`,`oper_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='菜品敏感操作日志';

-- ---------------------------------------------------------------------
-- 22. dish_sale_channel 菜品销售渠道配置
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `dish_sale_channel` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部统一配置 [FK→org_store.id]',
  `dish_id`             bigint unsigned NOT NULL DEFAULT 0      COMMENT '菜品ID [FK→dish_info.id]',
  `channel_code`        tinyint unsigned NOT NULL DEFAULT 1     COMMENT '销售渠道：1堂食 2扫码点餐 3外卖 4小程序',
  `is_open`             tinyint unsigned NOT NULL DEFAULT 1     COMMENT '该渠道是否开放销售：0否 1是',
  `platform_dish_id`    varchar(64)     NOT NULL DEFAULT ''     COMMENT '第三方平台菜品ID（外卖/小程序商品映射），空=未映射',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0     COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_dish_channel` (`tenant_id`,`store_id`,`dish_id`,`channel_code`),
  KEY `idx_channel_platform` (`tenant_id`,`channel_code`,`platform_dish_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='菜品销售渠道配置';
