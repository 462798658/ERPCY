-- =====================================================================
-- 文件：20-inv.sql
-- 用途：连锁餐饮 SaaS 收银后台 —— 库存域（inv_）数据库 DDL 脚本
-- 域  ：库存（原料类型、原料档案、菜品原料BOM、供应商、仓库、库存设置、实时库存、
--        批次库存、出入库流水、库存单据主/明细、单据关联、原料采购价格）
-- 表数量：13
-- 依赖：sys_tenant(id)、org_store(id)、emp_user(id)、dish_unit(id)、dish_info(id)、dish_sku(id)、
--       ord_order(id)，仅以注释标注关系，不建物理外键
-- 规范：遵循《00-设计规范与表清单.md》§2 命名规范、§3 公共字段、§4 数据类型、
--       §5 外键策略（[FK→表.列] 注释 + 必建索引，不声明物理外键）、§6 全局枚举、§7.11 表清单
-- 环境：MySQL 8.0.32+ / InnoDB / utf8mb4 / utf8mb4_0900_ai_ci / ROW_FORMAT=DYNAMIC
-- 生成日期：2026-12-12
-- 说明：本脚本只含建表语句，不含 INSERT 数据、不含物理外键约束
-- =====================================================================

SET NAMES utf8mb4;

-- ---------------------------------------------------------------------
-- 1. inv_material_type 原料类型
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `inv_material_type` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `type_no`             varchar(32)     NOT NULL DEFAULT ''     COMMENT '类型编码，租户内唯一',
  `type_name`           varchar(64)     NOT NULL DEFAULT ''     COMMENT '类型名称，如 蔬菜、肉类、干货、调味料',
  `parent_id`           bigint unsigned NOT NULL DEFAULT 0      COMMENT '父类型ID，0=顶级类型 [FK→inv_material_type.id]',
  `level`               tinyint unsigned NOT NULL DEFAULT 1      COMMENT '层级：1一级 2二级 3三级',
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
  UNIQUE KEY `uk_type_no` (`tenant_id`,`type_no`),
  KEY `idx_parent` (`tenant_id`,`parent_id`,`sort_no`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='原料类型';

-- ---------------------------------------------------------------------
-- 2. inv_material 原料档案
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `inv_material` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `material_no`         varchar(32)     NOT NULL DEFAULT ''     COMMENT '原料编码，租户内唯一',
  `material_name`       varchar(128)    NOT NULL DEFAULT ''     COMMENT '原料名称',
  `type_id`             bigint unsigned NOT NULL DEFAULT 0      COMMENT '原料类型ID [FK→inv_material_type.id]',
  `unit_id`             bigint unsigned NOT NULL DEFAULT 0      COMMENT '计量单位ID [FK→dish_unit.id]',
  `spec`                varchar(64)     NOT NULL DEFAULT ''     COMMENT '规格，如 500g/袋、10kg/箱',
  `barcode`             varchar(64)     NOT NULL DEFAULT ''     COMMENT '条码',
  `storage_type`        tinyint unsigned NOT NULL DEFAULT 1      COMMENT '存储条件：1常温 2冷藏 3冷冻',
  `cost_price`          decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '参考成本单价（元），0=未维护',
  `safety_qty`          decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '安全库存（预警下限）',
  `max_qty`             decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '最高库存（预警上限），0=不限',
  `shelf_life_days`     int unsigned    NOT NULL DEFAULT 0      COMMENT '保质期天数，0=不限',
  `is_batch_manage`     tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否批次管理：0否 1是（启用后出入库须登记批次）',
  `supplier_id`         bigint unsigned NOT NULL DEFAULT 0      COMMENT '默认供应商ID，0=未指定 [FK→inv_supplier.id]',
  `image_url`           varchar(255)    NOT NULL DEFAULT ''     COMMENT '原料图片URL',
  `status`              tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_material_no` (`tenant_id`,`material_no`),
  KEY `idx_type` (`tenant_id`,`type_id`,`status`),
  KEY `idx_unit` (`tenant_id`,`unit_id`),
  KEY `idx_supplier` (`tenant_id`,`supplier_id`),
  KEY `idx_barcode` (`tenant_id`,`barcode`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='原料档案';

-- ---------------------------------------------------------------------
-- 3. inv_dish_material 菜品原料配置（BOM）
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `inv_dish_material` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部统一BOM [FK→org_store.id]',
  `dish_id`             bigint unsigned NOT NULL DEFAULT 0      COMMENT '菜品ID [FK→dish_info.id]',
  `sku_id`              bigint unsigned NOT NULL DEFAULT 0      COMMENT '菜品规格ID，0=菜品维度 [FK→dish_sku.id]',
  `material_id`         bigint unsigned NOT NULL DEFAULT 0      COMMENT '原料ID [FK→inv_material.id]',
  `qty`                 decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '单份用量（按 material 单位计）',
  `unit_id`             bigint unsigned NOT NULL DEFAULT 0      COMMENT '用量单位ID [FK→dish_unit.id]',
  `loss_rate`           decimal(9,6)    NOT NULL DEFAULT 0.000000 COMMENT '损耗率（0.050000=5%），理论用量=用量×(1+损耗率)',
  `is_main`             tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否主料：0否 1是',
  `status`              tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_dish_material` (`tenant_id`,`store_id`,`dish_id`,`sku_id`,`material_id`),
  KEY `idx_material` (`tenant_id`,`material_id`,`store_id`),
  KEY `idx_unit` (`tenant_id`,`unit_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='菜品原料配置（BOM）';

-- ---------------------------------------------------------------------
-- 4. inv_supplier 供应商档案
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `inv_supplier` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `supplier_no`         varchar(32)     NOT NULL DEFAULT ''     COMMENT '供应商编码，租户内唯一',
  `supplier_name`       varchar(128)    NOT NULL DEFAULT ''     COMMENT '供应商名称',
  `contact_name`        varchar(64)     NOT NULL DEFAULT ''     COMMENT '联系人姓名',
  `contact_phone`       varchar(32)     NOT NULL DEFAULT ''     COMMENT '联系人手机号',
  `address`             varchar(255)    NOT NULL DEFAULT ''     COMMENT '供应商地址',
  `settle_type`         tinyint unsigned NOT NULL DEFAULT 1      COMMENT '结算方式：1现结 2周结 3月结 4货到付款',
  `credit_days`         int unsigned    NOT NULL DEFAULT 0      COMMENT '账期天数，0=无账期',
  `bank_name`           varchar(64)     NOT NULL DEFAULT ''     COMMENT '开户银行',
  `bank_account`        varchar(64)     NOT NULL DEFAULT ''     COMMENT '银行账号',
  `social_credit_code`  varchar(32)     NOT NULL DEFAULT ''     COMMENT '统一社会信用代码',
  `status`              tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_supplier_no` (`tenant_id`,`supplier_no`),
  KEY `idx_name` (`tenant_id`,`supplier_name`),
  KEY `idx_status` (`tenant_id`,`status`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='供应商档案';

-- ---------------------------------------------------------------------
-- 5. inv_warehouse 仓库档案
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `inv_warehouse` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '所属门店ID [FK→org_store.id]',
  `warehouse_no`        varchar(32)     NOT NULL DEFAULT ''     COMMENT '仓库编码，门店内唯一',
  `warehouse_name`      varchar(64)     NOT NULL DEFAULT ''     COMMENT '仓库名称',
  `warehouse_type`      tinyint unsigned NOT NULL DEFAULT 1      COMMENT '仓库类型：1主仓 2副仓 3中央厨房 4冷冻库 5其他',
  `manager_id`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '仓库负责人用户ID，0=未指定 [FK→emp_user.id]',
  `address`             varchar(255)    NOT NULL DEFAULT ''     COMMENT '仓库地址',
  `is_default`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否默认仓库：0否 1是（门店仅一个默认仓）',
  `status`              tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_warehouse_no` (`tenant_id`,`store_id`,`warehouse_no`),
  KEY `idx_store` (`tenant_id`,`store_id`,`status`,`is_default`),
  KEY `idx_manager` (`tenant_id`,`manager_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='仓库档案';

-- ---------------------------------------------------------------------
-- 6. inv_setting 库存设置
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `inv_setting` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID [FK→org_store.id]',
  `default_warehouse_id` bigint unsigned NOT NULL DEFAULT 0      COMMENT '默认出入库仓库ID [FK→inv_warehouse.id]',
  `deduct_mode`         tinyint unsigned NOT NULL DEFAULT 2      COMMENT '扣减时机：1出品扣减 2结账扣减 3日结扣减',
  `is_negative_allowed` tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否允许负库存：0否 1是',
  `cost_method`         tinyint unsigned NOT NULL DEFAULT 1      COMMENT '成本核算方法：1移动加权平均 2先进先出 3固定成本',
  `auto_purchase_enable` tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否启用自动补货建议：0否 1是',
  `check_cycle`         tinyint unsigned NOT NULL DEFAULT 3      COMMENT '盘点周期：0不定期 1每日 2每周 3每月 4每季度',
  `last_check_date`     date            NOT NULL DEFAULT '1970-01-01' COMMENT '最近盘点日期',
  `setting_json`        json            DEFAULT NULL            COMMENT '其他库存扩展配置JSON（预警规则、审批流、过账策略）',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_store_setting` (`tenant_id`,`store_id`),
  KEY `idx_warehouse` (`tenant_id`,`default_warehouse_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='库存设置';

-- ---------------------------------------------------------------------
-- 7. inv_stock 实时库存
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `inv_stock` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID [FK→org_store.id]',
  `warehouse_id`        bigint unsigned NOT NULL DEFAULT 0      COMMENT '仓库ID [FK→inv_warehouse.id]',
  `material_id`         bigint unsigned NOT NULL DEFAULT 0      COMMENT '原料ID [FK→inv_material.id]',
  `stock_qty`           decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '账面库存数量',
  `lock_qty`            decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '锁定数量（已占用未出库）',
  `available_qty`       decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '可用数量=stock_qty-lock_qty',
  `cost_price`          decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '当前成本单价（元）',
  `stock_amount`        decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '库存金额（元）=stock_qty×cost_price',
  `last_in_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '最近入库时间',
  `last_out_at`         datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '最近出库时间',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_wh_material` (`tenant_id`,`warehouse_id`,`material_id`),
  KEY `idx_material` (`tenant_id`,`store_id`,`material_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='实时库存';

-- ---------------------------------------------------------------------
-- 8. inv_stock_batch 批次库存
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `inv_stock_batch` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID [FK→org_store.id]',
  `warehouse_id`        bigint unsigned NOT NULL DEFAULT 0      COMMENT '仓库ID [FK→inv_warehouse.id]',
  `material_id`         bigint unsigned NOT NULL DEFAULT 0      COMMENT '原料ID [FK→inv_material.id]',
  `batch_no`            varchar(64)     NOT NULL DEFAULT ''     COMMENT '批次号，仓库+原料内唯一',
  `production_date`     date            NOT NULL DEFAULT '1970-01-01' COMMENT '生产日期',
  `expire_date`         date            NOT NULL DEFAULT '1970-01-01' COMMENT '到期日期',
  `in_qty`              decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '入库数量',
  `remain_qty`          decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '剩余数量',
  `cost_price`          decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '批次成本单价（元）',
  `supplier_id`         bigint unsigned NOT NULL DEFAULT 0      COMMENT '供应商ID，0=未指定 [FK→inv_supplier.id]',
  `in_bill_id`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '入库单据ID [FK→inv_bill.id]',
  `batch_status`        tinyint unsigned NOT NULL DEFAULT 1      COMMENT '批次状态：0已耗尽 1在库 2已过期 3已冻结',
  `in_at`               datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '入库时间',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_batch` (`tenant_id`,`warehouse_id`,`material_id`,`batch_no`),
  KEY `idx_material` (`tenant_id`,`store_id`,`material_id`,`expire_date`),
  KEY `idx_expire` (`tenant_id`,`store_id`,`expire_date`,`batch_status`),
  KEY `idx_bill` (`tenant_id`,`in_bill_id`),
  KEY `idx_supplier` (`tenant_id`,`supplier_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='批次库存';

-- ---------------------------------------------------------------------
-- 9. inv_stock_log 出入库流水
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `inv_stock_log` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID [FK→org_store.id]',
  `warehouse_id`        bigint unsigned NOT NULL DEFAULT 0      COMMENT '仓库ID [FK→inv_warehouse.id]',
  `material_id`         bigint unsigned NOT NULL DEFAULT 0      COMMENT '原料ID [FK→inv_material.id]',
  `batch_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '批次ID，0=非批次管理 [FK→inv_stock_batch.id]',
  `bill_id`             bigint unsigned NOT NULL DEFAULT 0      COMMENT '库存单据ID，0=订单直接扣减 [FK→inv_bill.id]',
  `bill_no`             varchar(32)     NOT NULL DEFAULT ''     COMMENT '库存单据号，空=无单据',
  `bill_type`           tinyint unsigned NOT NULL DEFAULT 0      COMMENT '单据类型：0订单扣减 10盘点 20采购 21采购退货 30转仓 40领用 50报损 60调整 70成本变更 80调拨 81调拨差异 90要货',
  `biz_type`            tinyint unsigned NOT NULL DEFAULT 1      COMMENT '业务类型：1采购入库 2采购退货出库 3转仓出库 4转仓入库 5领用出库 6报损出库 7盘盈入库 8盘亏出库 9调整 10调拨出库 11调拨入库 12成本变更 13出品扣减 14退货回库 15撤销回滚',
  `change_qty`          decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '变动数量，入库为正 出库为负',
  `before_qty`          decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '变动前库存数量',
  `after_qty`           decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '变动后库存数量',
  `cost_price`          decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '本次变动成本单价（元）',
  `change_amount`       decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '变动金额（元），正负与数量一致',
  `order_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '关联订单ID，出品扣减时使用 [FK→ord_order.id]',
  `biz_date`            date            NOT NULL DEFAULT '1970-01-01' COMMENT '业务日期（营业日），分表与报表必带条件',
  `biz_at`              datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '业务发生时间',
  `operator_id`         bigint unsigned NOT NULL DEFAULT 0      COMMENT '操作人用户ID，0=系统 [FK→emp_user.id]',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_material_date` (`tenant_id`,`store_id`,`material_id`,`biz_date`),
  KEY `idx_bill_no` (`tenant_id`,`bill_no`),
  KEY `idx_bill` (`tenant_id`,`bill_id`,`biz_date`),
  KEY `idx_wh` (`tenant_id`,`warehouse_id`,`biz_date`),
  KEY `idx_batch` (`tenant_id`,`batch_id`),
  KEY `idx_order` (`tenant_id`,`order_id`),
  KEY `idx_operator` (`tenant_id`,`operator_id`,`biz_at`),
  KEY `idx_time` (`tenant_id`,`store_id`,`biz_date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='出入库流水';

-- ---------------------------------------------------------------------
-- 10. inv_bill 库存单据主表
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `inv_bill` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID [FK→org_store.id]',
  `bill_no`             varchar(32)     NOT NULL DEFAULT ''     COMMENT '库存单据号，租户内唯一',
  `bill_type`           tinyint unsigned NOT NULL DEFAULT 10     COMMENT '单据类型：10盘点 20采购 21采购退货 30转仓 40领用 50报损 60调整 70成本变更 80调拨 81调拨差异 90要货',
  `bill_date`           date            NOT NULL DEFAULT '1970-01-01' COMMENT '单据业务日期（营业日）',
  `warehouse_id`        bigint unsigned NOT NULL DEFAULT 0      COMMENT '发生仓库ID（出库仓/盘点仓/收货仓） [FK→inv_warehouse.id]',
  `target_warehouse_id` bigint unsigned NOT NULL DEFAULT 0      COMMENT '目标仓库ID，转仓/调拨时使用，0=无 [FK→inv_warehouse.id]',
  `supplier_id`         bigint unsigned NOT NULL DEFAULT 0      COMMENT '供应商ID，采购/采购退货时使用，0=无 [FK→inv_supplier.id]',
  `total_qty`           decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '单据总数量',
  `total_amount`        decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '单据总金额（元）',
  `total_diff_qty`      decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '差异总数量（盘点/调拨差异汇总）',
  `total_diff_amount`   decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '差异总金额（元）',
  `bill_status`         tinyint unsigned NOT NULL DEFAULT 0      COMMENT '单据状态：0草稿 1待审核 2已审核(已过账) 3已驳回 4已作废',
  `source_type`         tinyint unsigned NOT NULL DEFAULT 0      COMMENT '来源类型：0手工录入 1订单出品 2要货申请 3采购订单 4调拨申请 5盘点任务 6批量导入',
  `source_id`           bigint unsigned NOT NULL DEFAULT 0      COMMENT '来源单据ID，0=无',
  `apply_user_id`       bigint unsigned NOT NULL DEFAULT 0      COMMENT '制单人用户ID [FK→emp_user.id]',
  `apply_at`            datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '提交审核时间',
  `audit_user_id`       bigint unsigned NOT NULL DEFAULT 0      COMMENT '审核人用户ID，0=未审核 [FK→emp_user.id]',
  `audit_at`            datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '审核时间',
  `post_at`             datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '过账时间（审核通过并写入流水的时间）',
  `biz_extra_json`      json            DEFAULT NULL            COMMENT '类型差异扩展JSON（盘点说明、调拨原因、采购税率、要货期望到货日等）',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_bill_no` (`tenant_id`,`bill_no`),
  KEY `idx_type_date` (`tenant_id`,`store_id`,`bill_type`,`bill_date`),
  KEY `idx_warehouse` (`tenant_id`,`warehouse_id`,`bill_date`),
  KEY `idx_target_warehouse` (`tenant_id`,`target_warehouse_id`,`bill_date`),
  KEY `idx_supplier` (`tenant_id`,`supplier_id`,`bill_date`),
  KEY `idx_status` (`tenant_id`,`store_id`,`bill_status`,`bill_date`),
  KEY `idx_source` (`tenant_id`,`source_type`,`source_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='库存单据主表';

-- ---------------------------------------------------------------------
-- 11. inv_bill_item 库存单据明细
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `inv_bill_item` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID [FK→org_store.id]',
  `bill_id`             bigint unsigned NOT NULL DEFAULT 0      COMMENT '库存单据ID [FK→inv_bill.id]',
  `material_id`         bigint unsigned NOT NULL DEFAULT 0      COMMENT '原料ID [FK→inv_material.id]',
  `material_no`         varchar(32)     NOT NULL DEFAULT ''     COMMENT '原料编码快照',
  `material_name`       varchar(128)    NOT NULL DEFAULT ''     COMMENT '原料名称快照',
  `batch_no`            varchar(64)     NOT NULL DEFAULT ''     COMMENT '批次号，批次管理原料必填',
  `unit_id`             bigint unsigned NOT NULL DEFAULT 0      COMMENT '计量单位ID [FK→dish_unit.id]',
  `bill_qty`            decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '单据数量（账面数量/申请数量）',
  `actual_qty`          decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '实盘/实收数量',
  `diff_qty`            decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '差异数量=actual_qty-bill_qty',
  `cost_price`          decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '成本单价（元）',
  `amount`              decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '金额（元）=actual_qty×cost_price',
  `diff_amount`         decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '差异金额（元）=diff_qty×cost_price',
  `production_date`     date            NOT NULL DEFAULT '1970-01-01' COMMENT '生产日期，批次管理时使用',
  `expire_date`         date            NOT NULL DEFAULT '1970-01-01' COMMENT '到期日期，批次管理时使用',
  `reason`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '差异/报损/调整原因',
  `sort_no`             int unsigned    NOT NULL DEFAULT 0      COMMENT '明细排序号',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  KEY `idx_bill` (`tenant_id`,`bill_id`,`sort_no`),
  KEY `idx_material` (`tenant_id`,`material_id`),
  KEY `idx_unit` (`tenant_id`,`unit_id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='库存单据明细';

-- ---------------------------------------------------------------------
-- 12. inv_bill_relation 库存单据关联
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `inv_bill_relation` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID [FK→org_store.id]',
  `bill_id`             bigint unsigned NOT NULL DEFAULT 0      COMMENT '主单据ID [FK→inv_bill.id]',
  `rel_bill_id`         bigint unsigned NOT NULL DEFAULT 0      COMMENT '关联单据ID [FK→inv_bill.id]',
  `rel_bill_no`         varchar(32)     NOT NULL DEFAULT ''     COMMENT '关联单据号快照',
  `rel_type`            tinyint unsigned NOT NULL DEFAULT 1      COMMENT '关联类型：1采购退货 2调拨差异 3要货转采购 4领用转出库',
  `rel_amount`          decimal(14,2)   NOT NULL DEFAULT 0.00   COMMENT '关联金额（元）',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_bill_rel` (`tenant_id`,`bill_id`,`rel_bill_id`,`rel_type`),
  KEY `idx_rel_bill` (`tenant_id`,`rel_bill_id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='库存单据关联';

-- ---------------------------------------------------------------------
-- 13. inv_purchase_price 原料采购价格
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `inv_purchase_price` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `supplier_id`         bigint unsigned NOT NULL DEFAULT 0      COMMENT '供应商ID [FK→inv_supplier.id]',
  `material_id`         bigint unsigned NOT NULL DEFAULT 0      COMMENT '原料ID [FK→inv_material.id]',
  `last_price`          decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '最近采购单价（元）',
  `avg_price`           decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '平均采购单价（元）',
  `min_price`           decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '历史最低采购单价（元）',
  `max_price`           decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '历史最高采购单价（元）',
  `last_qty`            decimal(12,4)   NOT NULL DEFAULT 0.0000 COMMENT '最近采购数量',
  `purchase_times`      int unsigned    NOT NULL DEFAULT 0      COMMENT '累计采购次数',
  `last_purchase_at`    datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '最近采购时间',
  `last_bill_id`        bigint unsigned NOT NULL DEFAULT 0      COMMENT '最近采购单据ID [FK→inv_bill.id]',
  `last_bill_no`        varchar(32)     NOT NULL DEFAULT ''     COMMENT '最近采购单据号快照',
  `remark`              varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_supplier_material` (`tenant_id`,`supplier_id`,`material_id`),
  KEY `idx_material` (`tenant_id`,`material_id`,`last_purchase_at`),
  KEY `idx_bill` (`tenant_id`,`last_bill_id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='原料采购价格';
