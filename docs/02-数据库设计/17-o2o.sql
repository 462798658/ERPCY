-- =============================================================================
-- 文件：17-o2o.sql
-- 用途：连锁餐饮 SaaS 收银后台 —— 外卖与团购域数据库表结构（DDL）
-- 域：o2o_ 外卖平台 / 平台对接配置 / 店铺绑定 / 商品映射 / 外卖订单 / 团购核销 / 平台结算对账
-- 表数量：13
-- 加载顺序：8（依赖 10-sys.sql、11-org.sql、12-emp.sql、16-ord.sql）
-- 生成日期：2026-12-12
-- 设计依据：00-设计规范与表清单.md §2 命名规范 / §3 公共字段 / §4 数据类型 / §5 外键策略 / §6 全局枚举
-- 说明：
--   1. 全部建表语句均带 IF NOT EXISTS 防重复执行，引擎 InnoDB，utf8mb4 / utf8mb4_0900_ai_ci / ROW_FORMAT=DYNAMIC；
--   2. 不声明 FOREIGN KEY 物理约束，表间关系由字段注释 [FK→表.列] + 必建索引表达（见规范 §5.2）；
--   3. o2o_platform 为平台级表（无 tenant_id）；o2o_callback_log 为租户级；其余表为门店级；
--   4. 金额 decimal(14,2)、单价/数量 decimal(12,4)、比率 decimal(9,6)、状态/类型 tinyint unsigned；
--   5. 脚本不含 INSERT 语句。
-- =============================================================================

SET NAMES utf8mb4;

-- -----------------------------------------------------------------------------
-- 1. o2o_platform 外卖平台（平台级基础表）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `o2o_platform` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT                  COMMENT '主键ID',
  `platform_code`       varchar(32)     NOT NULL                                 COMMENT '平台编码：MEITUAN美团 DOUYIN抖音 ELEME饿了么',
  `platform_name`       varchar(64)     NOT NULL                                 COMMENT '平台名称',
  `platform_type`       tinyint unsigned NOT NULL DEFAULT 0                      COMMENT '平台类型：1外卖到家 2到店团购 3外卖+团购 9其他',
  `api_type`            tinyint unsigned NOT NULL DEFAULT 0                      COMMENT '接口类型：1美团开放平台 2抖音开放平台 3饿了么开放平台 9其他自建',
  `api_url`             varchar(255)    NOT NULL DEFAULT ''                      COMMENT '开放平台接口网关地址',
  `auth_url`            varchar(255)    NOT NULL DEFAULT ''                      COMMENT '授权/换取令牌地址',
  `order_prefix`        varchar(16)     NOT NULL DEFAULT ''                      COMMENT '平台订单号前缀，用于识别与补录',
  `icon_url`            varchar(255)    NOT NULL DEFAULT ''                      COMMENT '平台图标地址',
  `doc_url`             varchar(255)    NOT NULL DEFAULT ''                      COMMENT '开放平台文档地址',
  `support_takeout`     tinyint unsigned NOT NULL DEFAULT 0                      COMMENT '是否支持外卖业务：0否 1是',
  `support_groupon`     tinyint unsigned NOT NULL DEFAULT 0                      COMMENT '是否支持团购业务：0否 1是',
  `support_self_pickup` tinyint unsigned NOT NULL DEFAULT 0                      COMMENT '是否支持到店自提：0否 1是',
  `sort_no`             int unsigned     NOT NULL DEFAULT 0                      COMMENT '排序号，越小越靠前',
  `status`              tinyint unsigned NOT NULL DEFAULT 1                      COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)     NOT NULL DEFAULT ''                     COMMENT '备注',
  `created_by`          bigint unsigned  NOT NULL DEFAULT 0                      COMMENT '创建人用户ID（平台用户） [FK→sys_platform_user.id]',
  `created_at`          datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP      COMMENT '创建时间',
  `updated_by`          bigint unsigned  NOT NULL DEFAULT 0                      COMMENT '更新人用户ID（平台用户） [FK→sys_platform_user.id]',
  `updated_at`          datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0                      COMMENT '删除标记：0否 1是',
  `version`             int unsigned     NOT NULL DEFAULT 0                      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_platform_code` (`platform_code`),
  KEY `idx_status_sort` (`status`,`sort_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='外卖平台（平台级基础表）';

-- -----------------------------------------------------------------------------
-- 2. o2o_platform_config 平台对接配置（租户级，密钥加密存储）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `o2o_platform_config` (
  `id`                    bigint unsigned NOT NULL AUTO_INCREMENT                COMMENT '主键ID',
  `tenant_id`             bigint unsigned NOT NULL                               COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`              bigint unsigned NOT NULL DEFAULT 0                     COMMENT '门店ID，0=租户级（本表固定0） [FK→org_store.id]',
  `platform_code`         varchar(32)     NOT NULL                               COMMENT '平台编码：MEITUAN美团 DOUYIN抖音 ELEME饿了么',
  `config_name`           varchar(64)     NOT NULL DEFAULT ''                    COMMENT '配置名称，便于多套配置区分',
  `app_key`               varchar(128)    NOT NULL DEFAULT ''                    COMMENT '平台应用AppKey/AppId（明文）',
  `app_secret_cipher`     varchar(512)    NOT NULL DEFAULT ''                    COMMENT '平台应用密钥（密文存储，AES-256 加密，禁止明文落库）',
  `sign_key_cipher`       varchar(512)    NOT NULL DEFAULT ''                    COMMENT '签名密钥/回调验签Key（密文存储，AES-256 加密）',
  `token`                 varchar(512)    NOT NULL DEFAULT ''                    COMMENT '访问令牌AccessToken（授权换取，建议加密存储）',
  `refresh_token_cipher`  varchar(512)    NOT NULL DEFAULT ''                    COMMENT '刷新令牌RefreshToken（密文存储，AES-256 加密）',
  `token_expire_at`       datetime        NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '令牌过期时间，1970-01-01 表示未授权',
  `last_auth_at`          datetime        NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '最近一次授权成功时间，1970-01-01 表示未授权',
  `notify_url`            varchar(255)    NOT NULL DEFAULT ''                    COMMENT '平台回调通知地址',
  `api_version`           varchar(16)     NOT NULL DEFAULT ''                    COMMENT '接口版本号',
  `is_sandbox`            tinyint unsigned NOT NULL DEFAULT 0                    COMMENT '是否沙箱环境：0生产 1沙箱',
  `bind_shop_qty`         int unsigned    NOT NULL DEFAULT 0                     COMMENT '已绑定店铺数量（冗余统计）',
  `status`                tinyint unsigned NOT NULL DEFAULT 1                    COMMENT '状态：0停用 1启用',
  `remark`                varchar(255)    NOT NULL DEFAULT ''                    COMMENT '备注',
  `created_by`            bigint unsigned NOT NULL DEFAULT 0                     COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`            datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP     COMMENT '创建时间',
  `updated_by`            bigint unsigned NOT NULL DEFAULT 0                     COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`            datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`            tinyint unsigned NOT NULL DEFAULT 0                    COMMENT '删除标记：0否 1是',
  `version`               int unsigned    NOT NULL DEFAULT 0                     COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_platform` (`tenant_id`,`platform_code`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_status` (`tenant_id`,`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='平台对接配置（租户级，密钥加密存储）';

-- -----------------------------------------------------------------------------
-- 3. o2o_shop_bind 平台店铺绑定（门店级）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `o2o_shop_bind` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT                  COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                                 COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0                       COMMENT '门店ID [FK→org_store.id]',
  `platform_code`       varchar(32)     NOT NULL                                 COMMENT '平台编码：MEITUAN美团 DOUYIN抖音 ELEME饿了么',
  `platform_shop_id`    varchar(64)     NOT NULL                                 COMMENT '平台店铺ID（平台侧门店唯一标识）',
  `platform_shop_name`  varchar(128)    NOT NULL DEFAULT ''                      COMMENT '平台店铺名称',
  `platform_shop_url`   varchar(255)    NOT NULL DEFAULT ''                      COMMENT '平台店铺链接',
  `bind_status`         tinyint unsigned NOT NULL DEFAULT 0                      COMMENT '绑定状态：0未绑定 1已绑定 2已解绑 3授权过期 4绑定异常',
  `authorize_at`        datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'   COMMENT '平台授权时间，1970-01-01 表示未授权',
  `expire_at`           datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'   COMMENT '授权到期时间，1970-01-01 表示长期有效',
  `unbind_at`           datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'   COMMENT '解绑时间，1970-01-01 表示未解绑',
  `is_auto_accept`      tinyint unsigned NOT NULL DEFAULT 0                      COMMENT '是否自动接单：0否 1是',
  `is_auto_print`       tinyint unsigned NOT NULL DEFAULT 0                      COMMENT '是否自动打印小票：0否 1是',
  `is_auto_sync_goods`  tinyint unsigned NOT NULL DEFAULT 0                      COMMENT '是否自动同步菜品：0否 1是',
  `business_hour_json`  json            DEFAULT NULL                             COMMENT '平台营业时间配置JSON',
  `last_sync_at`        datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'   COMMENT '最近一次同步时间，1970-01-01 表示未同步',
  `status`              tinyint unsigned NOT NULL DEFAULT 1                      COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)    NOT NULL DEFAULT ''                      COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0                       COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP       COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0                       COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0                      COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0                       COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_shop` (`tenant_id`,`platform_code`,`platform_shop_id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_bind` (`tenant_id`,`store_id`,`bind_status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='平台店铺绑定';

-- -----------------------------------------------------------------------------
-- 4. o2o_goods_mapping 平台商品映射（门店级）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `o2o_goods_mapping` (
  `id`                  bigint unsigned NOT NULL AUTO_INCREMENT                  COMMENT '主键ID',
  `tenant_id`           bigint unsigned NOT NULL                                 COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned NOT NULL DEFAULT 0                       COMMENT '门店ID [FK→org_store.id]',
  `platform_code`       varchar(32)     NOT NULL                                 COMMENT '平台编码：MEITUAN美团 DOUYIN抖音 ELEME饿了么',
  `platform_shop_id`    varchar(64)     NOT NULL DEFAULT ''                      COMMENT '平台店铺ID（平台侧店铺标识，对应 o2o_shop_bind.platform_shop_id）',
  `platform_dish_id`    varchar(64)     NOT NULL                                 COMMENT '平台商品ID（平台侧SPU）',
  `platform_sku_id`     varchar(64)     NOT NULL DEFAULT ''                      COMMENT '平台规格ID（平台侧SKU，空表示无规格）',
  `platform_dish_name`  varchar(128)    NOT NULL DEFAULT ''                      COMMENT '平台商品名称',
  `platform_price`      decimal(12,4)   NOT NULL DEFAULT 0.0000                  COMMENT '平台售价',
  `dish_id`             bigint unsigned NOT NULL DEFAULT 0                       COMMENT '本地菜品ID [FK→dish_info.id]',
  `sku_id`              bigint unsigned NOT NULL DEFAULT 0                       COMMENT '本地菜品规格ID [FK→dish_sku.id]',
  `dish_name`           varchar(128)    NOT NULL DEFAULT ''                      COMMENT '本地菜品名称快照',
  `local_price`         decimal(12,4)   NOT NULL DEFAULT 0.0000                  COMMENT '本地售价',
  `diff_price`          decimal(14,2)   NOT NULL DEFAULT 0.00                    COMMENT '平台价与本地价差额，正数表示平台价高',
  `is_auto_sync`        tinyint unsigned NOT NULL DEFAULT 0                      COMMENT '是否价格库存自动同步：0否 1是',
  `mapping_status`      tinyint unsigned NOT NULL DEFAULT 1                      COMMENT '映射状态：0未映射 1已映射 2映射失效 3平台已下架',
  `last_sync_at`        datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'   COMMENT '最近一次同步时间，1970-01-01 表示未同步',
  `status`              tinyint unsigned NOT NULL DEFAULT 1                      COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)    NOT NULL DEFAULT ''                      COMMENT '备注',
  `created_by`          bigint unsigned NOT NULL DEFAULT 0                       COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP       COMMENT '创建时间',
  `updated_by`          bigint unsigned NOT NULL DEFAULT 0                       COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0                      COMMENT '删除标记：0否 1是',
  `version`             int unsigned    NOT NULL DEFAULT 0                       COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_platform_dish` (`tenant_id`,`store_id`,`platform_code`,`platform_dish_id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_dish` (`tenant_id`,`dish_id`),
  KEY `idx_sku` (`tenant_id`,`sku_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='平台商品映射';

-- -----------------------------------------------------------------------------
-- 5. o2o_order 外卖订单（门店级）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `o2o_order` (
  `id`                    bigint unsigned NOT NULL AUTO_INCREMENT                COMMENT '主键ID',
  `tenant_id`             bigint unsigned NOT NULL                               COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`              bigint unsigned NOT NULL DEFAULT 0                     COMMENT '门店ID [FK→org_store.id]',
  `order_no`              varchar(32)     NOT NULL                               COMMENT '内部订单号',
  `ord_order_id`          bigint unsigned NOT NULL DEFAULT 0                     COMMENT '关联内部主订单ID，0=未落单 [FK→ord_order.id]',
  `platform_code`         varchar(32)     NOT NULL                               COMMENT '平台编码：MEITUAN美团 DOUYIN抖音 ELEME饿了么',
  `platform_shop_id`      varchar(64)     NOT NULL DEFAULT ''                    COMMENT '平台店铺ID（平台侧店铺标识，对应 o2o_shop_bind.platform_shop_id）',
  `platform_order_no`     varchar(64)     NOT NULL                               COMMENT '平台订单号',
  `platform_status`       tinyint unsigned NOT NULL DEFAULT 0                    COMMENT '平台订单状态：0未知 10待接单 20已接单 30制作中 40待配送 50配送中 60已完成 70已取消 80已退款',
  `platform_status_text`  varchar(64)     NOT NULL DEFAULT ''                    COMMENT '平台原始状态文案，用于排查',
  `order_source`          tinyint unsigned NOT NULL DEFAULT 4                    COMMENT '订单来源（全局枚举）：1POS收银 2扫码点餐 3小程序 4美团 5抖音 6饿了么 7手工补录',
  `order_type`            tinyint unsigned NOT NULL DEFAULT 1                    COMMENT '订单类型：1外卖 2自提',
  `order_status`          tinyint unsigned NOT NULL DEFAULT 0                    COMMENT '外卖单状态：0待接单 1已接单 2制作中 3待配送 4配送中 5已完成 6已取消 7已退款',
  `pay_status`            tinyint unsigned NOT NULL DEFAULT 0                    COMMENT '支付状态：0未支付 1支付中 2已支付 3部分退款 4全额退款 5支付失败',
  `biz_date`              date            NOT NULL                               COMMENT '营业日期',
  `customer_name`         varchar(64)     NOT NULL DEFAULT ''                    COMMENT '顾客姓名（平台昵称脱敏后）',
  `customer_phone`        varchar(20)     NOT NULL DEFAULT ''                    COMMENT '顾客联系电话',
  `customer_address`      varchar(255)    NOT NULL DEFAULT ''                    COMMENT '顾客收货地址',
  `lng`                   decimal(10,7)   NOT NULL DEFAULT 0.0000000             COMMENT '收货地址经度',
  `lat`                   decimal(10,7)   NOT NULL DEFAULT 0.0000000             COMMENT '收货地址纬度',
  `tableware_qty`         int unsigned    NOT NULL DEFAULT 0                     COMMENT '餐具份数',
  `expect_time`           datetime        NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '预计送达/自提时间，1970-01-01 表示未指定',
  `delivery_type`         tinyint unsigned NOT NULL DEFAULT 1                    COMMENT '配送方式：1平台配送 2商家自配送 3到店自提',
  `delivery_fee`          decimal(14,2)   NOT NULL DEFAULT 0.00                  COMMENT '配送费（顾客承担部分）',
  `package_fee`           decimal(14,2)   NOT NULL DEFAULT 0.00                  COMMENT '打包费',
  `platform_discount`     decimal(14,2)   NOT NULL DEFAULT 0.00                  COMMENT '平台优惠金额（平台承担，含平台券/满减）',
  `merchant_discount`     decimal(14,2)   NOT NULL DEFAULT 0.00                  COMMENT '商家优惠金额（商家承担，含商家券/满减/赠品）',
  `total_amount`          decimal(14,2)   NOT NULL DEFAULT 0.00                  COMMENT '订单原始总额（含配送费与打包费）',
  `paid_amount`           decimal(14,2)   NOT NULL DEFAULT 0.00                  COMMENT '顾客实付金额',
  `commission_rate`       decimal(9,6)    NOT NULL DEFAULT 0.000000              COMMENT '平台抽佣比例，0.060000 表示 6%',
  `commission_amount`     decimal(14,2)   NOT NULL DEFAULT 0.00                  COMMENT '平台抽佣金额',
  `service_amount`        decimal(14,2)   NOT NULL DEFAULT 0.00                  COMMENT '平台服务费/技术服务费',
  `merchant_income_amount` decimal(14,2)  NOT NULL DEFAULT 0.00                  COMMENT '商家实收金额=顾客实付-平台抽佣-服务费+平台补贴',
  `refund_amount`         decimal(14,2)   NOT NULL DEFAULT 0.00                  COMMENT '已退款金额',
  `rider_name`            varchar(64)     NOT NULL DEFAULT ''                    COMMENT '骑手姓名',
  `rider_phone`           varchar(20)     NOT NULL DEFAULT ''                    COMMENT '骑手联系电话',
  `accepted_at`           datetime        NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '接单时间，1970-01-01 表示未接单',
  `finished_at`           datetime        NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '完成时间，1970-01-01 表示未完成',
  `cancel_at`             datetime        NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '取消时间，1970-01-01 表示未取消',
  `cancel_reason`         varchar(255)    NOT NULL DEFAULT ''                    COMMENT '取消原因',
  `is_reconciled`         tinyint unsigned NOT NULL DEFAULT 0                    COMMENT '是否已对账：0未对账 1已对账',
  `reconciled_at`         datetime        NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '对账时间，1970-01-01 表示未对账',
  `settlement_id`         bigint unsigned NOT NULL DEFAULT 0                     COMMENT '结算单ID，0=未结算 [FK→o2o_settlement.id]',
  `is_printed`            tinyint unsigned NOT NULL DEFAULT 0                    COMMENT '是否已打印小票：0否 1是',
  `raw_json`              json            DEFAULT NULL                           COMMENT '平台原始订单报文',
  `remark`                varchar(255)    NOT NULL DEFAULT ''                    COMMENT '备注',
  `created_by`            bigint unsigned NOT NULL DEFAULT 0                     COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`            datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP     COMMENT '创建时间',
  `updated_by`            bigint unsigned NOT NULL DEFAULT 0                     COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`            datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`            tinyint unsigned NOT NULL DEFAULT 0                    COMMENT '删除标记：0否 1是',
  `version`               int unsigned    NOT NULL DEFAULT 0                     COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_platform_order` (`tenant_id`,`platform_code`,`platform_order_no`),
  UNIQUE KEY `uk_order_no` (`tenant_id`,`order_no`),
  KEY `idx_biz` (`tenant_id`,`store_id`,`accepted_at`,`order_status`),
  KEY `idx_biz_date` (`tenant_id`,`store_id`,`biz_date`),
  KEY `idx_ord_order` (`tenant_id`,`ord_order_id`),
  KEY `idx_settlement` (`tenant_id`,`settlement_id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='外卖订单';

-- -----------------------------------------------------------------------------
-- 6. o2o_order_item 外卖订单明细（门店级）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `o2o_order_item` (
  `id`                 bigint unsigned NOT NULL AUTO_INCREMENT                   COMMENT '主键ID',
  `tenant_id`          bigint unsigned NOT NULL                                  COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`           bigint unsigned NOT NULL DEFAULT 0                        COMMENT '门店ID [FK→org_store.id]',
  `o2o_order_id`       bigint unsigned NOT NULL                                  COMMENT '外卖订单ID [FK→o2o_order.id]',
  `platform_item_id`   varchar(64)     NOT NULL DEFAULT ''                       COMMENT '平台明细ID（平台侧行唯一标识）',
  `platform_dish_id`   varchar(64)     NOT NULL DEFAULT ''                       COMMENT '平台商品ID',
  `dish_id`            bigint unsigned NOT NULL DEFAULT 0                        COMMENT '本地菜品ID [FK→dish_info.id]',
  `sku_id`             bigint unsigned NOT NULL DEFAULT 0                        COMMENT '本地菜品规格ID [FK→dish_sku.id]',
  `dish_no`            varchar(32)     NOT NULL DEFAULT ''                        COMMENT '菜品编码快照',
  `dish_name`          varchar(128)    NOT NULL DEFAULT ''                       COMMENT '菜品名称快照',
  `spec_text`          varchar(255)    NOT NULL DEFAULT ''                       COMMENT '规格描述快照',
  `flavor_text`        varchar(255)    NOT NULL DEFAULT ''                       COMMENT '做法描述快照',
  `qty`                decimal(12,4)   NOT NULL DEFAULT 0.0000                   COMMENT '数量',
  `unit_price`         decimal(12,4)   NOT NULL DEFAULT 0.0000                   COMMENT '单价（平台成交价）',
  `amount`             decimal(14,2)   NOT NULL DEFAULT 0.00                     COMMENT '原价金额=单价×数量',
  `discount_amount`    decimal(14,2)   NOT NULL DEFAULT 0.00                     COMMENT '分摊优惠金额',
  `actual_amount`      decimal(14,2)   NOT NULL DEFAULT 0.00                     COMMENT '实收金额=原价金额-优惠金额',
  `cost_price`         decimal(12,4)   NOT NULL DEFAULT 0.0000                   COMMENT '成本单价快照',
  `is_gift`            tinyint unsigned NOT NULL DEFAULT 0                       COMMENT '是否赠品：0否 1是',
  `item_status`        tinyint unsigned NOT NULL DEFAULT 0                       COMMENT '明细状态：0待制作 1制作中 2已出品 3已上桌 4已退菜',
  `remark`             varchar(255)    NOT NULL DEFAULT ''                       COMMENT '备注（口味/忌口等）',
  `created_by`         bigint unsigned NOT NULL DEFAULT 0                        COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`         datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP        COMMENT '创建时间',
  `updated_by`         bigint unsigned NOT NULL DEFAULT 0                        COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`         datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`         tinyint unsigned NOT NULL DEFAULT 0                       COMMENT '删除标记：0否 1是',
  `version`            int unsigned    NOT NULL DEFAULT 0                        COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  KEY `idx_order` (`tenant_id`,`o2o_order_id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_dish` (`tenant_id`,`dish_id`),
  KEY `idx_sku` (`tenant_id`,`sku_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='外卖订单明细';

-- -----------------------------------------------------------------------------
-- 7. o2o_order_status_log 外卖状态流水（门店级，不可变流水）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `o2o_order_status_log` (
  `id`               bigint unsigned NOT NULL AUTO_INCREMENT                     COMMENT '主键ID',
  `tenant_id`        bigint unsigned NOT NULL                                    COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`         bigint unsigned NOT NULL DEFAULT 0                          COMMENT '门店ID [FK→org_store.id]',
  `o2o_order_id`     bigint unsigned NOT NULL                                    COMMENT '外卖订单ID [FK→o2o_order.id]',
  `platform_order_no` varchar(64)    NOT NULL DEFAULT ''                         COMMENT '平台订单号（冗余，便于按平台单号排查）',
  `from_status`      tinyint unsigned NOT NULL DEFAULT 0                         COMMENT '变更前外卖单状态：0待接单 1已接单 2制作中 3待配送 4配送中 5已完成 6已取消 7已退款',
  `to_status`        tinyint unsigned NOT NULL DEFAULT 0                         COMMENT '变更后外卖单状态：0待接单 1已接单 2制作中 3待配送 4配送中 5已完成 6已取消 7已退款',
  `platform_status`  tinyint unsigned NOT NULL DEFAULT 0                         COMMENT '平台订单状态：0未知 10待接单 20已接单 30制作中 40待配送 50配送中 60已完成 70已取消 80已退款',
  `flow_source`      tinyint unsigned NOT NULL DEFAULT 1                         COMMENT '触发来源：1平台回调 2主动轮询 3人工操作 4系统任务',
  `operator_id`      bigint unsigned NOT NULL DEFAULT 0                          COMMENT '操作人用户ID，0=系统 [FK→emp_user.id]',
  `raw_json`         json            DEFAULT NULL                                COMMENT '平台原始状态报文',
  `changed_at`       datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP          COMMENT '状态变更时间',
  `remark`           varchar(255)    NOT NULL DEFAULT ''                         COMMENT '备注',
  `created_by`       bigint unsigned NOT NULL DEFAULT 0                          COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`       datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP          COMMENT '创建时间',
  `updated_by`       bigint unsigned NOT NULL DEFAULT 0                          COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`       datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`       tinyint unsigned NOT NULL DEFAULT 0                         COMMENT '删除标记：0否 1是',
  PRIMARY KEY (`id`),
  KEY `idx_order` (`tenant_id`,`o2o_order_id`,`changed_at`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='外卖订单状态流水';

-- -----------------------------------------------------------------------------
-- 8. o2o_sync_log 订单/商品同步日志（门店级）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `o2o_sync_log` (
  `id`             bigint unsigned NOT NULL AUTO_INCREMENT                       COMMENT '主键ID',
  `tenant_id`      bigint unsigned NOT NULL                                      COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`       bigint unsigned NOT NULL DEFAULT 0                            COMMENT '门店ID [FK→org_store.id]',
  `platform_code`  varchar(32)     NOT NULL DEFAULT ''                           COMMENT '平台编码：MEITUAN美团 DOUYIN抖音 ELEME饿了么',
  `sync_type`      tinyint unsigned NOT NULL DEFAULT 1                           COMMENT '同步类型：1拉单 2推单 3菜品同步 4状态回传 5库存同步 6结算单拉取',
  `biz_no`         varchar(64)     NOT NULL DEFAULT ''                           COMMENT '业务单号（平台订单号/菜品ID/结算单号等）',
  `api_path`       varchar(255)    NOT NULL DEFAULT ''                           COMMENT '调用接口地址',
  `request_json`   json            DEFAULT NULL                                  COMMENT '请求报文',
  `response_json`  json            DEFAULT NULL                                  COMMENT '响应报文',
  `sync_status`    tinyint unsigned NOT NULL DEFAULT 0                           COMMENT '同步状态：0待同步 1成功 2失败 3重试中 4已放弃',
  `retry_times`    int unsigned    NOT NULL DEFAULT 0                            COMMENT '重试次数',
  `error_code`     varchar(64)     NOT NULL DEFAULT ''                           COMMENT '错误码',
  `error_msg`      varchar(500)    NOT NULL DEFAULT ''                           COMMENT '错误信息',
  `cost_ms`        int unsigned    NOT NULL DEFAULT 0                            COMMENT '耗时（毫秒）',
  `synced_at`      datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'        COMMENT '同步完成时间，1970-01-01 表示未完成',
  `remark`         varchar(255)    NOT NULL DEFAULT ''                           COMMENT '备注',
  `created_by`     bigint unsigned NOT NULL DEFAULT 0                            COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`     datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP            COMMENT '创建时间',
  `updated_by`     bigint unsigned NOT NULL DEFAULT 0                            COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`     datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`     tinyint unsigned NOT NULL DEFAULT 0                           COMMENT '删除标记：0否 1是',
  PRIMARY KEY (`id`),
  KEY `idx_sync` (`tenant_id`,`store_id`,`sync_type`,`created_at`),
  KEY `idx_platform_biz` (`tenant_id`,`platform_code`,`biz_no`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='外卖平台订单与商品同步日志';

-- -----------------------------------------------------------------------------
-- 9. o2o_callback_log 平台回调日志（租户级）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `o2o_callback_log` (
  `id`             bigint unsigned NOT NULL AUTO_INCREMENT                       COMMENT '主键ID',
  `tenant_id`      bigint unsigned NOT NULL                                      COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`       bigint unsigned NOT NULL DEFAULT 0                            COMMENT '门店ID，0=租户级（本表固定0） [FK→org_store.id]',
  `platform_code`  varchar(32)     NOT NULL DEFAULT ''                           COMMENT '平台编码：MEITUAN美团 DOUYIN抖音 ELEME饿了么',
  `event_type`     varchar(64)     NOT NULL DEFAULT ''                           COMMENT '事件类型（平台事件名，如 order.new/order.cancel/groupon.verify）',
  `biz_no`         varchar(64)     NOT NULL DEFAULT ''                           COMMENT '业务单号（平台订单号/券码等）',
  `sign`           varchar(255)    NOT NULL DEFAULT ''                           COMMENT '平台签名值，用于验签留痕',
  `sign_verified`  tinyint unsigned NOT NULL DEFAULT 0                           COMMENT '验签结果：0未验签 1通过 2失败',
  `raw_body`       text                                                          COMMENT '平台原始回调报文',
  `handle_status`  tinyint unsigned NOT NULL DEFAULT 0                           COMMENT '处理状态：0待处理 1处理成功 2处理失败 3已忽略',
  `handle_msg`     varchar(500)    NOT NULL DEFAULT ''                           COMMENT '处理结果信息',
  `retry_times`    int unsigned    NOT NULL DEFAULT 0                            COMMENT '处理重试次数',
  `cost_ms`        int unsigned    NOT NULL DEFAULT 0                            COMMENT '处理耗时（毫秒）',
  `received_at`    datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP            COMMENT '回调接收时间',
  `handled_at`     datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'        COMMENT '处理完成时间，1970-01-01 表示未处理',
  `remark`         varchar(255)    NOT NULL DEFAULT ''                           COMMENT '备注',
  `created_by`     bigint unsigned NOT NULL DEFAULT 0                            COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`     datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP            COMMENT '创建时间',
  `updated_by`     bigint unsigned NOT NULL DEFAULT 0                            COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`     datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`     tinyint unsigned NOT NULL DEFAULT 0                           COMMENT '删除标记：0否 1是',
  PRIMARY KEY (`id`),
  KEY `idx_platform_time` (`tenant_id`,`platform_code`,`received_at`),
  KEY `idx_handle` (`tenant_id`,`handle_status`,`received_at`),
  KEY `idx_biz_no` (`tenant_id`,`biz_no`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='平台回调日志（租户级）';

-- -----------------------------------------------------------------------------
-- 10. o2o_groupon_product 平台团购商品（门店级）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `o2o_groupon_product` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                 COMMENT '主键ID',
  `tenant_id`            bigint unsigned NOT NULL                                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`             bigint unsigned NOT NULL DEFAULT 0                      COMMENT '门店ID [FK→org_store.id]',
  `platform_code`        varchar(32)     NOT NULL DEFAULT ''                      COMMENT '平台编码：MEITUAN美团 DOUYIN抖音 ELEME饿了么',
  `platform_shop_id`     varchar(64)     NOT NULL DEFAULT ''                      COMMENT '平台店铺ID（平台侧店铺标识，对应 o2o_shop_bind.platform_shop_id）',
  `platform_product_id`  varchar(64)     NOT NULL                                COMMENT '平台团购商品ID',
  `product_name`         varchar(128)    NOT NULL DEFAULT ''                      COMMENT '团购商品名称',
  `groupon_price`        decimal(14,2)   NOT NULL DEFAULT 0.00                    COMMENT '团购售价（顾客购买价）',
  `settle_price`         decimal(14,2)   NOT NULL DEFAULT 0.00                    COMMENT '团购结算价（平台与我方结算单价）',
  `market_price`         decimal(14,2)   NOT NULL DEFAULT 0.00                    COMMENT '门市原价',
  `dish_id`              bigint unsigned NOT NULL DEFAULT 0                       COMMENT '映射本地菜品ID [FK→dish_info.id]',
  `sku_id`               bigint unsigned NOT NULL DEFAULT 0                       COMMENT '映射本地菜品规格ID [FK→dish_sku.id]',
  `package_id`           bigint unsigned NOT NULL DEFAULT 0                       COMMENT '映射本地套餐ID，0=非套餐 [FK→dish_package.id]',
  `valid_from`           date            NOT NULL DEFAULT '1970-01-01'            COMMENT '团购券有效期开始日，1970-01-01 表示不限',
  `valid_to`             date            NOT NULL DEFAULT '1970-01-01'            COMMENT '团购券有效期结束日，1970-01-01 表示不限',
  `is_stackable`         tinyint unsigned NOT NULL DEFAULT 0                      COMMENT '是否可与其他优惠叠加：0否 1是',
  `sale_qty`             int unsigned    NOT NULL DEFAULT 0                       COMMENT '平台已售数量（同步值）',
  `verify_qty`           int unsigned    NOT NULL DEFAULT 0                       COMMENT '本地累计核销数量',
  `sync_status`          tinyint unsigned NOT NULL DEFAULT 0                      COMMENT '同步状态：0未同步 1已同步 2同步失败 3平台已下架',
  `last_sync_at`         datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'   COMMENT '最近一次同步时间，1970-01-01 表示未同步',
  `status`               tinyint unsigned NOT NULL DEFAULT 1                      COMMENT '状态：0停用 1启用',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                      COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                       COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP       COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                       COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                      COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                       COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_platform_product` (`tenant_id`,`store_id`,`platform_code`,`platform_product_id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_dish` (`tenant_id`,`dish_id`),
  KEY `idx_sku` (`tenant_id`,`sku_id`),
  KEY `idx_package` (`tenant_id`,`package_id`),
  KEY `idx_status` (`tenant_id`,`store_id`,`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='平台团购商品';

-- -----------------------------------------------------------------------------
-- 11. o2o_groupon_verify 团购核销记录（门店级）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `o2o_groupon_verify` (
  `id`                   bigint unsigned NOT NULL AUTO_INCREMENT                 COMMENT '主键ID',
  `tenant_id`            bigint unsigned NOT NULL                                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`             bigint unsigned NOT NULL DEFAULT 0                      COMMENT '门店ID（核销门店） [FK→org_store.id]',
  `platform_code`        varchar(32)     NOT NULL DEFAULT ''                      COMMENT '平台编码：MEITUAN美团 DOUYIN抖音 ELEME饿了么',
  `platform_shop_id`     varchar(64)     NOT NULL DEFAULT ''                      COMMENT '平台店铺ID（平台侧店铺标识，对应 o2o_shop_bind.platform_shop_id）',
  `voucher_code`         varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_as_cs NOT NULL COMMENT '团购券码（区分大小写存储）',
  `platform_product_id`  varchar(64)     NOT NULL DEFAULT ''                      COMMENT '平台团购商品ID（对应 o2o_groupon_product.platform_product_id）',
  `product_name`         varchar(128)    NOT NULL DEFAULT ''                      COMMENT '团购商品名称快照',
  `groupon_product_id`   bigint unsigned NOT NULL DEFAULT 0                       COMMENT '本地团购商品ID [FK→o2o_groupon_product.id]',
  `verify_qty`           decimal(12,4)   NOT NULL DEFAULT 0.0000                  COMMENT '本次核销数量',
  `groupon_amount`       decimal(14,2)   NOT NULL DEFAULT 0.00                    COMMENT '团购券面额（顾客购买金额）',
  `settle_amount`        decimal(14,2)   NOT NULL DEFAULT 0.00                    COMMENT '团购结算金额（本次应收平台款）',
  `order_id`             bigint unsigned NOT NULL DEFAULT 0                       COMMENT '核销生成的内部订单ID，0=未生成 [FK→ord_order.id]',
  `order_no`             varchar(32)     NOT NULL DEFAULT ''                      COMMENT '核销生成的内部订单号',
  `verify_status`        tinyint unsigned NOT NULL DEFAULT 0                      COMMENT '核销状态：0待核销 1已核销 2已撤销 3核销失败',
  `verify_channel`       tinyint unsigned NOT NULL DEFAULT 1                      COMMENT '核销渠道：1平台扫码 2收银机输码 3平台回调 4手工补录',
  `verified_at`          datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'   COMMENT '核销时间，1970-01-01 表示未核销',
  `revoked_at`           datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'   COMMENT '撤销时间，1970-01-01 表示未撤销',
  `operator_id`          bigint unsigned NOT NULL DEFAULT 0                       COMMENT '核销操作人用户ID [FK→emp_user.id]',
  `cashier_id`           bigint unsigned NOT NULL DEFAULT 0                       COMMENT '收银员用户ID [FK→emp_user.id]',
  `shift_id`             bigint unsigned NOT NULL DEFAULT 0                       COMMENT '交班记录ID，0=未关联 [FK→fin_shift.id]',
  `biz_date`             date            NOT NULL DEFAULT '1970-01-01'            COMMENT '营业日期',
  `is_reconciled`        tinyint unsigned NOT NULL DEFAULT 0                      COMMENT '是否已对账：0未对账 1已对账',
  `settlement_id`        bigint unsigned NOT NULL DEFAULT 0                       COMMENT '结算单ID，0=未结算 [FK→o2o_settlement.id]',
  `remark`               varchar(255)    NOT NULL DEFAULT ''                      COMMENT '备注',
  `created_by`           bigint unsigned NOT NULL DEFAULT 0                       COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP       COMMENT '创建时间',
  `updated_by`           bigint unsigned NOT NULL DEFAULT 0                       COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`           datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`           tinyint unsigned NOT NULL DEFAULT 0                      COMMENT '删除标记：0否 1是',
  `version`              int unsigned    NOT NULL DEFAULT 0                       COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_voucher` (`tenant_id`,`platform_code`,`voucher_code`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_verify` (`tenant_id`,`store_id`,`verify_status`,`verified_at`),
  KEY `idx_order` (`tenant_id`,`order_id`),
  KEY `idx_product` (`tenant_id`,`groupon_product_id`),
  KEY `idx_shift` (`tenant_id`,`shift_id`),
  KEY `idx_settle` (`tenant_id`,`settlement_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='团购核销记录';

-- -----------------------------------------------------------------------------
-- 12. o2o_settlement 平台结算单（门店级）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `o2o_settlement` (
  `id`                    bigint unsigned NOT NULL AUTO_INCREMENT                COMMENT '主键ID',
  `tenant_id`             bigint unsigned NOT NULL                               COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`              bigint unsigned NOT NULL DEFAULT 0                     COMMENT '门店ID [FK→org_store.id]',
  `platform_code`         varchar(32)     NOT NULL DEFAULT ''                     COMMENT '平台编码：MEITUAN美团 DOUYIN抖音 ELEME饿了么',
  `platform_shop_id`      varchar(64)     NOT NULL DEFAULT ''                     COMMENT '平台店铺ID（平台侧店铺标识，对应 o2o_shop_bind.platform_shop_id）',
  `settle_no`             varchar(32)     NOT NULL                               COMMENT '结算单号（本方生成）',
  `platform_settle_no`    varchar(64)     NOT NULL DEFAULT ''                     COMMENT '平台结算单号',
  `settle_type`           tinyint unsigned NOT NULL DEFAULT 1                     COMMENT '结算类型：1外卖 2团购 3混合',
  `settle_period_start`   date            NOT NULL DEFAULT '1970-01-01'           COMMENT '结算账期开始日',
  `settle_period_end`     date            NOT NULL DEFAULT '1970-01-01'           COMMENT '结算账期结束日',
  `order_count`           int unsigned    NOT NULL DEFAULT 0                      COMMENT '结算订单笔数',
  `gross_amount`          decimal(14,2)   NOT NULL DEFAULT 0.00                   COMMENT '结算商品总额',
  `commission_amount`     decimal(14,2)   NOT NULL DEFAULT 0.00                   COMMENT '平台佣金合计',
  `service_amount`        decimal(14,2)   NOT NULL DEFAULT 0.00                   COMMENT '平台服务费/配送费合计',
  `refund_amount`         decimal(14,2)   NOT NULL DEFAULT 0.00                   COMMENT '退款金额合计',
  `settle_amount`         decimal(14,2)   NOT NULL DEFAULT 0.00                   COMMENT '平台应结算金额（商家实收）',
  `settled_amount`        decimal(14,2)   NOT NULL DEFAULT 0.00                   COMMENT '平台已打款金额',
  `diff_amount`           decimal(14,2)   NOT NULL DEFAULT 0.00                   COMMENT '对账差异金额=平台结算-本方应收',
  `settle_status`         tinyint unsigned NOT NULL DEFAULT 0                     COMMENT '结算状态：0待生成 1待对账 2已对账 3差异已处理 4已结算 5已作废',
  `bill_file_id`          bigint unsigned NOT NULL DEFAULT 0                      COMMENT '平台账单文件ID [FK→sys_file.id]',
  `reconcile_by`          bigint unsigned NOT NULL DEFAULT 0                      COMMENT '对账操作人用户ID [FK→emp_user.id]',
  `reconciled_at`         datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'   COMMENT '对账完成时间，1970-01-01 表示未对账',
  `settled_at`            datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'   COMMENT '打款时间，1970-01-01 表示未打款',
  `biz_date`              date            NOT NULL DEFAULT '1970-01-01'           COMMENT '入账营业日期',
  `remark`                varchar(255)    NOT NULL DEFAULT ''                     COMMENT '备注',
  `created_by`            bigint unsigned NOT NULL DEFAULT 0                      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`            datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP      COMMENT '创建时间',
  `updated_by`            bigint unsigned NOT NULL DEFAULT 0                      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`            datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`            tinyint unsigned NOT NULL DEFAULT 0                     COMMENT '删除标记：0否 1是',
  `version`               int unsigned    NOT NULL DEFAULT 0                      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_settle_no` (`tenant_id`,`settle_no`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_biz` (`tenant_id`,`store_id`,`platform_code`,`settle_period_start`),
  KEY `idx_status` (`tenant_id`,`settle_status`),
  KEY `idx_file` (`tenant_id`,`bill_file_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='平台结算单';

-- -----------------------------------------------------------------------------
-- 13. o2o_settlement_item 结算单明细（门店级）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `o2o_settlement_item` (
  `id`                 bigint unsigned NOT NULL AUTO_INCREMENT                   COMMENT '主键ID',
  `tenant_id`          bigint unsigned NOT NULL                                  COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`           bigint unsigned NOT NULL DEFAULT 0                        COMMENT '门店ID [FK→org_store.id]',
  `settlement_id`      bigint unsigned NOT NULL                                  COMMENT '结算单ID [FK→o2o_settlement.id]',
  `biz_type`           tinyint unsigned NOT NULL DEFAULT 1                       COMMENT '业务类型：1外卖 2团购',
  `biz_no`             varchar(64)     NOT NULL DEFAULT ''                       COMMENT '业务单号（平台订单号/券码）',
  `o2o_order_id`       bigint unsigned NOT NULL DEFAULT 0                        COMMENT '外卖订单ID，0=非外卖 [FK→o2o_order.id]',
  `verify_id`          bigint unsigned NOT NULL DEFAULT 0                        COMMENT '团购核销记录ID，0=非团购 [FK→o2o_groupon_verify.id]',
  `order_amount`       decimal(14,2)   NOT NULL DEFAULT 0.00                     COMMENT '订单金额（商品总额）',
  `commission_amount`  decimal(14,2)   NOT NULL DEFAULT 0.00                     COMMENT '平台佣金',
  `service_amount`     decimal(14,2)   NOT NULL DEFAULT 0.00                     COMMENT '平台服务费',
  `refund_amount`      decimal(14,2)   NOT NULL DEFAULT 0.00                     COMMENT '退款金额',
  `settle_amount`      decimal(14,2)   NOT NULL DEFAULT 0.00                     COMMENT '平台结算金额',
  `local_amount`       decimal(14,2)   NOT NULL DEFAULT 0.00                     COMMENT '本方应收金额',
  `diff_amount`        decimal(14,2)   NOT NULL DEFAULT 0.00                     COMMENT '差异金额=平台结算金额-本方应收金额',
  `diff_reason`        varchar(255)    NOT NULL DEFAULT ''                       COMMENT '差异原因',
  `reconcile_status`   tinyint unsigned NOT NULL DEFAULT 0                       COMMENT '对账状态：0待对账 1已匹配 2我方有他方无 3他方有我方无 4金额不符',
  `settled_at`         datetime        NOT NULL DEFAULT '1970-01-01 00:00:00'    COMMENT '该明细结算时间，1970-01-01 表示未结算',
  `remark`             varchar(255)    NOT NULL DEFAULT ''                       COMMENT '备注',
  `created_by`         bigint unsigned NOT NULL DEFAULT 0                        COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`         datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP        COMMENT '创建时间',
  `updated_by`         bigint unsigned NOT NULL DEFAULT 0                        COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`         datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`         tinyint unsigned NOT NULL DEFAULT 0                       COMMENT '删除标记：0否 1是',
  `version`            int unsigned    NOT NULL DEFAULT 0                        COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  KEY `idx_settlement` (`tenant_id`,`settlement_id`),
  KEY `idx_biz_no` (`tenant_id`,`biz_no`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_order` (`tenant_id`,`o2o_order_id`),
  KEY `idx_verify` (`tenant_id`,`verify_id`),
  KEY `idx_reconcile` (`tenant_id`,`reconcile_status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='结算单明细';

-- =============================================================================
-- 17-o2o.sql 结束（13 张表）
-- =============================================================================
