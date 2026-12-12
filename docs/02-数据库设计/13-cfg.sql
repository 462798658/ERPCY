-- ============================================================================
-- 文件：13-cfg.sql
-- 用途：连锁餐饮 SaaS 收银后台 —— 经营设置与设备域建表脚本（DDL）
-- 域：cfg_ 经营参数设置（扫码点餐、付款方式、备注、自助餐、叫号、KDS、档口、短信、支付渠道、小程序、公众号、参数、预订提成）
--     dev_ 设备（打印机、小票模板、设备档案）
-- 表数量：16
-- 生成日期：2026-12-12
-- 基准文档：docs/02-数据库设计/00-设计规范与表清单.md（§2 命名 / §3 公共字段 / §4 数据类型 / §5 外键策略 / §6 全局枚举）
-- 说明：1) 不声明 FOREIGN KEY 物理约束，关系由 [FK→表.列] 注释 + 索引表达；
--       2) 总部级配置 store_id=0，门店级配置取具体门店ID；
--       3) 金额 decimal(14,2)、单价 decimal(12,4)、数量 decimal(12,4)、比率 decimal(9,6)、状态 tinyint unsigned。
-- ============================================================================

SET NAMES utf8mb4;

-- ----------------------------------------------------------------------------
-- 1. cfg_scan_order 扫码点餐设置（门店级，一店一条）
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `cfg_scan_order` (
  `id`                  bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned  NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `is_open`             tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否开启扫码点餐：0关闭 1开启',
  `table_qr_mode`       tinyint unsigned NOT NULL DEFAULT 1      COMMENT '桌码模式：1每桌一码 2每桌多码 3门店统一码',
  `need_phone`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否需要手机号：0不需要 1必填 2选填',
  `pay_before_eat`      tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否先付后食：0否 1是',
  `auto_add_tea_fee`    tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否自动加茶位费：0否 1是',
  `tea_fee_amount`      decimal(14,2)    NOT NULL DEFAULT 0.00   COMMENT '茶位费金额（元/人）',
  `call_waiter_enable`  tinyint unsigned NOT NULL DEFAULT 1      COMMENT '是否开启呼叫服务员：0关闭 1开启',
  `order_confirm_mode`  tinyint unsigned NOT NULL DEFAULT 1      COMMENT '下单确认方式：1自动接单 2人工确认',
  `is_show_member_price` tinyint unsigned NOT NULL DEFAULT 1     COMMENT '是否展示会员价：0否 1是',
  `is_allow_remark`     tinyint unsigned NOT NULL DEFAULT 1      COMMENT '是否允许填写备注：0否 1是',
  `setting_json`        json             NOT NULL                COMMENT '扩展设置JSON（如取餐方式、加菜规则、提示文案等）',
  `status`              tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`             int unsigned     NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_scan_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='扫码点餐设置';

-- ----------------------------------------------------------------------------
-- 2. cfg_payment_method 付款方式（总部级）
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `cfg_payment_method` (
  `id`                bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`         bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `pay_code`          varchar(32)      NOT NULL DEFAULT ''     COMMENT '付款方式编码：CASH现金 WECHAT微信 ALIPAY支付宝 BANK银行卡 MEMBER会员储值 CREDIT企业挂账 GROUPON团购券 OTHER其他',
  `pay_name`          varchar(64)      NOT NULL DEFAULT ''     COMMENT '付款方式名称',
  `pay_type`          tinyint unsigned NOT NULL DEFAULT 9      COMMENT '付款方式类型：1现金 2扫码 3银行卡 4储值 5挂账 6团购 9其他',
  `channel_code`      varchar(32)      NOT NULL DEFAULT ''     COMMENT '关联支付渠道编码：WECHAT/ALIPAY/BANK，空=无渠道',
  `is_allow_refund`   tinyint unsigned NOT NULL DEFAULT 1      COMMENT '是否允许原路退款：0否 1是',
  `is_need_check`     tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否需核对流水：0否 1是（挂账、团购等需人工核销）',
  `is_need_change`    tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否需要找零：0否 1是',
  `is_open_cash_box`  tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否联动钱箱：0否 1是',
  `fee_rate`          decimal(9,6)     NOT NULL DEFAULT 0.000000 COMMENT '渠道手续费率，0.006000=0.6%',
  `icon_url`          varchar(255)     NOT NULL DEFAULT ''     COMMENT '图标地址',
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
  UNIQUE KEY `uk_pay_code` (`tenant_id`,`pay_code`),
  KEY `idx_pay_type` (`tenant_id`,`pay_type`,`status`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='付款方式';

-- ----------------------------------------------------------------------------
-- 3. cfg_remark 常用备注（总部级）
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `cfg_remark` (
  `id`                bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`         bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `remark_type`       tinyint unsigned NOT NULL DEFAULT 1      COMMENT '备注类型：1整单备注 2菜品备注 3退菜备注',
  `content`           varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注内容',
  `sort_no`           int unsigned     NOT NULL DEFAULT 0      COMMENT '排序号，越小越靠前',
  `use_times`         int unsigned     NOT NULL DEFAULT 0      COMMENT '使用次数（用于热度排序）',
  `status`            tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`            varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`        tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`           int unsigned     NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_remark_content` (`tenant_id`,`remark_type`,`content`),
  KEY `idx_type_sort` (`tenant_id`,`remark_type`,`sort_no`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='常用备注';

-- ----------------------------------------------------------------------------
-- 4. cfg_buffet_rule 自助餐收费规则（门店级，可多规则）
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `cfg_buffet_rule` (
  `id`                  bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned  NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `rule_name`           varchar(64)      NOT NULL DEFAULT ''     COMMENT '规则名称，如午市自助、儿童价',
  `adult_price`         decimal(14,2)    NOT NULL DEFAULT 0.00   COMMENT '成人单价（元/位）',
  `child_price`         decimal(14,2)    NOT NULL DEFAULT 0.00   COMMENT '儿童单价（元/位）',
  `child_height_limit`  int unsigned     NOT NULL DEFAULT 0      COMMENT '儿童身高上限（cm），0=不限',
  `free_child_height`   int unsigned     NOT NULL DEFAULT 0      COMMENT '免票儿童身高上限（cm），0=不免费',
  `time_limit_min`      int unsigned     NOT NULL DEFAULT 0      COMMENT '限时用餐时长（分钟），0=不限时',
  `over_time_unit_min`  int unsigned     NOT NULL DEFAULT 0      COMMENT '超时计费单位（分钟），0=不计算超时费',
  `over_time_price`     decimal(14,2)    NOT NULL DEFAULT 0.00   COMMENT '超时单价（元/单位）',
  `min_guest_qty`       decimal(12,4)    NOT NULL DEFAULT 0.0000 COMMENT '起用人数，0=不限',
  `valid_period_json`   json             NOT NULL                COMMENT '适用时段JSON（星期、起止时间、餐段ID等）',
  `status`              tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`             int unsigned     NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_buffet_name` (`tenant_id`,`store_id`,`rule_name`),
  KEY `idx_store_status` (`tenant_id`,`store_id`,`status`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='自助餐收费规则';

-- ----------------------------------------------------------------------------
-- 5. cfg_queue_setting 叫号取餐设置（门店级，一店一条）
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `cfg_queue_setting` (
  `id`                bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`         bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `queue_prefix`      varchar(8)       NOT NULL DEFAULT 'A'    COMMENT '取餐号前缀，如A001',
  `call_voice`        tinyint unsigned NOT NULL DEFAULT 1      COMMENT '叫号语音：0关闭 1本地语音 2TTS合成播报',
  `call_interval_sec` int unsigned     NOT NULL DEFAULT 30     COMMENT '重复叫号间隔（秒）',
  `call_times_limit`  tinyint unsigned NOT NULL DEFAULT 3      COMMENT '单号最大叫号次数，超过置为过号',
  `over_wait_min`     int unsigned     NOT NULL DEFAULT 15     COMMENT '预计等待超过多少分钟触发提醒',
  `is_sms_notify`     tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否短信通知：0否 1是',
  `is_show_screen`    tinyint unsigned NOT NULL DEFAULT 1      COMMENT '是否投屏展示叫号：0否 1是',
  `auto_call_enable`  tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否自动叫号：0手动 1自动',
  `screen_device_id`  bigint unsigned  NOT NULL DEFAULT 0      COMMENT '叫号屏设备ID [FK→dev_device.id]',
  `status`            tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`            varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`        tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`           int unsigned     NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_queue_store` (`tenant_id`,`store_id`),
  KEY `idx_screen_device` (`tenant_id`,`screen_device_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='叫号取餐设置';

-- ----------------------------------------------------------------------------
-- 6. cfg_kds_setting KDS 设置（门店级，一店一条）
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `cfg_kds_setting` (
  `id`                  bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned  NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `screen_mode`         tinyint unsigned NOT NULL DEFAULT 1      COMMENT '屏幕模式：1全屏列表 2按档口分屏 3卡片模式',
  `auto_start_sec`      int unsigned     NOT NULL DEFAULT 0      COMMENT '下单后自动转制作中（秒），0=不自动',
  `timeout_warn_min`    int unsigned     NOT NULL DEFAULT 10     COMMENT '超时预警时长（分钟）',
  `timeout_alert_min`   int unsigned     NOT NULL DEFAULT 20     COMMENT '超时报警时长（分钟）',
  `show_price`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否显示金额：0否 1是',
  `merge_same_dish`     tinyint unsigned NOT NULL DEFAULT 1      COMMENT '是否合并同菜品：0否 1是',
  `is_voice`            tinyint unsigned NOT NULL DEFAULT 1      COMMENT '是否语音播报：0否 1是',
  `refresh_sec`         int unsigned     NOT NULL DEFAULT 10     COMMENT '自动刷新间隔（秒）',
  `sort_type`           tinyint unsigned NOT NULL DEFAULT 1      COMMENT '排序方式：1下单时间 2桌号 3菜品分类',
  `is_show_table_no`    tinyint unsigned NOT NULL DEFAULT 1      COMMENT '是否显示桌号：0否 1是',
  `status`              tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`             int unsigned     NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_kds_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='KDS设置';

-- ----------------------------------------------------------------------------
-- 7. cfg_kitchen_station 出品档口（门店级）
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `cfg_kitchen_station` (
  `id`                bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`         bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `station_code`      varchar(32)      NOT NULL DEFAULT ''     COMMENT '档口编码',
  `station_name`      varchar(64)      NOT NULL DEFAULT ''     COMMENT '档口名称，如热菜房、凉菜房',
  `station_type`      tinyint unsigned NOT NULL DEFAULT 9      COMMENT '档口类型：1热菜 2凉菜 3饮品 4主食 5烧烤 9其他',
  `printer_id`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '出单打印机ID，0=未绑定 [FK→dev_printer.id]',
  `screen_device_id`  bigint unsigned  NOT NULL DEFAULT 0      COMMENT 'KDS屏设备ID，0=未绑定 [FK→dev_device.id]',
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
  UNIQUE KEY `uk_station_code` (`tenant_id`,`store_id`,`station_code`),
  KEY `idx_printer` (`tenant_id`,`printer_id`),
  KEY `idx_screen_device` (`tenant_id`,`screen_device_id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='出品档口';

-- ----------------------------------------------------------------------------
-- 8. cfg_sms 短信设置（总部级）
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `cfg_sms` (
  `id`                bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`         bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `provider_code`     varchar(32)      NOT NULL DEFAULT ''     COMMENT '短信服务商编码：ALIYUN/TENCENT/YUNPIAN等',
  `provider_name`     varchar(64)      NOT NULL DEFAULT ''     COMMENT '短信服务商名称',
  `sign_name`         varchar(64)      NOT NULL DEFAULT ''     COMMENT '短信签名',
  `access_key_id`     varchar(64)      NOT NULL DEFAULT ''     COMMENT '服务商AccessKeyId',
  `access_key_cipher` varchar(512)     NOT NULL DEFAULT ''     COMMENT '服务商AccessKeySecret密文（加密存储）',
  `template_json`     json             NOT NULL                COMMENT '短信模板JSON（模板编码与业务场景映射）',
  `balance_qty`       int              NOT NULL DEFAULT 0      COMMENT '短信剩余条数',
  `used_qty`          int unsigned     NOT NULL DEFAULT 0      COMMENT '已发送条数',
  `status`            tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`            varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`        tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`           int unsigned     NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_sms_provider` (`tenant_id`,`provider_code`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='短信设置';

-- ----------------------------------------------------------------------------
-- 9. cfg_pay_channel 支付接口配置（总部级）
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `cfg_pay_channel` (
  `id`                bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`         bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `channel_code`      varchar(32)      NOT NULL DEFAULT ''     COMMENT '支付渠道编码：WECHAT/ALIPAY/BANK',
  `channel_name`      varchar(64)      NOT NULL DEFAULT ''     COMMENT '支付渠道名称',
  `merchant_no`       varchar(64)      NOT NULL DEFAULT ''     COMMENT '商户号',
  `sub_merchant_no`   varchar(64)      NOT NULL DEFAULT ''     COMMENT '子商户号（服务商模式）',
  `app_id`            varchar(64)      NOT NULL DEFAULT ''     COMMENT '应用ID/AppID',
  `key_cipher`        varchar(1024)    NOT NULL DEFAULT ''     COMMENT 'API密钥/私钥密文（加密存储，禁止明文）',
  `cert_file_id`      bigint unsigned  NOT NULL DEFAULT 0      COMMENT '证书文件ID，0=未上传 [FK→sys_file.id]',
  `notify_url`        varchar(255)     NOT NULL DEFAULT ''     COMMENT '支付回调通知地址',
  `is_sandbox`        tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否沙箱环境：0否 1是',
  `fee_rate`          decimal(9,6)     NOT NULL DEFAULT 0.000000 COMMENT '渠道手续费率，0.006000=0.6%',
  `status`            tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`            varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`        tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`           int unsigned     NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_channel_code` (`tenant_id`,`channel_code`,`is_sandbox`),
  KEY `idx_cert_file` (`tenant_id`,`cert_file_id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='支付接口配置';

-- ----------------------------------------------------------------------------
-- 10. cfg_miniapp_auth 小程序授权（总部级）
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `cfg_miniapp_auth` (
  `id`                bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`         bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `app_id`            varchar(64)      NOT NULL DEFAULT ''     COMMENT '小程序AppID',
  `app_name`          varchar(64)      NOT NULL DEFAULT ''     COMMENT '小程序名称',
  `app_type`          tinyint unsigned NOT NULL DEFAULT 1      COMMENT '小程序类型：1微信小程序 2支付宝小程序 3抖音小程序',
  `secret_cipher`     varchar(512)     NOT NULL DEFAULT ''     COMMENT 'AppSecret密文（加密存储）',
  `auth_status`       tinyint unsigned NOT NULL DEFAULT 0      COMMENT '授权状态：0未授权 1已授权 2已过期 3已取消',
  `authorize_at`      datetime         NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '授权时间，1970-01-01 00:00:00=未授权',
  `expire_at`         datetime         NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '授权到期时间，1970-01-01 00:00:00=长期有效',
  `scope_json`        json             NOT NULL                COMMENT '已授权权限集JSON',
  `status`            tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`            varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`        tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`           int unsigned     NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_miniapp_app` (`tenant_id`,`app_id`),
  KEY `idx_auth_status` (`tenant_id`,`auth_status`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='小程序授权';

-- ----------------------------------------------------------------------------
-- 11. cfg_wechat_mp 公众号设置（总部级）
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `cfg_wechat_mp` (
  `id`                bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`         bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `app_id`            varchar(64)      NOT NULL DEFAULT ''     COMMENT '公众号AppID',
  `app_name`          varchar(64)      NOT NULL DEFAULT ''     COMMENT '公众号名称',
  `original_id`       varchar(64)      NOT NULL DEFAULT ''     COMMENT '公众号原始ID',
  `secret_cipher`     varchar(512)     NOT NULL DEFAULT ''     COMMENT 'AppSecret密文（加密存储）',
  `token`             varchar(64)      NOT NULL DEFAULT ''     COMMENT '服务器配置Token',
  `aes_key`           varchar(64)      NOT NULL DEFAULT ''     COMMENT '消息加解密AESKey',
  `encrypt_mode`      tinyint unsigned NOT NULL DEFAULT 1      COMMENT '消息加解密方式：1明文 2兼容 3安全',
  `qr_code_url`       varchar(512)     NOT NULL DEFAULT ''     COMMENT '公众号二维码图片地址',
  `status`            tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`            varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`        tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`           int unsigned     NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_mp_app` (`tenant_id`,`app_id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='公众号设置';

-- ----------------------------------------------------------------------------
-- 12. cfg_param 参数设置（总部级键值配置）
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `cfg_param` (
  `id`                bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`         bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `param_group`       varchar(64)      NOT NULL DEFAULT 'default' COMMENT '参数分组，如 order、print、tax、finance',
  `param_key`         varchar(64)      NOT NULL DEFAULT ''     COMMENT '参数键，如 tax_rate、round_off_mode',
  `param_value`       text             NOT NULL                COMMENT '参数值（字符串/数字/JSON 文本）',
  `value_type`        tinyint unsigned NOT NULL DEFAULT 1      COMMENT '值类型：1字符串 2数字 3布尔 4JSON 5日期',
  `is_system`         tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否系统内置参数：0否 1是（内置参数不可删除）',
  `status`            tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`            varchar(255)     NOT NULL DEFAULT ''     COMMENT '参数说明',
  `created_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`        tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`           int unsigned     NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_param_key` (`tenant_id`,`param_group`,`param_key`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='参数设置';

-- ----------------------------------------------------------------------------
-- 13. cfg_reservation_commission 预订提成规则（门店级）
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `cfg_reservation_commission` (
  `id`                bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`         bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `rule_name`         varchar(64)      NOT NULL DEFAULT ''     COMMENT '规则名称',
  `calc_type`         tinyint unsigned NOT NULL DEFAULT 1      COMMENT '计算方式：1固定额 2比例',
  `commission_value`  decimal(12,4)    NOT NULL DEFAULT 0.0000 COMMENT '提成值：固定额（元）或比例（0.000000~1.000000），按 calc_type 解释',
  `min_amount`        decimal(14,2)    NOT NULL DEFAULT 0.00   COMMENT '提成门槛金额（元），0=无门槛',
  `apply_scope`       tinyint unsigned NOT NULL DEFAULT 1      COMMENT '适用范围：1全部 2指定餐段 3指定桌台 4指定包间',
  `scope_json`        json             NOT NULL                COMMENT '适用范围JSON（餐段ID、桌台ID列表等）',
  `apply_role`        varchar(255)     NOT NULL DEFAULT ''     COMMENT '适用角色编码，逗号分隔，空=全部角色',
  `valid_from`        date             NOT NULL DEFAULT '1970-01-01' COMMENT '生效日期',
  `valid_to`          date             NOT NULL DEFAULT '9999-12-31' COMMENT '失效日期，9999-12-31=长期有效',
  `status`            tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`            varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`        tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`           int unsigned     NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_resv_rule_name` (`tenant_id`,`store_id`,`rule_name`),
  KEY `idx_valid` (`tenant_id`,`store_id`,`valid_from`,`valid_to`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='预订提成规则';

-- ----------------------------------------------------------------------------
-- 14. dev_printer 打印机（门店级）
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `dev_printer` (
  `id`                bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`         bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `printer_name`      varchar(64)      NOT NULL DEFAULT ''     COMMENT '打印机名称',
  `printer_type`      tinyint unsigned NOT NULL DEFAULT 1      COMMENT '打印机类型：1小票 2标签 3后厨',
  `brand`             varchar(32)      NOT NULL DEFAULT ''     COMMENT '品牌，如EPSON、GPRINTER',
  `model`             varchar(64)      NOT NULL DEFAULT ''     COMMENT '型号',
  `connect_type`      tinyint unsigned NOT NULL DEFAULT 1      COMMENT '连接方式：1网口 2USB 3蓝牙 4云',
  `ip`                varchar(64)      NOT NULL DEFAULT ''     COMMENT 'IP地址（网口/云打印机）',
  `port`              smallint unsigned NOT NULL DEFAULT 9100 COMMENT '端口号',
  `sn`                varchar(64)      NOT NULL DEFAULT ''     COMMENT '设备序列号',
  `station_id`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '所属档口ID，0=未绑定 [FK→cfg_kitchen_station.id]',
  `paper_width`       tinyint unsigned NOT NULL DEFAULT 2      COMMENT '纸张宽度：1=58mm 2=80mm 3=标签纸',
  `is_default`        tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否默认打印机：0否 1是',
  `last_online_at`    datetime         NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '最后在线时间，1970-01-01 00:00:00=从未在线',
  `status`            tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`            varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`        tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`           int unsigned     NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_printer_name` (`tenant_id`,`store_id`,`printer_name`),
  KEY `idx_sn` (`tenant_id`,`sn`),
  KEY `idx_station` (`tenant_id`,`station_id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='打印机';

-- ----------------------------------------------------------------------------
-- 15. dev_printer_template 小票模板（门店级）
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `dev_printer_template` (
  `id`                bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`         bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `template_name`     varchar(64)      NOT NULL DEFAULT ''     COMMENT '模板名称',
  `template_type`     tinyint unsigned NOT NULL DEFAULT 1      COMMENT '模板类型：1结账单 2预结单 3后厨单 4交班单 5标签',
  `paper_width`       tinyint unsigned NOT NULL DEFAULT 2      COMMENT '纸张宽度：1=58mm 2=80mm 3=标签纸',
  `print_copy_qty`    tinyint unsigned NOT NULL DEFAULT 1      COMMENT '默认打印份数',
  `content_html`      mediumtext       NOT NULL                COMMENT '模板内容（HTML/富文本，含${}占位符）',
  `is_default`        tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否默认模板：0否 1是',
  `status`            tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`            varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`        tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`           int unsigned     NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_template_name` (`tenant_id`,`store_id`,`template_name`),
  KEY `idx_template_type` (`tenant_id`,`template_type`,`status`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='小票模板';

-- ----------------------------------------------------------------------------
-- 16. dev_device 设备管理（门店级）
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `dev_device` (
  `id`                bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`         bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `device_no`         varchar(32)      NOT NULL DEFAULT ''     COMMENT '设备编号',
  `device_name`       varchar(64)      NOT NULL DEFAULT ''     COMMENT '设备名称',
  `device_type`       tinyint unsigned NOT NULL DEFAULT 1      COMMENT '设备类型：1收银机 2KDS 3自助机 4打印机 5扫码枪 6称重秤',
  `sn`                varchar(64)      NOT NULL DEFAULT ''     COMMENT '设备序列号',
  `app_version`       varchar(32)      NOT NULL DEFAULT ''     COMMENT '客户端版本号',
  `online_status`     tinyint unsigned NOT NULL DEFAULT 0      COMMENT '在线状态：0离线 1在线 2异常',
  `last_heartbeat_at` datetime         NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '最后心跳时间，1970-01-01 00:00:00=从未心跳',
  `bind_user_id`      bigint unsigned  NOT NULL DEFAULT 0      COMMENT '绑定操作员ID，0=未绑定 [FK→emp_user.id]',
  `ip`                varchar(64)      NOT NULL DEFAULT ''     COMMENT '设备IP',
  `mac_address`       varchar(64)      NOT NULL DEFAULT ''     COMMENT 'MAC地址',
  `status`            tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`            varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`        tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`           int unsigned     NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_device_no` (`tenant_id`,`device_no`),
  KEY `idx_sn` (`tenant_id`,`sn`),
  KEY `idx_bind_user` (`tenant_id`,`bind_user_id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='设备管理';

-- 13-cfg.sql 结束（16 张表）
