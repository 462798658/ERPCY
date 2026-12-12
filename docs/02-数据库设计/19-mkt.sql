-- =====================================================================
-- 文件：19-mkt.sql
-- 用途：连锁餐饮 SaaS 收银后台 —— 营销域（mkt_）数据库 DDL 脚本
-- 域  ：营销（菜品促销活动、促销规则/适用范围/适用门店、促销核销记录、会员营销活动、
--        营销活动规则/执行记录、优惠券模板/实例/核销流水、积分商城商品/兑换订单/兑换流水）
-- 表数量：14
-- 依赖：sys_tenant(id)、org_store(id)、emp_user(id)、dish_category(id)、dish_info(id)、
--       dish_sku(id)、dish_package(id)、mbr_group(id)、ord_order(id)、cfg_payment_method(id)，
--       仅以注释标注关系，不建物理外键
-- 规范：遵循《00-设计规范与表清单.md》§2 命名规范、§3 公共字段、§4 数据类型、
--       §5 外键策略（[FK→表.列] 注释 + 必建索引，不声明物理外键）、§6 全局枚举、§7.10 表清单
-- 环境：MySQL 8.0.32+ / InnoDB / utf8mb4 / utf8mb4_0900_ai_ci / ROW_FORMAT=DYNAMIC
-- 生成日期：2026-12-12
-- 说明：本脚本只含建表语句，不含 INSERT 数据、不含物理外键约束
-- =====================================================================

SET NAMES utf8mb4;

-- ---------------------------------------------------------------------
-- 1. mkt_promotion 菜品促销活动
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mkt_promotion` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部统一创建并全域生效 [FK→org_store.id]',
  `promotion_no`        varchar(32)     NOT NULL DEFAULT ''     COMMENT '促销活动编码，租户内唯一',
  `promotion_name`      varchar(128)    NOT NULL DEFAULT ''     COMMENT '促销活动名称',
  `promotion_type`      tinyint unsigned NOT NULL DEFAULT 1      COMMENT '促销类型：1特价 2折扣 3满减 4满赠 5第N份 6买赠',
  `priority`            int unsigned    NOT NULL DEFAULT 0      COMMENT '优先级，数值越大越优先命中；同级按开始时间早者优先',
  `is_exclusive`        tinyint unsigned NOT NULL DEFAULT 1      COMMENT '是否互斥：0可与其他促销叠加 1互斥（一单只命中一个互斥促销）',
  `is_member_only`      tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否仅会员可享：0否 1是',
  `apply_scope`         tinyint unsigned NOT NULL DEFAULT 1      COMMENT '适用范围：1全部菜品 2指定分类 3指定菜品 4指定门店 5指定套餐（明细见 mkt_promotion_scope）',
  `start_at`            datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '活动开始时间',
  `end_at`              datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '活动结束时间',
  `week_days`           varchar(20)     NOT NULL DEFAULT ''     COMMENT '生效星期，1-7 逗号分隔，空=每日生效',
  `time_ranges`         varchar(255)    NOT NULL DEFAULT ''     COMMENT '生效时段，格式 HH:mm-HH:mm 逗号分隔，空=全天生效',
  `limit_qty_per_order` int unsigned    NOT NULL DEFAULT 0      COMMENT '每单最大优惠份数/次数，0=不限',
  `limit_qty_per_member` int unsigned    NOT NULL DEFAULT 0      COMMENT '每位会员活动期内最大优惠次数，0=不限',
  `total_use_qty`       int unsigned    NOT NULL DEFAULT 0      COMMENT '累计核销次数（由核销记录汇总）',
  `total_discount_amount` decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '累计优惠金额（元，由核销记录汇总）',
  `promotion_desc`      varchar(255)    NOT NULL DEFAULT ''     COMMENT '活动说明/前端展示文案',
  `audit_status`        tinyint unsigned NOT NULL DEFAULT 0      COMMENT '审核状态：0草稿 1待审核 2已审核 3已驳回 4已作废',
  `status`              tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_promotion_no` (`tenant_id`,`promotion_no`),
  KEY `idx_type_time` (`tenant_id`,`promotion_type`,`start_at`,`end_at`),
  KEY `idx_status` (`tenant_id`,`store_id`,`status`,`audit_status`,`start_at`),
  KEY `idx_priority` (`tenant_id`,`status`,`priority`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='菜品促销活动';

-- ---------------------------------------------------------------------
-- 2. mkt_promotion_rule 促销规则明细
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mkt_promotion_rule` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `promotion_id`        bigint unsigned NOT NULL DEFAULT 0      COMMENT '促销活动ID [FK→mkt_promotion.id]',
  `rule_level`          tinyint unsigned NOT NULL DEFAULT 1      COMMENT '规则层级：1满足条件 2优惠内容',
  `condition_type`      tinyint unsigned NOT NULL DEFAULT 1      COMMENT '条件类型：0无门槛 1满额 2满件 3满份',
  `condition_value`     decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '条件阈值：满额时为订单金额(元)，满件/满份时为数量',
  `discount_type`       tinyint unsigned NOT NULL DEFAULT 1      COMMENT '优惠类型：1特价 2折扣 3减额 4赠品 5第N份优惠 6买赠',
  `discount_value`      decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '优惠值：特价/减额时为金额(元)，折扣类型填0',
  `discount_rate`       decimal(9,6)    NOT NULL DEFAULT 0.000000 COMMENT '折扣率，仅折扣类型使用（0.900000=9折）',
  `max_discount_amount` decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '单次最大优惠金额（元），0=不限',
  `nth_min_qty`         decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '第N份/买赠起算份数，如 2=从第2份开始优惠',
  `gift_dish_id`        bigint unsigned NOT NULL DEFAULT 0      COMMENT '赠品菜品ID，满赠/买赠时使用 [FK→dish_info.id]',
  `gift_sku_id`         bigint unsigned NOT NULL DEFAULT 0      COMMENT '赠品规格ID，0=菜品默认规格 [FK→dish_sku.id]',
  `gift_qty`            decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '赠品数量',
  `sort_no`             int unsigned    NOT NULL DEFAULT 0      COMMENT '排序号，越小越先计算',
  `status`              tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  KEY `idx_promotion` (`tenant_id`,`promotion_id`,`rule_level`,`sort_no`),
  KEY `idx_gift_dish` (`tenant_id`,`gift_dish_id`),
  KEY `idx_gift_sku` (`tenant_id`,`gift_sku_id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='促销规则明细';

-- ---------------------------------------------------------------------
-- 3. mkt_promotion_scope 促销适用范围
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mkt_promotion_scope` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `promotion_id`        bigint unsigned NOT NULL DEFAULT 0      COMMENT '促销活动ID [FK→mkt_promotion.id]',
  `scope_type`          tinyint unsigned NOT NULL DEFAULT 4      COMMENT '范围类型：1分类 2菜品 3套餐 4全部',
  `target_id`           bigint unsigned NOT NULL DEFAULT 0      COMMENT '范围对象ID：scope_type=1→dish_category.id，=2→dish_info.id，=3→dish_package.id，=4固定0',
  `target_name`         varchar(128)    NOT NULL DEFAULT ''     COMMENT '范围对象名称快照（分类名/菜品名/套餐名）',
  `sort_no`             int unsigned    NOT NULL DEFAULT 0      COMMENT '排序号，越小越靠前',
  `status`              tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  KEY `idx_promotion` (`tenant_id`,`promotion_id`,`scope_type`),
  KEY `idx_target` (`tenant_id`,`scope_type`,`target_id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='促销适用范围';

-- ---------------------------------------------------------------------
-- 4. mkt_promotion_store 促销适用门店
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mkt_promotion_store` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '适用门店ID，0=全域（总部活动默认全部门店参与） [FK→org_store.id]',
  `promotion_id`        bigint unsigned NOT NULL DEFAULT 0      COMMENT '促销活动ID [FK→mkt_promotion.id]',
  `store_no`            varchar(32)     NOT NULL DEFAULT ''     COMMENT '门店编码快照',
  `store_name`          varchar(64)     NOT NULL DEFAULT ''     COMMENT '门店名称快照',
  `is_exclude`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否排除门店：0参与活动 1排除',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_promotion_store` (`tenant_id`,`promotion_id`,`store_id`),
  KEY `idx_store` (`tenant_id`,`store_id`,`promotion_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='促销适用门店';

-- ---------------------------------------------------------------------
-- 5. mkt_promotion_record 促销核销记录
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mkt_promotion_record` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID（订单所属门店） [FK→org_store.id]',
  `promotion_id`        bigint unsigned NOT NULL DEFAULT 0      COMMENT '促销活动ID [FK→mkt_promotion.id]',
  `rule_id`             bigint unsigned NOT NULL DEFAULT 0      COMMENT '命中的促销规则ID [FK→mkt_promotion_rule.id]',
  `promotion_type`      tinyint unsigned NOT NULL DEFAULT 1      COMMENT '促销类型快照：1特价 2折扣 3满减 4满赠 5第N份 6买赠',
  `promotion_name`      varchar(128)    NOT NULL DEFAULT ''     COMMENT '促销活动名称快照',
  `order_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '核销订单ID [FK→ord_order.id]',
  `order_no`            varchar(32)     NOT NULL DEFAULT ''     COMMENT '核销订单号快照',
  `order_item_id`       bigint unsigned NOT NULL DEFAULT 0      COMMENT '命中促销的订单明细ID，0=整单级 [FK→ord_order_item.id]',
  `member_id`           bigint unsigned NOT NULL DEFAULT 0      COMMENT '会员ID，0=非会员 [FK→mbr_info.id]',
  `discount_amount`     decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '本次优惠金额（元）',
  `gift_qty`            decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '赠品数量，0=无赠品',
  `gift_amount`         decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '赠品成本金额（元），用于毛利核算',
  `biz_date`            date            NOT NULL DEFAULT '1970-01-01' COMMENT '营业日（按门店营业日计算），促销效果统计必带条件',
  `used_at`             datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '核销时间',
  `is_reverse`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否已撤销：0否 1是（退菜/撤单/退款时标记）',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_promotion_date` (`tenant_id`,`store_id`,`promotion_id`,`biz_date`),
  KEY `idx_order` (`tenant_id`,`order_id`),
  KEY `idx_item` (`tenant_id`,`order_item_id`),
  KEY `idx_member` (`tenant_id`,`member_id`,`used_at`),
  KEY `idx_rule` (`tenant_id`,`rule_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='促销核销记录';

-- ---------------------------------------------------------------------
-- 6. mkt_activity 会员营销活动
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mkt_activity` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `activity_no`         varchar(32)     NOT NULL DEFAULT ''     COMMENT '活动编码，租户内唯一',
  `activity_name`       varchar(128)    NOT NULL DEFAULT ''     COMMENT '活动名称',
  `activity_type`       tinyint unsigned NOT NULL DEFAULT 1      COMMENT '活动类型：1生日礼 2新客礼 3沉睡唤醒 4消费返券 5储值营销 6会员日',
  `cycle_type`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '执行周期：0一次性 1每日 2每周 3每月 4每年（生日礼/会员日按年）',
  `start_at`            datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '活动开始时间',
  `end_at`              datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '活动结束时间',
  `send_time`           varchar(8)      NOT NULL DEFAULT ''     COMMENT '每日触发时间点 HH:mm，空=事件实时触发',
  `target_group_id`     bigint unsigned NOT NULL DEFAULT 0      COMMENT '目标会员分群ID，0=全部会员 [FK→mbr_group.id]',
  `trigger_json`        json            DEFAULT NULL            COMMENT '触发条件扩展JSON（如生日提前天数、沉睡天数、消费满额阈值）',
  `reward_json`         json            DEFAULT NULL            COMMENT '奖励内容扩展JSON（券模板、积分、余额、菜品的组合配置）',
  `send_channel`        tinyint unsigned NOT NULL DEFAULT 5      COMMENT '发放渠道：1短信 2小程序订阅消息 3公众号模板消息 4站内信 5券中心自动发放',
  `send_count`          int unsigned    NOT NULL DEFAULT 0      COMMENT '累计触达人数（冗余统计）',
  `success_count`       int unsigned    NOT NULL DEFAULT 0      COMMENT '发放成功人数（冗余统计）',
  `activity_desc`       varchar(255)    NOT NULL DEFAULT ''     COMMENT '活动说明/展示文案',
  `audit_status`        tinyint unsigned NOT NULL DEFAULT 0      COMMENT '审核状态：0草稿 1待审核 2已审核 3已驳回 4已作废',
  `status`              tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_activity_no` (`tenant_id`,`activity_no`),
  KEY `idx_type_time` (`tenant_id`,`activity_type`,`start_at`,`end_at`),
  KEY `idx_status` (`tenant_id`,`store_id`,`status`,`audit_status`,`start_at`),
  KEY `idx_group` (`tenant_id`,`target_group_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='会员营销活动';

-- ---------------------------------------------------------------------
-- 7. mkt_activity_rule 营销活动规则
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mkt_activity_rule` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `activity_id`         bigint unsigned NOT NULL DEFAULT 0      COMMENT '营销活动ID [FK→mkt_activity.id]',
  `rule_type`           tinyint unsigned NOT NULL DEFAULT 1      COMMENT '规则类型：1累计消费满额 2消费次数 3注册满天数 4生日当月 5沉睡天数 6储值满额 7会员等级 8指定分群',
  `rule_value`          varchar(255)    NOT NULL DEFAULT ''     COMMENT '规则取值：金额/次数/天数/等级ID，多值逗号分隔',
  `rule_json`           json            DEFAULT NULL            COMMENT '复合规则扩展JSON（多条件与或关系、时间窗口）',
  `reward_type`         tinyint unsigned NOT NULL DEFAULT 1      COMMENT '奖励类型：1优惠券 2积分 3余额 4菜品 5成长值',
  `reward_value`        decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '奖励值：积分数量/余额金额(元)/菜品份数',
  `reward_coupon_id`    bigint unsigned NOT NULL DEFAULT 0      COMMENT '奖励优惠券模板ID [FK→mkt_coupon_template.id]',
  `reward_dish_id`      bigint unsigned NOT NULL DEFAULT 0      COMMENT '奖励菜品ID，reward_type=4时使用 [FK→dish_info.id]',
  `max_send_qty`        int unsigned    NOT NULL DEFAULT 0      COMMENT '每人活动期内最大发放次数，0=不限',
  `sort_no`             int unsigned    NOT NULL DEFAULT 0      COMMENT '排序号，越小越先执行',
  `status`              tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  KEY `idx_activity` (`tenant_id`,`activity_id`,`rule_type`,`sort_no`),
  KEY `idx_coupon` (`tenant_id`,`reward_coupon_id`),
  KEY `idx_dish` (`tenant_id`,`reward_dish_id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='营销活动规则';

-- ---------------------------------------------------------------------
-- 8. mkt_activity_record 营销活动执行记录
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mkt_activity_record` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '发放门店ID [FK→org_store.id]',
  `activity_id`         bigint unsigned NOT NULL DEFAULT 0      COMMENT '营销活动ID [FK→mkt_activity.id]',
  `rule_id`             bigint unsigned NOT NULL DEFAULT 0      COMMENT '命中的活动规则ID [FK→mkt_activity_rule.id]',
  `member_id`           bigint unsigned NOT NULL DEFAULT 0      COMMENT '会员ID [FK→mbr_info.id]',
  `cycle_key`           varchar(32)     NOT NULL DEFAULT ''     COMMENT '周期标识，如 2026-12-12 / 2026-12 / ONCE，与活动+会员组成幂等键',
  `trigger_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '触发时间',
  `send_channel`        tinyint unsigned NOT NULL DEFAULT 5      COMMENT '发放渠道：1短信 2小程序订阅消息 3公众号模板消息 4站内信 5券中心自动发放',
  `reward_type`         tinyint unsigned NOT NULL DEFAULT 1      COMMENT '奖励类型：1优惠券 2积分 3余额 4菜品 5成长值',
  `reward_value`        decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '奖励值：积分数量/余额金额(元)/菜品份数',
  `coupon_id`           bigint unsigned NOT NULL DEFAULT 0      COMMENT '发放的优惠券实例ID，0=未发放券 [FK→mkt_coupon_instance.id]',
  `coupon_code`         varchar(32)     NOT NULL DEFAULT ''     COMMENT '发放券码快照',
  `order_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '关联订单ID，消费返券/储值营销时使用 [FK→ord_order.id]',
  `send_status`         tinyint unsigned NOT NULL DEFAULT 0      COMMENT '发放状态：0待发放 1发放中 2已发放 3发放失败 4已跳过',
  `send_at`             datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '发放完成时间',
  `fail_reason`         varchar(255)    NOT NULL DEFAULT ''     COMMENT '发放失败原因',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_activity_member_cycle` (`tenant_id`,`activity_id`,`member_id`,`cycle_key`),
  KEY `idx_member` (`tenant_id`,`member_id`,`trigger_at`),
  KEY `idx_status` (`tenant_id`,`store_id`,`send_status`,`trigger_at`),
  KEY `idx_order` (`tenant_id`,`order_id`),
  KEY `idx_coupon` (`tenant_id`,`coupon_id`),
  KEY `idx_rule` (`tenant_id`,`rule_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='营销活动执行记录';

-- ---------------------------------------------------------------------
-- 9. mkt_coupon_template 优惠券模板
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mkt_coupon_template` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `template_no`         varchar(32)     NOT NULL DEFAULT ''     COMMENT '券模板编码，租户内唯一',
  `template_name`       varchar(128)    NOT NULL DEFAULT ''     COMMENT '券模板名称',
  `coupon_type`         tinyint unsigned NOT NULL DEFAULT 1      COMMENT '券类型：1代金券 2折扣券 3兑换券 4菜品券 5套餐券',
  `face_value`          decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '券面额（元），折扣券填0',
  `discount_rate`       decimal(9,6)    NOT NULL DEFAULT 0.000000 COMMENT '折扣率，仅折扣券使用（0.900000=9折）',
  `threshold_amount`    decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '使用门槛金额（元），0=无门槛',
  `max_discount_amount` decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '折扣券单次最高优惠金额（元），0=不限',
  `exchange_dish_id`    bigint unsigned NOT NULL DEFAULT 0      COMMENT '兑换目标菜品ID，兑换券/菜品券使用 [FK→dish_info.id]',
  `exchange_qty`        decimal(12,4)   NOT NULL DEFAULT 1.0000 COMMENT '兑换菜品份数',
  `valid_type`          tinyint unsigned NOT NULL DEFAULT 1      COMMENT '有效期类型：1固定期 2领取后N天',
  `valid_from`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '有效期开始时间，valid_type=1时使用',
  `valid_to`            datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '有效期结束时间，valid_type=1时使用',
  `valid_days`          int unsigned    NOT NULL DEFAULT 0      COMMENT '领取后有效天数，valid_type=2时使用',
  `total_qty`           int unsigned    NOT NULL DEFAULT 0      COMMENT '发行总量，0=不限',
  `issued_qty`          int unsigned    NOT NULL DEFAULT 0      COMMENT '已发放数量',
  `used_qty`            int unsigned    NOT NULL DEFAULT 0      COMMENT '已核销数量',
  `receive_limit`       int unsigned    NOT NULL DEFAULT 1      COMMENT '每人限领张数，0=不限',
  `apply_scope_json`    json            DEFAULT NULL            COMMENT '适用范围JSON（分类ID、菜品ID、套餐ID、订单类型）',
  `apply_store_json`    json            DEFAULT NULL            COMMENT '适用门店ID集合JSON，NULL=全部门店',
  `is_stackable`        tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否可与其他优惠叠加：0否 1是',
  `template_desc`       varchar(255)    NOT NULL DEFAULT ''     COMMENT '券面说明/使用须知',
  `status`              tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_template_no` (`tenant_id`,`template_no`),
  KEY `idx_type_status` (`tenant_id`,`coupon_type`,`status`),
  KEY `idx_valid` (`tenant_id`,`valid_from`,`valid_to`),
  KEY `idx_exchange_dish` (`tenant_id`,`exchange_dish_id`),
  KEY `idx_status` (`tenant_id`,`store_id`,`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='优惠券模板';

-- ---------------------------------------------------------------------
-- 10. mkt_coupon_instance 会员优惠券实例
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mkt_coupon_instance` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '所属门店ID，0=总部发放的全域券 [FK→org_store.id]',
  `template_id`         bigint unsigned NOT NULL DEFAULT 0      COMMENT '优惠券模板ID [FK→mkt_coupon_template.id]',
  `template_no`         varchar(32)     NOT NULL DEFAULT ''     COMMENT '券模板编码快照',
  `coupon_name`         varchar(128)    NOT NULL DEFAULT ''     COMMENT '券名称快照',
  `coupon_type`         tinyint unsigned NOT NULL DEFAULT 1      COMMENT '券类型快照：1代金券 2折扣券 3兑换券 4菜品券 5套餐券',
  `coupon_code`         varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_as_cs NOT NULL DEFAULT ''     COMMENT '券码，租户内唯一，区分大小写',
  `member_id`           bigint unsigned NOT NULL DEFAULT 0      COMMENT '持券会员ID [FK→mbr_info.id]',
  `face_value`          decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '券面额（元）',
  `discount_rate`       decimal(9,6)    NOT NULL DEFAULT 0.000000 COMMENT '折扣率，仅折扣券使用（0.900000=9折）',
  `threshold_amount`    decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '使用门槛金额（元），0=无门槛',
  `max_discount_amount` decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '单次最高优惠金额（元），0=不限',
  `valid_from`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '生效时间',
  `valid_to`            datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '失效时间',
  `coupon_status`       tinyint unsigned NOT NULL DEFAULT 0      COMMENT '券状态：0未使用 1已使用 2已过期 3已作废 4已锁定',
  `order_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '核销订单ID，0=未核销 [FK→ord_order.id]',
  `used_at`             datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '核销时间',
  `use_store_id`        bigint unsigned NOT NULL DEFAULT 0      COMMENT '核销门店ID [FK→org_store.id]',
  `lock_at`             datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '锁定时间，coupon_status=4时有值',
  `source`              tinyint unsigned NOT NULL DEFAULT 1      COMMENT '发放来源：1会员领取 2后台发放 3积分购买 4营销活动赠送',
  `activity_id`         bigint unsigned NOT NULL DEFAULT 0      COMMENT '来源营销活动ID，0=非活动发放 [FK→mkt_activity.id]',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_coupon_code` (`tenant_id`,`coupon_code`),
  KEY `idx_member_status` (`tenant_id`,`member_id`,`coupon_status`,`valid_to`),
  KEY `idx_template` (`tenant_id`,`template_id`,`coupon_status`),
  KEY `idx_order` (`tenant_id`,`order_id`),
  KEY `idx_activity` (`tenant_id`,`activity_id`),
  KEY `idx_use_store` (`tenant_id`,`use_store_id`),
  KEY `idx_status_valid` (`tenant_id`,`coupon_status`,`valid_to`),
  KEY `idx_t_store` (`tenant_id`,`store_id`,`coupon_status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='会员优惠券实例';

-- ---------------------------------------------------------------------
-- 11. mkt_coupon_use_log 优惠券核销流水
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mkt_coupon_use_log` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '核销门店ID [FK→org_store.id]',
  `coupon_id`           bigint unsigned NOT NULL DEFAULT 0      COMMENT '优惠券实例ID [FK→mkt_coupon_instance.id]',
  `coupon_code`         varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_as_cs NOT NULL DEFAULT ''     COMMENT '券码快照，区分大小写',
  `template_id`         bigint unsigned NOT NULL DEFAULT 0      COMMENT '优惠券模板ID [FK→mkt_coupon_template.id]',
  `member_id`           bigint unsigned NOT NULL DEFAULT 0      COMMENT '持券会员ID [FK→mbr_info.id]',
  `order_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '核销订单ID [FK→ord_order.id]',
  `verify_code`         varchar(64)     NOT NULL DEFAULT ''     COMMENT '核销验证码/外部核销码，空=系统自动核销',
  `use_amount`          decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '核销优惠金额（元）',
  `use_type`            tinyint unsigned NOT NULL DEFAULT 1      COMMENT '使用类型：1下单抵扣 2手动核销',
  `use_status`          tinyint unsigned NOT NULL DEFAULT 1      COMMENT '核销状态：0核销中 1已核销 2已撤销',
  `operator_id`         bigint unsigned NOT NULL DEFAULT 0      COMMENT '操作人用户ID，0=系统 [FK→emp_user.id]',
  `used_at`             datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '核销时间',
  `biz_date`            date            NOT NULL DEFAULT '1970-01-01' COMMENT '营业日（按门店营业日计算）',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_coupon` (`tenant_id`,`coupon_id`,`used_at`),
  KEY `idx_order` (`tenant_id`,`order_id`),
  KEY `idx_member` (`tenant_id`,`member_id`,`used_at`),
  KEY `idx_time` (`tenant_id`,`store_id`,`used_at`),
  KEY `idx_verify_code` (`tenant_id`,`verify_code`),
  KEY `idx_template` (`tenant_id`,`template_id`),
  KEY `idx_operator` (`tenant_id`,`operator_id`,`used_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='优惠券核销流水';

-- ---------------------------------------------------------------------
-- 12. mkt_mall_goods 积分商城商品
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mkt_mall_goods` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `goods_no`            varchar(32)     NOT NULL DEFAULT ''     COMMENT '商品编码，租户内唯一',
  `goods_name`          varchar(128)    NOT NULL DEFAULT ''     COMMENT '商品名称',
  `goods_type`          tinyint unsigned NOT NULL DEFAULT 1      COMMENT '商品类型：1实物 2券 3菜品',
  `goods_desc`          varchar(255)    NOT NULL DEFAULT ''     COMMENT '商品描述',
  `image_url`           varchar(255)    NOT NULL DEFAULT ''     COMMENT '商品图片URL',
  `point_price`         int unsigned    NOT NULL DEFAULT 0      COMMENT '所需积分',
  `cash_price`          decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '需补差金额（元），0=纯积分兑换',
  `stock_qty`           int unsigned    NOT NULL DEFAULT 0      COMMENT '可兑换库存数量，0=不限',
  `exchanged_qty`       int unsigned    NOT NULL DEFAULT 0      COMMENT '已兑换数量',
  `limit_per_member`    int unsigned    NOT NULL DEFAULT 0      COMMENT '每人限兑数量，0=不限',
  `coupon_template_id`  bigint unsigned NOT NULL DEFAULT 0      COMMENT '关联优惠券模板ID，goods_type=2时使用 [FK→mkt_coupon_template.id]',
  `dish_id`             bigint unsigned NOT NULL DEFAULT 0      COMMENT '关联菜品ID，goods_type=3时使用 [FK→dish_info.id]',
  `sort_no`             int unsigned    NOT NULL DEFAULT 0      COMMENT '排序号，越小越靠前',
  `start_at`            datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '上架开始时间',
  `end_at`              datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '下架时间',
  `status`              tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_goods_no` (`tenant_id`,`goods_no`),
  KEY `idx_type_status` (`tenant_id`,`goods_type`,`status`,`sort_no`),
  KEY `idx_time` (`tenant_id`,`start_at`,`end_at`),
  KEY `idx_coupon` (`tenant_id`,`coupon_template_id`),
  KEY `idx_dish` (`tenant_id`,`dish_id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='积分商城商品';

-- ---------------------------------------------------------------------
-- 13. mkt_mall_order 积分兑换订单
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mkt_mall_order` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '兑换门店ID [FK→org_store.id]',
  `mall_order_no`       varchar(32)     NOT NULL DEFAULT ''     COMMENT '兑换订单号，租户内唯一',
  `member_id`           bigint unsigned NOT NULL DEFAULT 0      COMMENT '兑换会员ID [FK→mbr_info.id]',
  `goods_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '积分商城商品ID [FK→mkt_mall_goods.id]',
  `goods_no`            varchar(32)     NOT NULL DEFAULT ''     COMMENT '商品编码快照',
  `goods_name`          varchar(128)    NOT NULL DEFAULT ''     COMMENT '商品名称快照',
  `goods_type`          tinyint unsigned NOT NULL DEFAULT 1      COMMENT '商品类型快照：1实物 2券 3菜品',
  `qty`                 int unsigned    NOT NULL DEFAULT 1      COMMENT '兑换数量',
  `point_amount`        int unsigned    NOT NULL DEFAULT 0      COMMENT '消耗积分数量',
  `cash_amount`         decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '补差金额（元），0=纯积分兑换',
  `pay_method_id`       bigint unsigned NOT NULL DEFAULT 0      COMMENT '补差支付方式ID [FK→cfg_payment_method.id]',
  `exchange_status`     tinyint unsigned NOT NULL DEFAULT 0      COMMENT '兑换状态：0待支付 1待发货 2已发货 3已完成 4已取消 5已退款',
  `receiver_name`       varchar(64)     NOT NULL DEFAULT ''     COMMENT '收货人姓名',
  `receiver_phone`      varchar(32)     NOT NULL DEFAULT ''     COMMENT '收货人手机号',
  `receiver_address`    varchar(255)    NOT NULL DEFAULT ''     COMMENT '收货地址',
  `express_company`     varchar(64)     NOT NULL DEFAULT ''     COMMENT '快递公司',
  `express_no`          varchar(64)     NOT NULL DEFAULT ''     COMMENT '快递单号',
  `exchanged_at`        datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '兑换下单时间',
  `finished_at`         datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '完成时间',
  `cancel_reason`       varchar(255)    NOT NULL DEFAULT ''     COMMENT '取消/退款原因',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_mall_order_no` (`tenant_id`,`mall_order_no`),
  KEY `idx_member` (`tenant_id`,`member_id`,`exchanged_at`),
  KEY `idx_goods` (`tenant_id`,`goods_id`,`exchange_status`),
  KEY `idx_status` (`tenant_id`,`store_id`,`exchange_status`,`exchanged_at`),
  KEY `idx_pay_method` (`tenant_id`,`pay_method_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='积分兑换订单';

-- ---------------------------------------------------------------------
-- 14. mkt_mall_exchange_log 积分兑换流水
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `mkt_mall_exchange_log` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `mall_order_id`       bigint unsigned NOT NULL DEFAULT 0      COMMENT '积分兑换订单ID [FK→mkt_mall_order.id]',
  `mall_order_no`       varchar(32)     NOT NULL DEFAULT ''     COMMENT '兑换订单号快照',
  `member_id`           bigint unsigned NOT NULL DEFAULT 0      COMMENT '会员ID [FK→mbr_info.id]',
  `goods_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '积分商城商品ID [FK→mkt_mall_goods.id]',
  `goods_name`          varchar(128)    NOT NULL DEFAULT ''     COMMENT '商品名称快照',
  `point_change`        int             NOT NULL DEFAULT 0      COMMENT '积分变动值，负数为扣减 正数为返还',
  `before_point`        int unsigned    NOT NULL DEFAULT 0      COMMENT '变动前积分余额',
  `after_point`         int unsigned    NOT NULL DEFAULT 0      COMMENT '变动后积分余额',
  `oper_type`           tinyint unsigned NOT NULL DEFAULT 1      COMMENT '操作类型：1兑换扣减 2取消返还',
  `operator_id`         bigint unsigned NOT NULL DEFAULT 0      COMMENT '操作人用户ID，0=系统 [FK→emp_user.id]',
  `oper_at`             datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '操作时间',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_member` (`tenant_id`,`member_id`,`oper_at`),
  KEY `idx_mall_order` (`tenant_id`,`mall_order_id`),
  KEY `idx_goods` (`tenant_id`,`goods_id`,`oper_at`),
  KEY `idx_operator` (`tenant_id`,`operator_id`,`oper_at`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='积分兑换流水';
