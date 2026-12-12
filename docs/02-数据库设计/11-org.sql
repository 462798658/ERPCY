-- =====================================================================================
-- 文件：11-org.sql
-- 用途：连锁餐饮 SaaS 收银后台 —— 组织与门店域数据库结构定义（DDL）
-- 域：org_ 组织与门店（门店区域、门店档案、证照、结算账户、餐段、营业时段、
--      经营目标、营业状态流水、配送范围）
-- 表数量：9 张
-- 数据库：MySQL 8.0.32+ / InnoDB / utf8mb4 / utf8mb4_0900_ai_ci / ROW_FORMAT=DYNAMIC
-- 约定：依据《00-设计规范与表清单.md》§2 命名规范、§3 公共字段、§4 数据类型、§5 外键策略
--       - 不声明 FOREIGN KEY 物理约束，关系通过 [FK→表.列] 注释 + 索引表达
--       - 全部为本域租户级（T）/门店级（S）表，均含 tenant_id 与 idx_t_store
--       - 金额 decimal(14,2)、单价 decimal(12,4)、数量 decimal(12,4)、比率 decimal(9,6)
--       - 状态/类型 tinyint unsigned，取值在字段注释中写全
-- 加载顺序：第 2 个脚本（依赖 10-sys.sql 的 sys_tenant）
-- 生成日期：2026-12-12
-- =====================================================================================

SET NAMES utf8mb4;

-- -------------------------------------------------------------------------------------
-- 1. org_region 门店区域（租户级）
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `org_region` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `tenant_id`            bigint unsigned NOT NULL DEFAULT 0                               COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`             bigint unsigned NOT NULL DEFAULT 0                               COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `region_no`            varchar(32)     NOT NULL DEFAULT ''                              COMMENT '区域编码，租户内唯一，如 HD-001',
  `region_name`          varchar(64)     NOT NULL DEFAULT ''                              COMMENT '区域名称，如 华东大区/杭州片区',
  `parent_id`            bigint unsigned NOT NULL DEFAULT 0                               COMMENT '父级区域ID，0=顶级 [FK→org_region.id]',
  `region_level`         tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '区域层级：1大区 2片区 3城市 4商圈',
  `region_path`          varchar(255)    NOT NULL DEFAULT ''                              COMMENT '区域层级路径ID，如 0,1,5，便于子树查询',
  `manager_id`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '区域负责人ID [FK→emp_employee.id]',
  `manager_name`         varchar(64)     NOT NULL DEFAULT ''                              COMMENT '区域负责人姓名（冗余）',
  `manager_phone`        varchar(20)     NOT NULL DEFAULT ''                              COMMENT '区域负责人手机号（冗余）',
  `sort_no`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '排序号，升序',
  `status`               tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '状态：0停用 1启用',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_region_no` (`tenant_id`,`region_no`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_t_parent` (`tenant_id`,`parent_id`,`sort_no`),
  KEY `idx_t_manager` (`tenant_id`,`manager_id`),
  KEY `idx_t_status` (`tenant_id`,`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='门店区域';

-- -------------------------------------------------------------------------------------
-- 2. org_store 门店档案（租户级，含总部记录 store_type=1）
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `org_store` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `tenant_id`            bigint unsigned NOT NULL DEFAULT 0                               COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`             bigint unsigned NOT NULL DEFAULT 0                               COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `store_no`             varchar(32)     NOT NULL DEFAULT ''                              COMMENT '门店编码，租户内唯一，如 S001',
  `store_name`           varchar(64)     NOT NULL DEFAULT ''                              COMMENT '门店名称',
  `short_name`           varchar(32)     NOT NULL DEFAULT ''                              COMMENT '门店简称，用于小票与报表',
  `store_type`           tinyint unsigned NOT NULL DEFAULT 2                              COMMENT '门店类型：1总部 2直营门店 3加盟门店 4中央厨房 5仓库',
  `parent_id`            bigint unsigned NOT NULL DEFAULT 0                               COMMENT '上级门店/总部ID，0=顶级 [FK→org_store.id]',
  `brand_id`             bigint unsigned NOT NULL DEFAULT 0                               COMMENT '品牌ID，0=未分品牌',
  `region_id`            bigint unsigned NOT NULL DEFAULT 0                               COMMENT '所属区域ID，0=未分配 [FK→org_region.id]',
  `province_code`        varchar(12)     NOT NULL DEFAULT ''                              COMMENT '省份行政区划编码 [FK→sys_region.region_code]',
  `city_code`            varchar(12)     NOT NULL DEFAULT ''                              COMMENT '城市行政区划编码 [FK→sys_region.region_code]',
  `district_code`        varchar(12)     NOT NULL DEFAULT ''                              COMMENT '区县行政区划编码 [FK→sys_region.region_code]',
  `address`              varchar(255)    NOT NULL DEFAULT ''                              COMMENT '详细地址',
  `lng`                  decimal(10,6)   NOT NULL DEFAULT 0.000000                        COMMENT '经度，GCJ-02 坐标系',
  `lat`                  decimal(10,6)   NOT NULL DEFAULT 0.000000                        COMMENT '纬度，GCJ-02 坐标系',
  `phone`                varchar(20)     NOT NULL DEFAULT ''                              COMMENT '门店联系电话',
  `manager_id`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '店长/负责人ID [FK→emp_employee.id]',
  `manager_name`         varchar(64)     NOT NULL DEFAULT ''                              COMMENT '店长姓名（冗余）',
  `manager_phone`        varchar(20)     NOT NULL DEFAULT ''                              COMMENT '店长手机号（冗余）',
  `business_status`      tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '营业状态：0未营业 1营业中 2暂停营业 3已打烊',
  `open_date`            date            NOT NULL DEFAULT '1970-01-01'                    COMMENT '开业日期，未开业为 1970-01-01',
  `close_date`           date            NOT NULL DEFAULT '1970-01-01'                    COMMENT '闭店日期，1970-01-01 表示未闭店',
  `area_size`            decimal(12,4)   NOT NULL DEFAULT 0.0000                          COMMENT '营业面积（平方米）',
  `seat_count`           int unsigned    NOT NULL DEFAULT 0                               COMMENT '座位数',
  `is_accept_reserve`    tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '是否接受预订：0否 1是',
  `is_accept_takeout`    tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '是否开通外卖：0否 1是',
  `is_accept_groupon`    tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '是否接受团购券：0否 1是',
  `biz_day_cut_time`     time            NOT NULL DEFAULT '00:00:00'                      COMMENT '营业日切换时间，用于跨天营业归属，格式 HH:mm:ss',
  `image_url`            varchar(500)    NOT NULL DEFAULT ''                              COMMENT '门店门头图片地址',
  `sort_no`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '排序号，升序',
  `status`               tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '状态：0停用 1启用',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_store_no` (`tenant_id`,`store_no`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_t_parent` (`tenant_id`,`parent_id`),
  KEY `idx_t_region` (`tenant_id`,`region_id`),
  KEY `idx_t_status` (`tenant_id`,`status`,`store_type`),
  KEY `idx_t_business` (`tenant_id`,`business_status`),
  KEY `idx_t_manager` (`tenant_id`,`manager_id`),
  KEY `idx_t_region_code` (`tenant_id`,`province_code`,`city_code`,`district_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='门店档案';

-- -------------------------------------------------------------------------------------
-- 3. org_store_license 商户/门店证照（门店级）
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `org_store_license` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `tenant_id`            bigint unsigned NOT NULL DEFAULT 0                               COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`             bigint unsigned NOT NULL DEFAULT 0                               COMMENT '门店ID [FK→org_store.id]',
  `license_type`         tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '证照类型：1营业执照 2食品经营许可证 3卫生许可证 4酒类流通许可证 5特种行业许可证 9其他',
  `license_no`           varchar(64)     NOT NULL DEFAULT ''                              COMMENT '证照编号',
  `license_name`         varchar(128)    NOT NULL DEFAULT ''                              COMMENT '证照名称',
  `legal_person`         varchar(64)     NOT NULL DEFAULT ''                              COMMENT '法定代表人/负责人',
  `issue_org`            varchar(128)    NOT NULL DEFAULT ''                              COMMENT '发证机关',
  `valid_from`           date            NOT NULL DEFAULT '1970-01-01'                    COMMENT '证照有效期起',
  `valid_to`             date            NOT NULL DEFAULT '1970-01-01'                    COMMENT '证照有效期止，1970-01-01 表示长期有效',
  `file_id`              bigint unsigned NOT NULL DEFAULT 0                               COMMENT '证照图片文件ID [FK→sys_file.id]',
  `audit_status`         tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '审核状态：0草稿 1待审核 2已审核 3已驳回 4已作废',
  `audit_by`             bigint unsigned NOT NULL DEFAULT 0                               COMMENT '审核人用户ID [FK→emp_user.id]',
  `audit_at`             datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'            COMMENT '审核时间',
  `reject_reason`        varchar(500)    NOT NULL DEFAULT ''                              COMMENT '驳回原因',
  `warn_days`            smallint unsigned NOT NULL DEFAULT 30                            COMMENT '到期预警提前天数',
  `status`               tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '状态：0停用 1启用',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_store_license` (`tenant_id`,`store_id`,`license_type`,`license_no`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_t_valid` (`tenant_id`,`valid_to`),
  KEY `idx_t_file` (`tenant_id`,`file_id`),
  KEY `idx_t_audit` (`tenant_id`,`audit_by`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='商户/门店证照';

-- -------------------------------------------------------------------------------------
-- 4. org_store_account 门店结算账户（门店级）
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `org_store_account` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `tenant_id`            bigint unsigned NOT NULL DEFAULT 0                               COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`             bigint unsigned NOT NULL DEFAULT 0                               COMMENT '门店ID [FK→org_store.id]',
  `account_name`         varchar(128)    NOT NULL DEFAULT ''                              COMMENT '账户名称/开户名',
  `bank_name`            varchar(128)    NOT NULL DEFAULT ''                              COMMENT '开户银行名称',
  `bank_branch`          varchar(128)    NOT NULL DEFAULT ''                              COMMENT '开户支行名称',
  `bank_account`         varchar(64)     NOT NULL DEFAULT ''                              COMMENT '银行账号/收款账号',
  `account_type`         tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '账户类型：1对公账户 2对私账户 3支付宝 4微信商户号',
  `currency_code`        varchar(8)      NOT NULL DEFAULT 'CNY'                           COMMENT '币种编码，如 CNY',
  `is_default`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '是否默认账户：0否 1是',
  `status`               tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '状态：0停用 1启用',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_store_account` (`tenant_id`,`store_id`,`bank_account`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_t_default` (`tenant_id`,`store_id`,`is_default`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='门店结算账户';

-- -------------------------------------------------------------------------------------
-- 5. org_store_meal_period 餐段设置（门店级）
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `org_store_meal_period` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `tenant_id`            bigint unsigned NOT NULL DEFAULT 0                               COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`             bigint unsigned NOT NULL DEFAULT 0                               COMMENT '门店ID [FK→org_store.id]',
  `period_name`          varchar(32)     NOT NULL DEFAULT ''                              COMMENT '餐段名称，如 早餐/午餐/下午茶/晚餐/夜宵',
  `period_type`          tinyint unsigned NOT NULL DEFAULT 5                              COMMENT '餐段类型：1早餐 2午餐 3晚餐 4夜宵 5自定义',
  `period_code`          varchar(32)     NOT NULL DEFAULT ''                              COMMENT '餐段编码，门店内唯一，如 LUNCH',
  `start_time`           time            NOT NULL DEFAULT '00:00:00'                      COMMENT '餐段开始时间，格式 HH:mm:ss',
  `end_time`             time            NOT NULL DEFAULT '00:00:00'                      COMMENT '餐段结束时间，格式 HH:mm:ss',
  `is_cross_day`         tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '是否跨天：0否 1是',
  `week_days`            varchar(32)     NOT NULL DEFAULT '1,2,3,4,5,6,7'                 COMMENT '生效星期，逗号分隔，1=周一 … 7=周日',
  `sort_no`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '排序号，升序',
  `status`               tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '状态：0停用 1启用',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_store_period` (`tenant_id`,`store_id`,`period_code`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_t_sort` (`tenant_id`,`store_id`,`sort_no`),
  KEY `idx_t_time` (`tenant_id`,`store_id`,`start_time`,`end_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='餐段设置';

-- -------------------------------------------------------------------------------------
-- 6. org_store_business_hour 营业时段（门店级）
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `org_store_business_hour` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `tenant_id`            bigint unsigned NOT NULL DEFAULT 0                               COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`             bigint unsigned NOT NULL DEFAULT 0                               COMMENT '门店ID [FK→org_store.id]',
  `week_day`             tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '星期：1周一 2周二 3周三 4周四 5周五 6周六 7周日',
  `open_time`            time            NOT NULL DEFAULT '00:00:00'                      COMMENT '开始营业时间，格式 HH:mm:ss',
  `close_time`           time            NOT NULL DEFAULT '00:00:00'                      COMMENT '结束营业时间，格式 HH:mm:ss',
  `is_cross_day`         tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '是否跨天营业：0否 1是',
  `hour_type`            tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '时段类型：1正常营业 2外卖营业 3预订营业 4暂停营业',
  `sort_no`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '排序号，同日多时段按升序展示',
  `status`               tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '状态：0停用 1启用',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_store_week_open` (`tenant_id`,`store_id`,`week_day`,`open_time`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_t_week` (`tenant_id`,`store_id`,`week_day`,`sort_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='营业时段';

-- -------------------------------------------------------------------------------------
-- 7. org_store_target 门店经营目标（门店级）
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `org_store_target` (
  `id`                        bigint unsigned NOT NULL AUTO_INCREMENT                     COMMENT '主键ID',
  `tenant_id`                 bigint unsigned NOT NULL DEFAULT 0                          COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`                  bigint unsigned NOT NULL DEFAULT 0                          COMMENT '门店ID [FK→org_store.id]',
  `target_month`              varchar(7)      NOT NULL DEFAULT ''                         COMMENT '目标月份，格式 yyyy-MM',
  `target_amount`             decimal(14,2)   NOT NULL DEFAULT 0.00                       COMMENT '营业额目标金额（元）',
  `target_profit_amount`      decimal(14,2)   NOT NULL DEFAULT 0.00                       COMMENT '毛利额目标（元）',
  `target_profit_rate`        decimal(9,6)    NOT NULL DEFAULT 0.000000                   COMMENT '毛利率目标，0.600000=60%',
  `target_customer_qty`       decimal(12,4)   NOT NULL DEFAULT 0.0000                     COMMENT '客流目标（人次）',
  `target_order_qty`          decimal(12,4)   NOT NULL DEFAULT 0.0000                     COMMENT '订单数目标（单）',
  `target_avg_order_amount`   decimal(14,2)   NOT NULL DEFAULT 0.00                       COMMENT '客单价目标（元）',
  `actual_amount`             decimal(14,2)   NOT NULL DEFAULT 0.00                       COMMENT '实际完成营业额（元），由日结回写',
  `finish_rate`               decimal(9,6)    NOT NULL DEFAULT 0.000000                   COMMENT '目标完成率',
  `status`                    tinyint unsigned NOT NULL DEFAULT 1                         COMMENT '状态：0停用 1启用',
  `remark`                    varchar(255)    NOT NULL DEFAULT ''                         COMMENT '备注',
  `created_by`                bigint unsigned NOT NULL DEFAULT 0                          COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`                datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP           COMMENT '创建时间',
  `updated_by`                bigint unsigned NOT NULL DEFAULT 0                          COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`                datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`                tinyint unsigned NOT NULL DEFAULT 0                         COMMENT '删除标记：0否 1是',
  `version`                   int unsigned    NOT NULL DEFAULT 0                          COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_store_month` (`tenant_id`,`store_id`,`target_month`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_t_month` (`tenant_id`,`target_month`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='门店经营目标';

-- -------------------------------------------------------------------------------------
-- 8. org_store_status_log 门店营业状态流水（门店级）
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `org_store_status_log` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `tenant_id`            bigint unsigned NOT NULL DEFAULT 0                               COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`             bigint unsigned NOT NULL DEFAULT 0                               COMMENT '门店ID [FK→org_store.id]',
  `from_status`          tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '变更前营业状态：0未营业 1营业中 2暂停营业 3已打烊',
  `to_status`            tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '变更后营业状态：0未营业 1营业中 2暂停营业 3已打烊',
  `change_type`          tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '变更方式：1手动 2定时自动 3总部下发 4系统异常',
  `reason`               varchar(500)    NOT NULL DEFAULT ''                              COMMENT '变更原因',
  `operator_id`          bigint unsigned NOT NULL DEFAULT 0                               COMMENT '操作人用户ID [FK→emp_user.id]',
  `operator_name`        varchar(64)     NOT NULL DEFAULT ''                              COMMENT '操作人姓名（冗余）',
  `changed_at`           datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'            COMMENT '状态变更时间',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_t_changed` (`tenant_id`,`store_id`,`changed_at`),
  KEY `idx_t_operator` (`tenant_id`,`operator_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='门店营业状态流水';

-- -------------------------------------------------------------------------------------
-- 9. org_store_delivery_scope 门店配送范围（门店级）
-- -------------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `org_store_delivery_scope` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `tenant_id`            bigint unsigned NOT NULL DEFAULT 0                               COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`             bigint unsigned NOT NULL DEFAULT 0                               COMMENT '门店ID [FK→org_store.id]',
  `scope_name`           varchar(64)     NOT NULL DEFAULT ''                              COMMENT '配送范围名称，如 默认范围/夜间范围',
  `scope_type`           tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '范围类型：1半径 2多边形',
  `radius_m`             int unsigned    NOT NULL DEFAULT 0                               COMMENT '配送半径（米），scope_type=1 时使用',
  `polygon_json`         json            DEFAULT NULL                                     COMMENT '多边形顶点坐标JSON，scope_type=2 时使用',
  `min_amount`           decimal(14,2)   NOT NULL DEFAULT 0.00                            COMMENT '起送金额（元）',
  `delivery_fee`         decimal(14,2)   NOT NULL DEFAULT 0.00                            COMMENT '基础配送费（元）',
  `free_delivery_amount` decimal(14,2)   NOT NULL DEFAULT 0.00                            COMMENT '免配送费门槛金额（元），0=不免',
  `max_distance_m`       int unsigned    NOT NULL DEFAULT 0                               COMMENT '最远配送距离（米），0=不限',
  `delivery_type`        tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '配送方式：1平台配送 2自配送 3到店自提',
  `platform_code`        varchar(32)     NOT NULL DEFAULT ''                              COMMENT '适用外卖平台：MEITUAN/DOUYIN/ELEME/ALL',
  `is_default`           tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '是否默认范围：0否 1是',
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
  KEY `idx_t_platform` (`tenant_id`,`store_id`,`platform_code`),
  KEY `idx_t_default` (`tenant_id`,`store_id`,`is_default`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='门店配送范围';

-- =====================================================================================
-- 11-org.sql 结束：共 9 张表
-- =====================================================================================
