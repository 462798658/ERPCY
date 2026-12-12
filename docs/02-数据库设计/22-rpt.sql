-- =====================================================================
-- 文件：22-rpt.sql
-- 用途：连锁餐饮 SaaS 收银后台 —— 报表汇总域（rpt_）数据库 DDL 脚本
-- 域  ：报表汇总（门店经营日报、门店分时经营、菜品销售日报、支付方式日报、
--        会员经营日报、库存日结存）
-- 表数量：6
-- 依赖：sys_tenant(id)、org_store(id)、dish_info(id)、dish_sku(id)、dish_category(id)、
--       cfg_payment_method(id)、inv_warehouse(id)、inv_material(id)、dish_unit(id)，
--       仅以注释标注关系，不建物理外键
-- 规范：遵循《00-设计规范与表清单.md》§2 命名规范、§3 公共字段（汇总表以 stat_date/stat_hour
--       为唯一键组成，不含 created_by/updated_by/version）、§4 数据类型、§5 外键策略、
--       §6 全局枚举、§7.13 表清单
-- 环境：MySQL 8.0.32+ / InnoDB / utf8mb4 / utf8mb4_0900_ai_ci / ROW_FORMAT=DYNAMIC
-- 生成日期：2026-12-12
-- 说明：本脚本只含建表语句，不含 INSERT 数据、不含物理外键约束；
--       rpt_* 表为预聚合结果，由定时任务从 ord_/inv_/mbr_ 等明细表汇总写入，可重算覆盖
-- =====================================================================

SET NAMES utf8mb4;

-- ---------------------------------------------------------------------
-- 1. rpt_daily_store 门店经营日报
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `rpt_daily_store` (
  `id`                      bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`               bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`                bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID [FK→org_store.id]',
  `stat_date`               date            NOT NULL DEFAULT '1970-01-01' COMMENT '统计日期（营业日）',
  `order_qty`               int unsigned    NOT NULL DEFAULT 0      COMMENT '订单量（已结账单数）',
  `dine_in_qty`             int unsigned    NOT NULL DEFAULT 0      COMMENT '堂食订单量',
  `takeout_qty`             int unsigned    NOT NULL DEFAULT 0      COMMENT '外卖订单量',
  `groupon_qty`             int unsigned    NOT NULL DEFAULT 0      COMMENT '团购核销订单量',
  `retail_qty`              int unsigned    NOT NULL DEFAULT 0      COMMENT '零售外带订单量',
  `buffet_qty`              int unsigned    NOT NULL DEFAULT 0      COMMENT '自助餐订单量',
  `cancel_order_qty`        int unsigned    NOT NULL DEFAULT 0      COMMENT '撤单量',
  `refund_order_qty`        int unsigned    NOT NULL DEFAULT 0      COMMENT '退款单量',
  `guest_qty`               int unsigned    NOT NULL DEFAULT 0      COMMENT '客流人数（就餐人数）',
  `table_qty`               int unsigned    NOT NULL DEFAULT 0      COMMENT '开台桌数',
  `turnover_rate`           decimal(9,6)    NOT NULL DEFAULT 0.000000 COMMENT '翻台率 = 开台桌数 / 可用桌台数',
  `avg_order_amount`        decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '客单价 = 营业额 / 订单量',
  `avg_guest_amount`        decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '人均消费 = 营业额 / 客流人数',
  `avg_table_amount`        decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '桌均价 = 营业额 / 开台桌数',
  `dish_sale_qty`           decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '菜品销售总份数（含套餐拆分）',
  `return_dish_qty`         decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '退菜总份数',
  `dish_amount`             decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '菜品金额合计',
  `package_amount`          decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '套餐金额合计',
  `surcharge_amount`        decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '附加费金额合计（茶位费/包间费等）',
  `service_fee_amount`      decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '服务费金额合计',
  `tax_amount`              decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '税额合计',
  `should_amount`           decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '应收金额合计',
  `sale_amount`             decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '营业额（含挂账，不含退款冲减）',
  `paid_amount`             decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '实收金额合计（不含挂账）',
  `net_amount`              decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '净营业额 = 营业额 - 退款金额',
  `refund_amount`           decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '退款金额合计',
  `discount_amount`         decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '优惠金额合计（折扣/券/抹零/会员优惠）',
  `coupon_amount`           decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '优惠券抵扣金额合计',
  `member_discount_amount`  decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '会员价优惠金额合计',
  `round_off_amount`        decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '抹零金额合计',
  `credit_amount`           decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '企业挂账金额合计',
  `cash_amount`             decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '现金收款金额',
  `wechat_amount`           decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '微信收款金额',
  `alipay_amount`           decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '支付宝收款金额',
  `bank_amount`             decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '银行卡收款金额',
  `balance_amount`          decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '会员储值消费金额',
  `groupon_amount`          decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '团购券核销金额',
  `online_amount`           decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '线上收款金额（非现金合计）',
  `cost_amount`             decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '营业成本合计',
  `gross_profit_amount`     decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '毛利额 = 营业额 - 优惠 - 成本',
  `gross_profit_rate`       decimal(9,6)    NOT NULL DEFAULT 0.000000 COMMENT '毛利率，0.550000=55%',
  `member_order_qty`        int unsigned    NOT NULL DEFAULT 0      COMMENT '会员订单量',
  `member_amount`           decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '会员消费金额',
  `member_order_rate`       decimal(9,6)    NOT NULL DEFAULT 0.000000 COMMENT '会员订单占比，0.350000=35%',
  `new_member_qty`          int unsigned    NOT NULL DEFAULT 0      COMMENT '新增会员数',
  `active_member_qty`       int unsigned    NOT NULL DEFAULT 0      COMMENT '活跃会员数（当日有消费）',
  `recharge_qty`            int unsigned    NOT NULL DEFAULT 0      COMMENT '充值笔数',
  `recharge_amount`         decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '充值金额合计',
  `consume_balance_amount`  decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '储值消费扣减金额',
  `coupon_used_qty`         int unsigned    NOT NULL DEFAULT 0      COMMENT '优惠券核销张数',
  `point_gain`              bigint unsigned NOT NULL DEFAULT 0      COMMENT '当日发放积分',
  `point_used`              bigint unsigned NOT NULL DEFAULT 0      COMMENT '当日使用积分',
  `peak_hour`               tinyint unsigned NOT NULL DEFAULT 0     COMMENT '营业高峰时段（0~23），0=无数据',
  `stat_version`            int unsigned    NOT NULL DEFAULT 0      COMMENT '统计版本号，重算时自增',
  `remark`                  varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_at`              datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`              datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`              tinyint unsigned NOT NULL DEFAULT 0     COMMENT '删除标记：0否 1是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_store_date` (`tenant_id`,`store_id`,`stat_date`),
  KEY `idx_date` (`tenant_id`,`stat_date`),
  KEY `idx_store_month` (`tenant_id`,`store_id`,`stat_date`,`order_qty`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='门店经营日报';

-- ---------------------------------------------------------------------
-- 2. rpt_hourly_store 门店分时经营
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `rpt_hourly_store` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID [FK→org_store.id]',
  `stat_date`           date            NOT NULL DEFAULT '1970-01-01' COMMENT '统计日期（营业日）',
  `stat_hour`           tinyint unsigned NOT NULL DEFAULT 0     COMMENT '统计小时：0~23，跨天营业按实际钟点归集',
  `order_qty`           int unsigned    NOT NULL DEFAULT 0      COMMENT '订单量（已结账单数）',
  `dine_in_qty`         int unsigned    NOT NULL DEFAULT 0      COMMENT '堂食订单量',
  `takeout_qty`         int unsigned    NOT NULL DEFAULT 0      COMMENT '外卖订单量',
  `guest_qty`           int unsigned    NOT NULL DEFAULT 0      COMMENT '客流人数',
  `table_qty`           int unsigned    NOT NULL DEFAULT 0      COMMENT '开台桌数',
  `sale_amount`         decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '营业额（应收金额合计）',
  `paid_amount`         decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '实收金额合计',
  `refund_amount`       decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '退款金额合计',
  `discount_amount`     decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '优惠金额合计',
  `cost_amount`         decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '营业成本合计',
  `gross_profit_amount` decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '毛利额',
  `avg_order_amount`    decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '客单价 = 营业额 / 订单量',
  `is_peak`             tinyint unsigned NOT NULL DEFAULT 0     COMMENT '是否高峰时段：0否 1是',
  `stat_version`        int unsigned    NOT NULL DEFAULT 0      COMMENT '统计版本号，重算时自增',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0     COMMENT '删除标记：0否 1是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_store_hour` (`tenant_id`,`store_id`,`stat_date`,`stat_hour`),
  KEY `idx_date_hour` (`tenant_id`,`stat_date`,`stat_hour`),
  KEY `idx_store_date` (`tenant_id`,`store_id`,`stat_date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='门店分时经营';

-- ---------------------------------------------------------------------
-- 3. rpt_daily_dish 菜品销售日报
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `rpt_daily_dish` (
  `id`                    bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`             bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`              bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID [FK→org_store.id]',
  `stat_date`             date            NOT NULL DEFAULT '1970-01-01' COMMENT '统计日期（营业日）',
  `dish_id`               bigint unsigned NOT NULL DEFAULT 0      COMMENT '菜品ID [FK→dish_info.id]',
  `sku_id`                bigint unsigned NOT NULL DEFAULT 0      COMMENT '菜品规格ID，0=菜品维度（无规格） [FK→dish_sku.id]',
  `dish_no`               varchar(32)     NOT NULL DEFAULT ''     COMMENT '菜品编码快照',
  `dish_name`             varchar(128)    NOT NULL DEFAULT ''     COMMENT '菜品名称快照',
  `category_id`           bigint unsigned NOT NULL DEFAULT 0      COMMENT '菜品分类ID [FK→dish_category.id]',
  `category_name`         varchar(64)     NOT NULL DEFAULT ''     COMMENT '菜品分类名称快照',
  `order_qty`             int unsigned    NOT NULL DEFAULT 0      COMMENT '点购该菜品的订单量',
  `sale_qty`              decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '销售数量',
  `gift_qty`              decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '赠送数量',
  `return_qty`            decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '退菜数量',
  `net_qty`               decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '净销售数量 = 销售 - 退菜 - 赠送',
  `avg_price`             decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '实际成交均价 = 实收金额 / 净销售数量',
  `sale_amount`           decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '销售金额（原价合计）',
  `discount_amount`       decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '优惠分摊金额',
  `actual_amount`         decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '实收金额 = 销售金额 - 优惠金额',
  `cost_amount`           decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '成本金额',
  `gross_profit_amount`   decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '毛利额 = 实收金额 - 成本金额',
  `gross_profit_rate`     decimal(9,6)    NOT NULL DEFAULT 0.000000 COMMENT '毛利率，0.650000=65%',
  `rank_no`               int unsigned    NOT NULL DEFAULT 0      COMMENT '店内销量排名，0=未排名',
  `stat_version`          int unsigned    NOT NULL DEFAULT 0      COMMENT '统计版本号，重算时自增',
  `remark`                varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_at`            datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`            datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`            tinyint unsigned NOT NULL DEFAULT 0     COMMENT '删除标记：0否 1是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_store_dish` (`tenant_id`,`store_id`,`stat_date`,`dish_id`,`sku_id`),
  KEY `idx_dish_date` (`tenant_id`,`dish_id`,`stat_date`),
  KEY `idx_category_date` (`tenant_id`,`store_id`,`category_id`,`stat_date`),
  KEY `idx_store_date` (`tenant_id`,`store_id`,`stat_date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='菜品销售日报';

-- ---------------------------------------------------------------------
-- 4. rpt_daily_payment 支付方式日报
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `rpt_daily_payment` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID [FK→org_store.id]',
  `stat_date`           date            NOT NULL DEFAULT '1970-01-01' COMMENT '统计日期（营业日）',
  `pay_method_id`       bigint unsigned NOT NULL DEFAULT 0      COMMENT '付款方式ID [FK→cfg_payment_method.id]',
  `pay_code`            varchar(32)     NOT NULL DEFAULT ''     COMMENT '付款方式编码：CASH现金 WECHAT微信 ALIPAY支付宝 BANK银行卡 MEMBER会员储值 CREDIT企业挂账 GROUPON团购券 OTHER其他',
  `pay_name`            varchar(64)     NOT NULL DEFAULT ''     COMMENT '付款方式名称快照',
  `pay_type`            tinyint unsigned NOT NULL DEFAULT 9     COMMENT '付款方式类型：1现金 2扫码 3银行卡 4储值 5挂账 6团购 9其他',
  `order_qty`           int unsigned    NOT NULL DEFAULT 0      COMMENT '使用该支付方式的订单量',
  `pay_qty`             int unsigned    NOT NULL DEFAULT 0      COMMENT '支付笔数',
  `pay_amount`          decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '收款金额合计',
  `refund_amount`       decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '退款金额合计（正数）',
  `net_amount`          decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '净收金额 = 收款金额 - 退款金额',
  `fee_amount`          decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '渠道手续费合计（现金为0）',
  `settle_amount`       decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '应结算金额 = 净收金额 - 手续费',
  `check_amount`        decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '渠道对账核对金额，0=未核对',
  `diff_amount`         decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '对账差异金额 = 核对金额 - 净收金额',
  `amount_rate`         decimal(9,6)    NOT NULL DEFAULT 0.000000 COMMENT '金额占比（占当日实收），0.420000=42%',
  `stat_version`        int unsigned    NOT NULL DEFAULT 0      COMMENT '统计版本号，重算时自增',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0     COMMENT '删除标记：0否 1是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_store_pay` (`tenant_id`,`store_id`,`stat_date`,`pay_method_id`),
  KEY `idx_pay_date` (`tenant_id`,`pay_code`,`stat_date`),
  KEY `idx_store_date` (`tenant_id`,`store_id`,`stat_date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='支付方式日报';

-- ---------------------------------------------------------------------
-- 5. rpt_daily_member 会员经营日报
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `rpt_daily_member` (
  `id`                      bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`               bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`                bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID [FK→org_store.id]',
  `stat_date`               date            NOT NULL DEFAULT '1970-01-01' COMMENT '统计日期（营业日）',
  `total_member_qty`        int unsigned    NOT NULL DEFAULT 0      COMMENT '累计会员总数（截至当日）',
  `new_member_qty`          int unsigned    NOT NULL DEFAULT 0      COMMENT '新增会员数',
  `active_member_qty`       int unsigned    NOT NULL DEFAULT 0      COMMENT '活跃会员数（当日有消费）',
  `visit_member_qty`        int unsigned    NOT NULL DEFAULT 0      COMMENT '到店会员数（当日有到店行为）',
  `sleep_member_qty`        int unsigned    NOT NULL DEFAULT 0      COMMENT '沉睡会员唤醒数（当日唤醒且消费）',
  `member_order_qty`        int unsigned    NOT NULL DEFAULT 0      COMMENT '会员订单量',
  `member_amount`           decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '会员消费金额',
  `net_member_amount`       decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '会员消费净额（扣退款）',
  `member_order_rate`       decimal(9,6)    NOT NULL DEFAULT 0.000000 COMMENT '会员订单占比，0.350000=35%',
  `member_amount_rate`      decimal(9,6)    NOT NULL DEFAULT 0.000000 COMMENT '会员消费金额占比，0.400000=40%',
  `member_avg_amount`       decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '会员客单价 = 会员消费金额 / 会员订单量',
  `recharge_qty`            int unsigned    NOT NULL DEFAULT 0      COMMENT '充值笔数',
  `recharge_member_qty`     int unsigned    NOT NULL DEFAULT 0      COMMENT '充值会员数',
  `recharge_amount`         decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '充值本金金额',
  `gift_amount`             decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '充值赠送金额',
  `refund_recharge_amount`  decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '充值退款金额',
  `consume_balance_amount`  decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '储值消费扣减金额',
  `balance_amount`          decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '当日结余储值余额（含赠送）',
  `point_gain`              bigint unsigned NOT NULL DEFAULT 0      COMMENT '发放积分值',
  `point_used`              bigint unsigned NOT NULL DEFAULT 0      COMMENT '使用积分值',
  `point_expired`           bigint unsigned NOT NULL DEFAULT 0      COMMENT '过期积分值',
  `coupon_issued_qty`       int unsigned    NOT NULL DEFAULT 0      COMMENT '发放优惠券张数',
  `coupon_used_qty`         int unsigned    NOT NULL DEFAULT 0      COMMENT '核销优惠券张数',
  `coupon_amount`           decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '优惠券抵扣金额',
  `stat_version`            int unsigned    NOT NULL DEFAULT 0      COMMENT '统计版本号，重算时自增',
  `remark`                  varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_at`              datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`              datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`              tinyint unsigned NOT NULL DEFAULT 0     COMMENT '删除标记：0否 1是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_store_date` (`tenant_id`,`store_id`,`stat_date`),
  KEY `idx_date` (`tenant_id`,`stat_date`),
  KEY `idx_store_month` (`tenant_id`,`store_id`,`stat_date`,`member_amount`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='会员经营日报';

-- ---------------------------------------------------------------------
-- 6. rpt_daily_stock 库存日结存
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `rpt_daily_stock` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID [FK→org_store.id]',
  `warehouse_id`        bigint unsigned NOT NULL DEFAULT 0      COMMENT '仓库ID [FK→inv_warehouse.id]',
  `material_id`         bigint unsigned NOT NULL DEFAULT 0      COMMENT '原料ID [FK→inv_material.id]',
  `stat_date`           date            NOT NULL DEFAULT '1970-01-01' COMMENT '统计日期（库存日结存日）',
  `material_no`         varchar(32)     NOT NULL DEFAULT ''     COMMENT '原料编码快照',
  `material_name`       varchar(128)    NOT NULL DEFAULT ''     COMMENT '原料名称快照',
  `unit_id`             bigint unsigned NOT NULL DEFAULT 0      COMMENT '计量单位ID [FK→dish_unit.id]',
  `unit_name`           varchar(64)     NOT NULL DEFAULT ''     COMMENT '计量单位名称快照',
  `begin_qty`           decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '期初结存数量',
  `begin_amount`        decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '期初结存金额',
  `in_qty`              decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '入库数量合计',
  `in_amount`           decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '入库金额合计',
  `purchase_in_qty`     decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '采购入库数量',
  `transfer_in_qty`     decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '调拨/转仓入库数量',
  `out_qty`             decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '出库数量合计（正数）',
  `out_amount`          decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '出库金额合计',
  `consume_out_qty`     decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '出品消耗出库数量',
  `transfer_out_qty`    decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '调拨/领用出库数量',
  `loss_qty`            decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '报损数量',
  `loss_amount`         decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '报损金额',
  `check_qty`           decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '盘点实盘数量',
  `check_diff_qty`      decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '盘点差异数量 = 实盘 - 账面，正数盘盈 负数盘亏',
  `check_diff_amount`   decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '盘点差异金额',
  `end_qty`             decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '期末结存数量 = 期初 + 入库 - 出库 ± 盘点差异',
  `cost_price`          decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '期末移动加权成本单价',
  `stock_amount`        decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '期末结存金额 = 期末数量 × 成本单价',
  `safety_qty`          decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '安全库存数量快照，用于缺货预警',
  `is_low_stock`        tinyint unsigned NOT NULL DEFAULT 0     COMMENT '是否低于安全库存：0否 1是',
  `stat_version`        int unsigned    NOT NULL DEFAULT 0      COMMENT '统计版本号，重算时自增',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0     COMMENT '删除标记：0否 1是',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_wh_material` (`tenant_id`,`store_id`,`warehouse_id`,`material_id`,`stat_date`),
  KEY `idx_material_date` (`tenant_id`,`material_id`,`stat_date`),
  KEY `idx_store_date` (`tenant_id`,`store_id`,`stat_date`),
  KEY `idx_warehouse_date` (`tenant_id`,`warehouse_id`,`stat_date`),
  KEY `idx_unit` (`tenant_id`,`unit_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='库存日结存';
