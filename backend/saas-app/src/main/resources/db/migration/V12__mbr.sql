-- =============================================================================
-- 文件：18-mbr.sql
-- 用途：连锁餐饮 SaaS 收银后台 —— 会员域数据库表结构（DDL）
-- 域：mbr_ 会员类型 / 等级 / 设置 / 资料 / 卡 / 分群 / 资产账户 / 余额积分流水 / 充值 / 消费
-- 表数量：15
-- 加载顺序：9（依赖 10-sys.sql、11-org.sql、12-emp.sql、13-cfg.sql、16-ord.sql）
-- 生成日期：2026-12-12
-- 设计依据：00-设计规范与表清单.md §2 命名规范 / §3 公共字段 / §4 数据类型 / §5 外键策略 / §6 全局枚举
-- 说明：
--   1. 全部建表语句均带 IF NOT EXISTS 防重复执行，引擎 InnoDB，utf8mb4 / utf8mb4_0900_ai_ci / ROW_FORMAT=DYNAMIC；
--   2. 不声明 FOREIGN KEY 物理约束，表间关系由字段注释 [FK→表.列] + 必建索引表达（见规范 §5.2）；
--   3. mbr_type / mbr_level / mbr_info / mbr_group / mbr_group_member / mbr_wallet /
--      mbr_balance_log / mbr_point_log 为租户级（store_id 固定 0 或记录归属门店），其余为门店级；
--   4. mbr_balance_log / mbr_point_log / mbr_consume_log 为不可变流水，省略 version 字段；
--   5. 金额 decimal(14,2)、单价/数量 decimal(12,4)、比率 decimal(9,6)、状态/类型 tinyint unsigned；
--   6. 脚本不含 INSERT 语句。
-- =============================================================================

SET NAMES utf8mb4;

-- -----------------------------------------------------------------------------
-- 1. mbr_type 会员类型（租户级）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mbr_type` (
  `id`               bigint unsigned NOT NULL AUTO_INCREMENT                     COMMENT '主键ID',
  `tenant_id`        bigint unsigned NOT NULL                                    COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`         bigint unsigned NOT NULL DEFAULT 0                          COMMENT '门店ID，0=租户级（本表固定0） [FK→org_store.id]',
  `type_code`        varchar(32)     NOT NULL                                    COMMENT '会员类型编码',
  `type_name`        varchar(64)     NOT NULL                                    COMMENT '会员类型名称（如普通会员/储值会员/员工会员）',
  `level_id`         bigint unsigned NOT NULL DEFAULT 0                          COMMENT '默认会员等级ID，0=不绑定等级 [FK→mbr_level.id]',
  `card_fee`         decimal(14,2)   NOT NULL DEFAULT 0.00                       COMMENT '开卡费（工本费）',
  `is_discount`      tinyint unsigned NOT NULL DEFAULT 0                         COMMENT '是否享受会员折扣：0否 1是',
  `discount_rate`    decimal(9,6)    NOT NULL DEFAULT 1.000000                   COMMENT '默认折扣率，0.900000 表示 9 折，1 表示不打折',
  `is_point`         tinyint unsigned NOT NULL DEFAULT 0                         COMMENT '是否参与积分：0否 1是',
  `point_rate`       decimal(9,6)    NOT NULL DEFAULT 1.000000                   COMMENT '默认积分倍率，1.000000 表示 1 元 1 积分',
  `is_need_verify`   tinyint unsigned NOT NULL DEFAULT 0                         COMMENT '开卡是否需审核：0否 1是',
  `is_default`       tinyint unsigned NOT NULL DEFAULT 0                         COMMENT '是否默认类型：0否 1是',
  `sort_no`          int unsigned    NOT NULL DEFAULT 0                          COMMENT '排序号，越小越靠前',
  `status`           tinyint unsigned NOT NULL DEFAULT 1                         COMMENT '状态：0停用 1启用',
  `remark`           varchar(255)    NOT NULL DEFAULT ''                         COMMENT '备注',
  `created_by`       bigint unsigned NOT NULL DEFAULT 0                          COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`       datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP          COMMENT '创建时间',
  `updated_by`       bigint unsigned NOT NULL DEFAULT 0                          COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`       datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`       tinyint unsigned NOT NULL DEFAULT 0                         COMMENT '删除标记：0否 1是',
  `version`          int unsigned    NOT NULL DEFAULT 0                          COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_type_code` (`tenant_id`,`type_code`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_level` (`tenant_id`,`level_id`),
  KEY `idx_status` (`tenant_id`,`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='会员类型';

-- -----------------------------------------------------------------------------
-- 2. mbr_level 会员等级（租户级）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mbr_level` (
  `id`              bigint unsigned NOT NULL AUTO_INCREMENT                      COMMENT '主键ID',
  `tenant_id`       bigint unsigned NOT NULL                                     COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`        bigint unsigned NOT NULL DEFAULT 0                           COMMENT '门店ID，0=租户级（本表固定0） [FK→org_store.id]',
  `level_code`      varchar(32)     NOT NULL                                     COMMENT '等级编码',
  `level_name`      varchar(64)     NOT NULL                                     COMMENT '等级名称（如银卡/金卡/黑金卡）',
  `level_no`        int unsigned    NOT NULL DEFAULT 0                           COMMENT '等级序号，数值越大等级越高',
  `upgrade_type`    tinyint unsigned NOT NULL DEFAULT 1                          COMMENT '升级方式：1累计消费 2累计积分 3手动设置',
  `upgrade_value`   decimal(14,2)   NOT NULL DEFAULT 0.00                        COMMENT '升级门槛值（累计消费金额或累计积分）',
  `discount_rate`   decimal(9,6)    NOT NULL DEFAULT 1.000000                    COMMENT '会员折扣率，0.900000 表示 9 折，1 表示不打折',
  `point_rate`      decimal(9,6)    NOT NULL DEFAULT 1.000000                    COMMENT '积分倍率，1.000000 表示 1 元 1 积分',
  `is_free_upgrade` tinyint unsigned NOT NULL DEFAULT 1                          COMMENT '是否自动升级：0否 1是',
  `benefit_json`    json            DEFAULT NULL                                 COMMENT '等级权益配置JSON（折扣/生日礼/优先排队等）',
  `is_default`      tinyint unsigned NOT NULL DEFAULT 0                          COMMENT '是否默认等级：0否 1是',
  `sort_no`         int unsigned    NOT NULL DEFAULT 0                           COMMENT '排序号，越小越靠前',
  `status`          tinyint unsigned NOT NULL DEFAULT 1                          COMMENT '状态：0停用 1启用',
  `remark`          varchar(255)    NOT NULL DEFAULT ''                          COMMENT '备注',
  `created_by`      bigint unsigned NOT NULL DEFAULT 0                           COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`      datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP           COMMENT '创建时间',
  `updated_by`      bigint unsigned NOT NULL DEFAULT 0                           COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`      datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`      tinyint unsigned NOT NULL DEFAULT 0                          COMMENT '删除标记：0否 1是',
  `version`         int unsigned    NOT NULL DEFAULT 0                           COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_level_code` (`tenant_id`,`level_code`),
  UNIQUE KEY `uk_level_no` (`tenant_id`,`level_no`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_status` (`tenant_id`,`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='会员等级';

-- -----------------------------------------------------------------------------
-- 3. mbr_setting 会员设置（门店级）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mbr_setting` (
  `id`                    bigint unsigned NOT NULL AUTO_INCREMENT                COMMENT '主键ID',
  `tenant_id`             bigint unsigned NOT NULL                               COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`              bigint unsigned NOT NULL DEFAULT 0                     COMMENT '门店ID [FK→org_store.id]',
  `register_gift_coupon`  bigint unsigned NOT NULL DEFAULT 0                     COMMENT '注册赠送优惠券模板ID，0=不赠送 [FK→mkt_coupon_template.id]',
  `register_gift_point`   decimal(14,2)   NOT NULL DEFAULT 0.00                  COMMENT '注册赠送积分',
  `register_gift_amount`  decimal(14,2)   NOT NULL DEFAULT 0.00                  COMMENT '注册赠送储值余额',
  `is_require_phone`      tinyint unsigned NOT NULL DEFAULT 1                    COMMENT '是否强制校验手机号：0否 1是',
  `is_require_verify`     tinyint unsigned NOT NULL DEFAULT 0                    COMMENT '注册是否需短信验证码校验：0否 1是',
  `point_valid_months`    int unsigned    NOT NULL DEFAULT 0                     COMMENT '积分有效期（月），0=永久有效',
  `balance_valid_months`  int unsigned    NOT NULL DEFAULT 0                     COMMENT '储值余额有效期（月），0=永久有效',
  `is_allow_transfer`     tinyint unsigned NOT NULL DEFAULT 0                    COMMENT '是否允许会员间转赠：0否 1是',
  `is_need_verify`        tinyint unsigned NOT NULL DEFAULT 0                    COMMENT '储值消费是否需密码/验证：0否 1是',
  `is_open_recharge`      tinyint unsigned NOT NULL DEFAULT 1                    COMMENT '是否开启在线充值：0否 1是',
  `min_recharge_amount`   decimal(14,2)   NOT NULL DEFAULT 0.00                  COMMENT '单笔最低充值金额',
  `setting_json`          json            DEFAULT NULL                           COMMENT '其他会员扩展配置JSON',
  `status`                tinyint unsigned NOT NULL DEFAULT 1                    COMMENT '状态：0停用 1启用',
  `remark`                varchar(255)    NOT NULL DEFAULT ''                    COMMENT '备注',
  `created_by`            bigint unsigned NOT NULL DEFAULT 0                     COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`            datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP     COMMENT '创建时间',
  `updated_by`            bigint unsigned NOT NULL DEFAULT 0                     COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`            datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`            tinyint unsigned NOT NULL DEFAULT 0                    COMMENT '删除标记：0否 1是',
  `version`               int unsigned    NOT NULL DEFAULT 0                     COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_store` (`tenant_id`,`store_id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_coupon` (`tenant_id`,`register_gift_coupon`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='会员设置';

-- -----------------------------------------------------------------------------
-- 4. mbr_info 会员资料（租户级）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mbr_info` (
  `id`                    bigint unsigned NOT NULL AUTO_INCREMENT                COMMENT '主键ID',
  `tenant_id`             bigint unsigned NOT NULL                               COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`              bigint unsigned NOT NULL DEFAULT 0                     COMMENT '开卡归属门店ID，0=线上/总部 [FK→org_store.id]',
  `member_no`             varchar(32)     NOT NULL                               COMMENT '会员号',
  `member_name`           varchar(64)     NOT NULL DEFAULT ''                    COMMENT '会员姓名',
  `nickname`              varchar(64)     NOT NULL DEFAULT ''                    COMMENT '会员昵称',
  `phone`                 varchar(20)     NOT NULL DEFAULT ''                    COMMENT '手机号（会员唯一标识）',
  `gender`                tinyint unsigned NOT NULL DEFAULT 0                     COMMENT '性别：0未知 1男 2女',
  `birthday`              date            NOT NULL DEFAULT '1970-01-01'           COMMENT '生日，1970-01-01 表示未填写',
  `avatar`                varchar(255)    NOT NULL DEFAULT ''                    COMMENT '头像地址',
  `member_type_id`        bigint unsigned NOT NULL DEFAULT 0                     COMMENT '会员类型ID [FK→mbr_type.id]',
  `level_id`              bigint unsigned NOT NULL DEFAULT 0                     COMMENT '当前会员等级ID [FK→mbr_level.id]',
  `source`                tinyint unsigned NOT NULL DEFAULT 1                     COMMENT '会员来源：1门店开卡 2扫码注册 3小程序 4平台导入',
  `balance_amount`        decimal(14,2)   NOT NULL DEFAULT 0.00                  COMMENT '本金余额（冗余自 mbr_wallet，仅查询用）',
  `gift_amount`           decimal(14,2)   NOT NULL DEFAULT 0.00                  COMMENT '赠送金余额（冗余自 mbr_wallet，仅查询用）',
  `point_value`           decimal(14,2)   NOT NULL DEFAULT 0.00                  COMMENT '可用积分（冗余自 mbr_wallet，仅查询用）',
  `total_consume_amount`  decimal(14,2)   NOT NULL DEFAULT 0.00                  COMMENT '累计消费金额',
  `total_recharge_amount` decimal(14,2)   NOT NULL DEFAULT 0.00                  COMMENT '累计充值金额',
  `total_order_qty`       int unsigned    NOT NULL DEFAULT 0                     COMMENT '累计消费单数',
  `last_consume_at`       datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'  COMMENT '最近消费时间，1970-01-01 表示未消费',
  `register_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP     COMMENT '注册/开卡时间',
  `is_blacklist`          tinyint unsigned NOT NULL DEFAULT 0                    COMMENT '是否黑名单：0否 1是',
  `blacklist_reason`      varchar(255)    NOT NULL DEFAULT ''                    COMMENT '加入黑名单原因',
  `status`                tinyint unsigned NOT NULL DEFAULT 1                    COMMENT '状态：0停用 1正常 2冻结 3已注销',
  `remark`                varchar(255)    NOT NULL DEFAULT ''                    COMMENT '备注',
  `created_by`            bigint unsigned NOT NULL DEFAULT 0                     COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`            datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP     COMMENT '创建时间',
  `updated_by`            bigint unsigned NOT NULL DEFAULT 0                     COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`            datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`            tinyint unsigned NOT NULL DEFAULT 0                    COMMENT '删除标记：0否 1是',
  `version`               int unsigned    NOT NULL DEFAULT 0                     COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_phone` (`tenant_id`,`phone`),
  UNIQUE KEY `uk_member_no` (`tenant_id`,`member_no`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_type` (`tenant_id`,`member_type_id`),
  KEY `idx_level` (`tenant_id`,`level_id`),
  KEY `idx_consume` (`tenant_id`,`store_id`,`last_consume_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='会员资料';

-- -----------------------------------------------------------------------------
-- 5. mbr_card 会员发卡记录（门店级）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mbr_card` (
  `id`             bigint unsigned NOT NULL AUTO_INCREMENT                       COMMENT '主键ID',
  `tenant_id`      bigint unsigned NOT NULL                                      COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`       bigint unsigned NOT NULL DEFAULT 0                            COMMENT '门店ID [FK→org_store.id]',
  `member_id`      bigint unsigned NOT NULL                                      COMMENT '会员ID [FK→mbr_info.id]',
  `card_no`        varchar(32)     NOT NULL                                      COMMENT '会员卡号',
  `card_type`      tinyint unsigned NOT NULL DEFAULT 1                           COMMENT '卡类型：1实体卡 2电子卡 3小程序卡',
  `card_status`    tinyint unsigned NOT NULL DEFAULT 0                           COMMENT '卡状态：0未激活 1正常 2挂失 3注销 4已过期',
  `issue_store_id` bigint unsigned NOT NULL DEFAULT 0                            COMMENT '发卡门店ID [FK→org_store.id]',
  `issue_user_id`  bigint unsigned NOT NULL DEFAULT 0                            COMMENT '发卡操作人用户ID [FK→emp_user.id]',
  `issue_at`       datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP            COMMENT '发卡时间',
  `activate_at`    datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'        COMMENT '激活时间，1970-01-01 表示未激活',
  `deposit_amount` decimal(14,2)   NOT NULL DEFAULT 0.00                         COMMENT '卡押金/工本费金额',
  `valid_from`     date            NOT NULL DEFAULT '1970-01-01'                 COMMENT '卡有效期开始日，1970-01-01 表示不限',
  `valid_to`       date            NOT NULL DEFAULT '1970-01-01'                 COMMENT '卡有效期结束日，1970-01-01 表示长期有效',
  `loss_at`        datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'        COMMENT '挂失时间，1970-01-01 表示未挂失',
  `cancel_at`      datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'        COMMENT '注销时间，1970-01-01 表示未注销',
  `status`         tinyint unsigned NOT NULL DEFAULT 1                           COMMENT '状态：0停用 1启用',
  `remark`         varchar(255)    NOT NULL DEFAULT ''                           COMMENT '备注',
  `created_by`     bigint unsigned NOT NULL DEFAULT 0                            COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`     datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP            COMMENT '创建时间',
  `updated_by`     bigint unsigned NOT NULL DEFAULT 0                            COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`     datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`     tinyint unsigned NOT NULL DEFAULT 0                           COMMENT '删除标记：0否 1是',
  `version`        int unsigned    NOT NULL DEFAULT 0                            COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_card_no` (`tenant_id`,`card_no`),
  KEY `idx_member` (`tenant_id`,`member_id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_issue_store` (`tenant_id`,`issue_store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='会员发卡记录';

-- -----------------------------------------------------------------------------
-- 6. mbr_group 会员分群（租户级）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mbr_group` (
  `id`          bigint unsigned NOT NULL AUTO_INCREMENT                          COMMENT '主键ID',
  `tenant_id`   bigint unsigned NOT NULL                                         COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`    bigint unsigned NOT NULL DEFAULT 0                               COMMENT '门店ID，0=租户级（本表固定0） [FK→org_store.id]',
  `group_name`  varchar(64)     NOT NULL                                         COMMENT '分群名称',
  `group_type`  tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '分群类型：1手动分群 2规则分群',
  `rule_json`   json            DEFAULT NULL                                     COMMENT '规则分群条件JSON（消费金额/等级/来源等）',
  `member_qty`  int unsigned    NOT NULL DEFAULT 0                               COMMENT '分群会员数量（冗余统计）',
  `refresh_at`  datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'           COMMENT '规则分群最近刷新时间，1970-01-01 表示未刷新',
  `sort_no`     int unsigned    NOT NULL DEFAULT 0                               COMMENT '排序号，越小越靠前',
  `status`      tinyint unsigned NOT NULL DEFAULT 1                              COMMENT '状态：0停用 1启用',
  `remark`      varchar(255)    NOT NULL DEFAULT ''                              COMMENT '备注',
  `created_by`  bigint unsigned NOT NULL DEFAULT 0                               COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`  datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP               COMMENT '创建时间',
  `updated_by`  bigint unsigned NOT NULL DEFAULT 0                               COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`  datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`  tinyint unsigned NOT NULL DEFAULT 0                              COMMENT '删除标记：0否 1是',
  `version`     int unsigned    NOT NULL DEFAULT 0                               COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_group_name` (`tenant_id`,`group_name`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_type` (`tenant_id`,`group_type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='会员分群';

-- -----------------------------------------------------------------------------
-- 7. mbr_group_member 分群成员（租户级）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mbr_group_member` (
  `id`         bigint unsigned NOT NULL AUTO_INCREMENT                           COMMENT '主键ID',
  `tenant_id`  bigint unsigned NOT NULL                                          COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`   bigint unsigned NOT NULL DEFAULT 0                                COMMENT '门店ID，0=租户级（本表固定0） [FK→org_store.id]',
  `group_id`   bigint unsigned NOT NULL                                          COMMENT '分群ID [FK→mbr_group.id]',
  `member_id`  bigint unsigned NOT NULL                                          COMMENT '会员ID [FK→mbr_info.id]',
  `join_type`  tinyint unsigned NOT NULL DEFAULT 1                               COMMENT '入群方式：1手动加入 2规则命中 3批量导入',
  `joined_at`  datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '加入时间',
  `remark`     varchar(255)    NOT NULL DEFAULT ''                               COMMENT '备注',
  `created_by` bigint unsigned NOT NULL DEFAULT 0                                COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at` datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP                COMMENT '创建时间',
  `updated_by` bigint unsigned NOT NULL DEFAULT 0                                COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at` datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted` tinyint unsigned NOT NULL DEFAULT 0                               COMMENT '删除标记：0否 1是',
  `version`    int unsigned    NOT NULL DEFAULT 0                                COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_group_member` (`tenant_id`,`group_id`,`member_id`),
  KEY `idx_member` (`tenant_id`,`member_id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='会员分群成员';

-- -----------------------------------------------------------------------------
-- 8. mbr_wallet 会员资产账户（租户级，带 version 乐观锁）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mbr_wallet` (
  `id`                     bigint unsigned NOT NULL AUTO_INCREMENT               COMMENT '主键ID',
  `tenant_id`              bigint unsigned NOT NULL                              COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`               bigint unsigned NOT NULL DEFAULT 0                    COMMENT '门店ID，0=租户级（本表固定0） [FK→org_store.id]',
  `member_id`              bigint unsigned NOT NULL                              COMMENT '会员ID [FK→mbr_info.id]',
  `balance_amount`         decimal(14,2)   NOT NULL DEFAULT 0.00                 COMMENT '可用本金余额',
  `gift_amount`            decimal(14,2)   NOT NULL DEFAULT 0.00                 COMMENT '可用赠送金余额',
  `point_value`            decimal(14,2)   NOT NULL DEFAULT 0.00                 COMMENT '可用积分',
  `frozen_amount`          decimal(14,2)   NOT NULL DEFAULT 0.00                 COMMENT '冻结金额（含本金与赠送金）',
  `total_recharge_amount`  decimal(14,2)   NOT NULL DEFAULT 0.00                 COMMENT '累计充值本金',
  `total_gift_amount`      decimal(14,2)   NOT NULL DEFAULT 0.00                 COMMENT '累计获赠金额',
  `total_consume_amount`   decimal(14,2)   NOT NULL DEFAULT 0.00                 COMMENT '累计储值消费金额',
  `total_refund_amount`    decimal(14,2)   NOT NULL DEFAULT 0.00                 COMMENT '累计储值退款金额',
  `total_point_gain`       decimal(14,2)   NOT NULL DEFAULT 0.00                 COMMENT '累计获得积分',
  `total_point_used`       decimal(14,2)   NOT NULL DEFAULT 0.00                 COMMENT '累计使用积分',
  `balance_valid_to`       date            NOT NULL DEFAULT '1970-01-01'         COMMENT '本金余额有效期至，1970-01-01 表示永久有效',
  `gift_valid_to`          date            NOT NULL DEFAULT '1970-01-01'         COMMENT '赠送金有效期至，1970-01-01 表示永久有效',
  `point_valid_to`         date            NOT NULL DEFAULT '1970-01-01'         COMMENT '积分最早到期日，1970-01-01 表示永久有效',
  `last_change_at`         datetime        NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '最近一次资产变动时间，1970-01-01 表示无变动',
  `wallet_status`          tinyint unsigned NOT NULL DEFAULT 1                   COMMENT '账户状态：0冻结 1正常 2已注销',
  `remark`                 varchar(255)    NOT NULL DEFAULT ''                   COMMENT '备注',
  `created_by`             bigint unsigned NOT NULL DEFAULT 0                    COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`             datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP    COMMENT '创建时间',
  `updated_by`             bigint unsigned NOT NULL DEFAULT 0                    COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`             datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`             tinyint unsigned NOT NULL DEFAULT 0                   COMMENT '删除标记：0否 1是',
  `version`                int unsigned    NOT NULL DEFAULT 0                    COMMENT '乐观锁版本号（资产变动必须带版本校验）',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_member` (`tenant_id`,`member_id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_status` (`tenant_id`,`wallet_status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='会员资产账户（余额/赠送金/积分，带乐观锁）';

-- -----------------------------------------------------------------------------
-- 9. mbr_balance_log 余额/储值流水（租户级，不可变流水）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mbr_balance_log` (
  `id`                 bigint unsigned NOT NULL AUTO_INCREMENT                   COMMENT '主键ID',
  `tenant_id`          bigint unsigned NOT NULL                                  COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`           bigint unsigned NOT NULL DEFAULT 0                        COMMENT '发生门店ID，0=线上/总部 [FK→org_store.id]',
  `member_id`          bigint unsigned NOT NULL                                  COMMENT '会员ID [FK→mbr_info.id]',
  `wallet_id`          bigint unsigned NOT NULL DEFAULT 0                        COMMENT '会员资产账户ID [FK→mbr_wallet.id]',
  `biz_type`           tinyint unsigned NOT NULL DEFAULT 1                       COMMENT '业务类型：1充值 2消费 3退款 4赠送 5调整 6转赠 7储值退款 8过期扣减',
  `amount`             decimal(14,2)   NOT NULL DEFAULT 0.00                     COMMENT '本金变动金额，正数入账 负数出账',
  `gift_amount`        decimal(14,2)   NOT NULL DEFAULT 0.00                     COMMENT '赠送金变动金额，正数入账 负数出账',
  `before_amount`      decimal(14,2)   NOT NULL DEFAULT 0.00                     COMMENT '变动前本金余额',
  `after_amount`       decimal(14,2)   NOT NULL DEFAULT 0.00                     COMMENT '变动后本金余额',
  `before_gift_amount` decimal(14,2)   NOT NULL DEFAULT 0.00                     COMMENT '变动前赠送金余额',
  `after_gift_amount`  decimal(14,2)   NOT NULL DEFAULT 0.00                     COMMENT '变动后赠送金余额',
  `biz_no`             varchar(64)     NOT NULL DEFAULT ''                       COMMENT '业务单号（充值单号/订单号/调整单号）',
  `order_id`           bigint unsigned NOT NULL DEFAULT 0                        COMMENT '关联订单ID，0=非订单业务 [FK→ord_order.id]',
  `order_no`           varchar(32)     NOT NULL DEFAULT ''                       COMMENT '关联订单号',
  `recharge_id`        bigint unsigned NOT NULL DEFAULT 0                         COMMENT '关联充值订单ID，0=非充值业务 [FK→mbr_recharge_order.id]',
  `valid_to`           date            NOT NULL DEFAULT '1970-01-01'             COMMENT '本次入账金额有效期至，1970-01-01 表示永久有效',
  `operator_id`        bigint unsigned NOT NULL DEFAULT 0                        COMMENT '操作人用户ID，0=系统 [FK→emp_user.id]',
  `shift_id`           bigint unsigned NOT NULL DEFAULT 0                        COMMENT '交班记录ID，0=未关联 [FK→fin_shift.id]',
  `biz_at`             datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP        COMMENT '业务发生时间',
  `remark`             varchar(255)    NOT NULL DEFAULT ''                       COMMENT '备注',
  `created_by`         bigint unsigned NOT NULL DEFAULT 0                        COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`         datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP        COMMENT '创建时间',
  `updated_by`         bigint unsigned NOT NULL DEFAULT 0                        COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`         datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`         tinyint unsigned NOT NULL DEFAULT 0                       COMMENT '删除标记：0否 1是',
  PRIMARY KEY (`id`),
  KEY `idx_member` (`tenant_id`,`member_id`,`biz_at`),
  KEY `idx_biz_no` (`tenant_id`,`biz_no`),
  KEY `idx_order` (`tenant_id`,`order_id`),
  KEY `idx_recharge` (`tenant_id`,`recharge_id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_wallet` (`tenant_id`,`wallet_id`),
  KEY `idx_shift` (`tenant_id`,`shift_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='会员余额/储值流水（不可变，含变动前后余额）';

-- -----------------------------------------------------------------------------
-- 10. mbr_point_log 积分流水（租户级，不可变流水）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mbr_point_log` (
  `id`             bigint unsigned NOT NULL AUTO_INCREMENT                       COMMENT '主键ID',
  `tenant_id`      bigint unsigned NOT NULL                                      COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`       bigint unsigned NOT NULL DEFAULT 0                            COMMENT '发生门店ID，0=线上/总部 [FK→org_store.id]',
  `member_id`      bigint unsigned NOT NULL                                      COMMENT '会员ID [FK→mbr_info.id]',
  `wallet_id`      bigint unsigned NOT NULL DEFAULT 0                            COMMENT '会员资产账户ID [FK→mbr_wallet.id]',
  `biz_type`       tinyint unsigned NOT NULL DEFAULT 1                           COMMENT '业务类型：1消费得积分 2兑换扣积分 3调整 4过期 5退款回退 6充值赠送 7活动赠送',
  `point_value`    decimal(14,2)   NOT NULL DEFAULT 0.00                         COMMENT '积分变动值，正数增加 负数扣减',
  `before_point`   decimal(14,2)   NOT NULL DEFAULT 0.00                         COMMENT '变动前积分余额',
  `after_point`    decimal(14,2)   NOT NULL DEFAULT 0.00                         COMMENT '变动后积分余额',
  `biz_no`         varchar(64)     NOT NULL DEFAULT ''                           COMMENT '业务单号（订单号/兑换单号/调整单号）',
  `order_id`       bigint unsigned NOT NULL DEFAULT 0                            COMMENT '关联订单ID，0=非订单业务 [FK→ord_order.id]',
  `order_no`       varchar(32)     NOT NULL DEFAULT ''                           COMMENT '关联订单号',
  `mall_order_id`  bigint unsigned NOT NULL DEFAULT 0                            COMMENT '关联积分商城兑换订单ID，0=非兑换业务 [FK→mkt_mall_order.id]',
  `recharge_id`    bigint unsigned NOT NULL DEFAULT 0                            COMMENT '关联充值订单ID，0=非充值业务 [FK→mbr_recharge_order.id]',
  `valid_to`       date            NOT NULL DEFAULT '1970-01-01'                 COMMENT '本笔积分有效期至，1970-01-01 表示永久有效',
  `operator_id`    bigint unsigned NOT NULL DEFAULT 0                            COMMENT '操作人用户ID，0=系统 [FK→emp_user.id]',
  `biz_at`         datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP            COMMENT '业务发生时间',
  `remark`         varchar(255)    NOT NULL DEFAULT ''                           COMMENT '备注',
  `created_by`     bigint unsigned NOT NULL DEFAULT 0                            COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`     datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP            COMMENT '创建时间',
  `updated_by`     bigint unsigned NOT NULL DEFAULT 0                            COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`     datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`     tinyint unsigned NOT NULL DEFAULT 0                           COMMENT '删除标记：0否 1是',
  PRIMARY KEY (`id`),
  KEY `idx_member` (`tenant_id`,`member_id`,`biz_at`),
  KEY `idx_biz_no` (`tenant_id`,`biz_no`),
  KEY `idx_order` (`tenant_id`,`order_id`),
  KEY `idx_valid` (`tenant_id`,`member_id`,`valid_to`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_wallet` (`tenant_id`,`wallet_id`),
  KEY `idx_mall_recharge` (`tenant_id`,`mall_order_id`,`recharge_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='会员积分流水（不可变，含变动前后积分）';

-- -----------------------------------------------------------------------------
-- 11. mbr_recharge_rule 充值赠送规则（门店级）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mbr_recharge_rule` (
  `id`               bigint unsigned NOT NULL AUTO_INCREMENT                     COMMENT '主键ID',
  `tenant_id`        bigint unsigned NOT NULL                                    COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`         bigint unsigned NOT NULL DEFAULT 0                          COMMENT '门店ID，0=全部门店 [FK→org_store.id]',
  `rule_name`        varchar(64)     NOT NULL                                    COMMENT '规则名称',
  `recharge_amount`  decimal(14,2)   NOT NULL DEFAULT 0.00                       COMMENT '充值本金门槛金额',
  `gift_amount`      decimal(14,2)   NOT NULL DEFAULT 0.00                       COMMENT '赠送金额',
  `gift_point`       decimal(14,2)   NOT NULL DEFAULT 0.00                       COMMENT '赠送积分',
  `gift_coupon_id`   bigint unsigned NOT NULL DEFAULT 0                          COMMENT '赠送优惠券模板ID，0=不赠送 [FK→mkt_coupon_template.id]',
  `gift_valid_months` int unsigned   NOT NULL DEFAULT 0                          COMMENT '赠送金有效期（月），0=永久有效',
  `is_loop`          tinyint unsigned NOT NULL DEFAULT 0                         COMMENT '是否循环赠送（每满门槛赠送一次）：0否 1是',
  `is_stack`         tinyint unsigned NOT NULL DEFAULT 0                         COMMENT '是否可与其他充值规则叠加：0否 1是',
  `valid_from`       date            NOT NULL DEFAULT '1970-01-01'               COMMENT '规则生效开始日，1970-01-01 表示不限',
  `valid_to`         date            NOT NULL DEFAULT '1970-01-01'               COMMENT '规则生效结束日，1970-01-01 表示不限',
  `sort_no`          int unsigned    NOT NULL DEFAULT 0                          COMMENT '排序号，越小越优先',
  `status`           tinyint unsigned NOT NULL DEFAULT 1                         COMMENT '状态：0停用 1启用',
  `remark`           varchar(255)    NOT NULL DEFAULT ''                         COMMENT '备注',
  `created_by`       bigint unsigned NOT NULL DEFAULT 0                          COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`       datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP          COMMENT '创建时间',
  `updated_by`       bigint unsigned NOT NULL DEFAULT 0                          COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`       datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`       tinyint unsigned NOT NULL DEFAULT 0                         COMMENT '删除标记：0否 1是',
  `version`          int unsigned    NOT NULL DEFAULT 0                          COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_rule` (`tenant_id`,`store_id`,`status`,`sort_no`),
  KEY `idx_amount` (`tenant_id`,`recharge_amount`),
  KEY `idx_coupon` (`tenant_id`,`gift_coupon_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='充值赠送规则';

-- -----------------------------------------------------------------------------
-- 12. mbr_recharge_order 会员充值订单（门店级）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mbr_recharge_order` (
  `id`               bigint unsigned NOT NULL AUTO_INCREMENT                     COMMENT '主键ID',
  `tenant_id`        bigint unsigned NOT NULL                                    COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`         bigint unsigned NOT NULL DEFAULT 0                          COMMENT '门店ID [FK→org_store.id]',
  `recharge_no`      varchar(32)     NOT NULL                                    COMMENT '充值单号',
  `member_id`        bigint unsigned NOT NULL                                    COMMENT '会员ID [FK→mbr_info.id]',
  `member_no`        varchar(32)     NOT NULL DEFAULT ''                         COMMENT '会员号快照',
  `member_phone`     varchar(20)     NOT NULL DEFAULT ''                         COMMENT '会员手机号快照',
  `rule_id`          bigint unsigned NOT NULL DEFAULT 0                          COMMENT '命中充值规则ID，0=自定义充值 [FK→mbr_recharge_rule.id]',
  `recharge_amount`  decimal(14,2)   NOT NULL DEFAULT 0.00                       COMMENT '充值本金金额',
  `gift_amount`      decimal(14,2)   NOT NULL DEFAULT 0.00                       COMMENT '赠送金额',
  `gift_point`       decimal(14,2)   NOT NULL DEFAULT 0.00                       COMMENT '赠送积分',
  `gift_coupon_id`   bigint unsigned NOT NULL DEFAULT 0                          COMMENT '赠送优惠券模板ID，0=无 [FK→mkt_coupon_template.id]',
  `pay_method_id`    bigint unsigned NOT NULL DEFAULT 0                          COMMENT '付款方式ID [FK→cfg_payment_method.id]',
  `pay_code`         varchar(32)     NOT NULL DEFAULT ''                         COMMENT '付款方式编码：CASH现金 WECHAT微信 ALIPAY支付宝 BANK银行卡 MEMBER储值 CREDIT挂账 OTHER其他',
  `pay_amount`       decimal(14,2)   NOT NULL DEFAULT 0.00                       COMMENT '实付金额',
  `pay_status`       tinyint unsigned NOT NULL DEFAULT 0                         COMMENT '支付状态：0未支付 1支付中 2已支付 3部分退款 4全额退款 5支付失败',
  `trade_no`         varchar(64)     NOT NULL DEFAULT ''                         COMMENT '第三方支付交易号',
  `cashier_id`       bigint unsigned NOT NULL DEFAULT 0                          COMMENT '收银员用户ID [FK→emp_user.id]',
  `shift_id`         bigint unsigned NOT NULL DEFAULT 0                          COMMENT '交班记录ID，0=未关联 [FK→fin_shift.id]',
  `device_id`        bigint unsigned NOT NULL DEFAULT 0                          COMMENT '操作设备ID，0=未关联（对应 dev_device.id）',
  `recharge_at`      datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP          COMMENT '充值时间',
  `biz_date`         date            NOT NULL DEFAULT '1970-01-01'               COMMENT '营业日期',
  `refund_status`    tinyint unsigned NOT NULL DEFAULT 0                         COMMENT '退款状态：0无退款 1退款中 2已退款 3退款失败',
  `refund_amount`    decimal(14,2)   NOT NULL DEFAULT 0.00                       COMMENT '已退款金额',
  `commission_amount` decimal(14,2)  NOT NULL DEFAULT 0.00                       COMMENT '本次充值提成金额',
  `status`           tinyint unsigned NOT NULL DEFAULT 1                         COMMENT '状态：0已作废 1正常',
  `remark`           varchar(255)    NOT NULL DEFAULT ''                         COMMENT '备注',
  `created_by`       bigint unsigned NOT NULL DEFAULT 0                          COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`       datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP          COMMENT '创建时间',
  `updated_by`       bigint unsigned NOT NULL DEFAULT 0                          COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`       datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`       tinyint unsigned NOT NULL DEFAULT 0                         COMMENT '删除标记：0否 1是',
  `version`          int unsigned    NOT NULL DEFAULT 0                          COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_recharge_no` (`tenant_id`,`recharge_no`),
  KEY `idx_member` (`tenant_id`,`member_id`,`recharge_at`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_biz` (`tenant_id`,`store_id`,`biz_date`),
  KEY `idx_cashier` (`tenant_id`,`cashier_id`),
  KEY `idx_rule_coupon` (`tenant_id`,`rule_id`,`gift_coupon_id`),
  KEY `idx_pay_shift` (`tenant_id`,`pay_method_id`,`shift_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='会员充值订单';

-- -----------------------------------------------------------------------------
-- 13. mbr_recharge_commission 充值提成规则（门店级）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mbr_recharge_commission` (
  `id`               bigint unsigned NOT NULL AUTO_INCREMENT                     COMMENT '主键ID',
  `tenant_id`        bigint unsigned NOT NULL                                    COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`         bigint unsigned NOT NULL DEFAULT 0                          COMMENT '门店ID，0=全部门店 [FK→org_store.id]',
  `rule_name`        varchar(64)     NOT NULL                                    COMMENT '规则名称',
  `calc_type`        tinyint unsigned NOT NULL DEFAULT 1                         COMMENT '计算方式：1固定额 2按比例',
  `commission_value` decimal(14,2)   NOT NULL DEFAULT 0.00                       COMMENT '提成值：固定额单位为元；比例时存百分比（5.00 表示 5%）',
  `commission_rate`  decimal(9,6)    NOT NULL DEFAULT 0.000000                   COMMENT '提成比例，0.050000 表示 5%（calc_type=2 时生效）',
  `apply_role`       varchar(128)    NOT NULL DEFAULT ''                         COMMENT '适用角色ID集合，逗号分隔，空=全部角色',
  `max_commission_amount` decimal(14,2) NOT NULL DEFAULT 0.00                    COMMENT '单笔提成上限，0=不限',
  `valid_from`       date            NOT NULL DEFAULT '1970-01-01'               COMMENT '规则生效开始日，1970-01-01 表示不限',
  `valid_to`         date            NOT NULL DEFAULT '1970-01-01'               COMMENT '规则生效结束日，1970-01-01 表示不限',
  `sort_no`          int unsigned    NOT NULL DEFAULT 0                          COMMENT '排序号，越小越优先',
  `status`           tinyint unsigned NOT NULL DEFAULT 1                         COMMENT '状态：0停用 1启用',
  `remark`           varchar(255)    NOT NULL DEFAULT ''                         COMMENT '备注',
  `created_by`       bigint unsigned NOT NULL DEFAULT 0                          COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`       datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP          COMMENT '创建时间',
  `updated_by`       bigint unsigned NOT NULL DEFAULT 0                          COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`       datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`       tinyint unsigned NOT NULL DEFAULT 0                         COMMENT '删除标记：0否 1是',
  `version`          int unsigned    NOT NULL DEFAULT 0                          COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_rule` (`tenant_id`,`store_id`,`status`,`sort_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='充值提成规则';

-- -----------------------------------------------------------------------------
-- 14. mbr_point_rule 消费积分规则（门店级）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mbr_point_rule` (
  `id`                bigint unsigned NOT NULL AUTO_INCREMENT                    COMMENT '主键ID',
  `tenant_id`         bigint unsigned NOT NULL                                   COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`          bigint unsigned NOT NULL DEFAULT 0                         COMMENT '门店ID，0=全部门店 [FK→org_store.id]',
  `rule_name`         varchar(64)     NOT NULL                                   COMMENT '规则名称',
  `calc_type`         tinyint unsigned NOT NULL DEFAULT 1                        COMMENT '计算方式：1每元 2每单 3按菜品',
  `point_value`       decimal(14,2)   NOT NULL DEFAULT 0.00                      COMMENT '积分值：每元/每单获得积分数（calc_type=3 时为菜品固定积分）',
  `point_rate`        decimal(9,6)    NOT NULL DEFAULT 1.000000                  COMMENT '积分倍率，1.000000 表示 1 倍',
  `min_amount`        decimal(14,2)   NOT NULL DEFAULT 0.00                      COMMENT '参与计算的订单最低金额，0=不限',
  `max_point`         decimal(14,2)   NOT NULL DEFAULT 0.00                      COMMENT '单笔订单积分上限，0=不限',
  `apply_scope`       tinyint unsigned NOT NULL DEFAULT 1                        COMMENT '适用范围：1全部订单 2指定菜品 3指定分类 4指定会员等级',
  `exclude_json`      json            DEFAULT NULL                               COMMENT '排除范围JSON（排除菜品/分类/活动）',
  `valid_from`        date            NOT NULL DEFAULT '1970-01-01'              COMMENT '规则生效开始日，1970-01-01 表示不限',
  `valid_to`          date            NOT NULL DEFAULT '1970-01-01'              COMMENT '规则生效结束日，1970-01-01 表示不限',
  `sort_no`           int unsigned    NOT NULL DEFAULT 0                         COMMENT '排序号，越小越优先',
  `status`            tinyint unsigned NOT NULL DEFAULT 1                        COMMENT '状态：0停用 1启用',
  `remark`            varchar(255)    NOT NULL DEFAULT ''                        COMMENT '备注',
  `created_by`        bigint unsigned NOT NULL DEFAULT 0                         COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`        datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP         COMMENT '创建时间',
  `updated_by`        bigint unsigned NOT NULL DEFAULT 0                         COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`        datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`        tinyint unsigned NOT NULL DEFAULT 0                        COMMENT '删除标记：0否 1是',
  `version`           int unsigned    NOT NULL DEFAULT 0                         COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_rule` (`tenant_id`,`store_id`,`status`,`sort_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='消费积分规则';

-- -----------------------------------------------------------------------------
-- 15. mbr_consume_log 会员消费明细（门店级，不可变流水）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mbr_consume_log` (
  `id`                 bigint unsigned NOT NULL AUTO_INCREMENT                   COMMENT '主键ID',
  `tenant_id`          bigint unsigned NOT NULL                                  COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`           bigint unsigned NOT NULL DEFAULT 0                        COMMENT '门店ID [FK→org_store.id]',
  `member_id`          bigint unsigned NOT NULL                                  COMMENT '会员ID [FK→mbr_info.id]',
  `order_id`           bigint unsigned NOT NULL DEFAULT 0                        COMMENT '关联订单ID [FK→ord_order.id]',
  `order_no`           varchar(32)     NOT NULL DEFAULT ''                       COMMENT '关联订单号',
  `order_type`         tinyint unsigned NOT NULL DEFAULT 1                       COMMENT '订单类型：1堂食 2外卖 3团购核销 4零售外带 5自助餐',
  `member_card_no`     varchar(32)     NOT NULL DEFAULT ''                       COMMENT '消费会员卡号快照',
  `consume_amount`     decimal(14,2)   NOT NULL DEFAULT 0.00                     COMMENT '消费金额（订单应收）',
  `discount_amount`    decimal(14,2)   NOT NULL DEFAULT 0.00                     COMMENT '会员优惠金额（会员价/会员折扣）',
  `actual_amount`      decimal(14,2)   NOT NULL DEFAULT 0.00                     COMMENT '实付金额',
  `point_gain`         decimal(14,2)   NOT NULL DEFAULT 0.00                     COMMENT '本次获得积分',
  `point_used`         decimal(14,2)   NOT NULL DEFAULT 0.00                     COMMENT '本次使用积分（积分抵扣）',
  `point_deduct_amount` decimal(14,2)  NOT NULL DEFAULT 0.00                     COMMENT '积分抵扣金额',
  `balance_pay_amount` decimal(14,2)   NOT NULL DEFAULT 0.00                     COMMENT '储值本金支付金额',
  `gift_pay_amount`    decimal(14,2)   NOT NULL DEFAULT 0.00                     COMMENT '赠送金支付金额',
  `pay_method_id`      bigint unsigned NOT NULL DEFAULT 0                        COMMENT '主付款方式ID [FK→cfg_payment_method.id]',
  `pay_code`           varchar(32)     NOT NULL DEFAULT ''                       COMMENT '主付款方式编码：CASH现金 WECHAT微信 ALIPAY支付宝 BANK银行卡 MEMBER储值 CREDIT挂账 GROUPON团购券 OTHER其他',
  `cashier_id`         bigint unsigned NOT NULL DEFAULT 0                        COMMENT '收银员用户ID [FK→emp_user.id]',
  `shift_id`           bigint unsigned NOT NULL DEFAULT 0                        COMMENT '交班记录ID，0=未关联 [FK→fin_shift.id]',
  `biz_date`           date            NOT NULL DEFAULT '1970-01-01'             COMMENT '营业日期',
  `consume_at`         datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP        COMMENT '消费时间',
  `remark`             varchar(255)    NOT NULL DEFAULT ''                       COMMENT '备注',
  `created_by`         bigint unsigned NOT NULL DEFAULT 0                        COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`         datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP        COMMENT '创建时间',
  `updated_by`         bigint unsigned NOT NULL DEFAULT 0                        COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`         datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`         tinyint unsigned NOT NULL DEFAULT 0                       COMMENT '删除标记：0否 1是',
  PRIMARY KEY (`id`),
  KEY `idx_member` (`tenant_id`,`member_id`,`consume_at`),
  KEY `idx_order` (`tenant_id`,`order_id`),
  KEY `idx_biz` (`tenant_id`,`store_id`,`biz_date`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_pay_shift` (`tenant_id`,`pay_method_id`,`shift_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='会员消费明细（不可变流水）';

-- =============================================================================
-- 18-mbr.sql 结束（15 张表）
-- =============================================================================
