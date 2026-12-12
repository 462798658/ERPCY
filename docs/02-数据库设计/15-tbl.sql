-- =============================================================================
-- 文件：15-tbl.sql
-- 用途：桌台域建表脚本（区域、桌台、附加费、开台会话、桌台日志、预订、排队、并台关系）
-- 域：tbl_ 桌台
-- 表数量：8
-- 加载顺序：6（依赖 10-sys / 11-org / 12-emp / 13-cfg / 14-dish，被 16-ord 引用）
-- 数据库：MySQL 8.0.32+ / InnoDB / utf8mb4 / utf8mb4_0900_ai_ci / ROW_FORMAT=DYNAMIC
-- 生成日期：2026-12-12
-- 说明：不声明物理外键约束，表间关系由字段注释 [FK→表.列] + 必备索引表达
-- =============================================================================

SET NAMES utf8mb4;

-- -----------------------------------------------------------------------------
-- 1. tbl_area 桌台区域
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `tbl_area` (
  `id`          bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`   bigint unsigned NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`    bigint unsigned NOT NULL DEFAULT 0      COMMENT '门店ID，0=总部/全域 [FK→org_store.id]',
  `area_no`     varchar(32)     NOT NULL DEFAULT ''     COMMENT '区域编码（门店内唯一）',
  `area_name`   varchar(64)     NOT NULL DEFAULT ''     COMMENT '区域名称',
  `floor_no`    varchar(16)     NOT NULL DEFAULT ''     COMMENT '楼层号，如 1F、2F、-1F',
  `area_type`   tinyint unsigned NOT NULL DEFAULT 1     COMMENT '区域类型：1大厅 2包间区 3吧台区 4露台 5外摆 9其他',
  `seat_count`  int unsigned    NOT NULL DEFAULT 0      COMMENT '区域座位数合计',
  `is_show_map` tinyint unsigned NOT NULL DEFAULT 1     COMMENT '是否在点餐/收银台桌图显示：0否 1是',
  `sort_no`     int unsigned    NOT NULL DEFAULT 0      COMMENT '排序号，升序',
  `status`      tinyint unsigned NOT NULL DEFAULT 1     COMMENT '状态：0停用 1启用',
  `remark`      varchar(255)    NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`  bigint unsigned NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`  datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`  bigint unsigned NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`  datetime        NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`  tinyint unsigned NOT NULL DEFAULT 0     COMMENT '删除标记：0否 1是',
  `version`     int unsigned    NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_area_no` (`tenant_id`,`store_id`,`area_no`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_status` (`tenant_id`,`store_id`,`status`,`sort_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='桌台区域';

-- -----------------------------------------------------------------------------
-- 2. tbl_table 桌台
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `tbl_table` (
  `id`                  bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`           bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`            bigint unsigned  NOT NULL DEFAULT 0      COMMENT '门店ID [FK→org_store.id]',
  `area_id`             bigint unsigned  NOT NULL DEFAULT 0      COMMENT '桌台区域ID [FK→tbl_area.id]',
  `table_no`            varchar(32)      NOT NULL DEFAULT ''     COMMENT '桌台编号（门店内唯一），如 A01',
  `table_name`          varchar(64)      NOT NULL DEFAULT ''     COMMENT '桌台名称，如 A区01号桌',
  `table_type`          tinyint unsigned NOT NULL DEFAULT 1      COMMENT '桌台类型：1小桌 2中桌 3大桌 4包间 5吧台',
  `seat_count`          int unsigned     NOT NULL DEFAULT 0      COMMENT '座位数',
  `min_consume_amount`  decimal(14,2)    NOT NULL DEFAULT 0.00   COMMENT '最低消费金额（元），0=不限',
  `service_fee_rate`    decimal(9,6)     NOT NULL DEFAULT 0.000000 COMMENT '服务费率，0.100000=10%',
  `qr_code`             varchar(255)     NOT NULL DEFAULT ''     COMMENT '桌台二维码内容/URL（扫码点餐用）',
  `current_session_id`  bigint unsigned  NOT NULL DEFAULT 0      COMMENT '当前开台会话ID，0=未开台 [FK→tbl_table_session.id]',
  `table_status`        tinyint unsigned NOT NULL DEFAULT 0      COMMENT '桌台状态：0空闲 1占用 2待结账 3已预订 4清洁中 5停用',
  `is_temp_table`       tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否临时桌台：0否 1是',
  `sort_no`             int unsigned     NOT NULL DEFAULT 0      COMMENT '排序号，升序',
  `status`              tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`              varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`          datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`          bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`          datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`          tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`             int unsigned     NOT NULL DEFAULT 0      COMMENT '乐观锁版本号（开台/清台并发控制）',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_table_no` (`tenant_id`,`store_id`,`table_no`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_area` (`tenant_id`,`store_id`,`area_id`),
  KEY `idx_status` (`tenant_id`,`store_id`,`table_status`,`sort_no`),
  KEY `idx_session` (`tenant_id`,`current_session_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='桌台';

-- -----------------------------------------------------------------------------
-- 3. tbl_surcharge 附加费设置
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `tbl_surcharge` (
  `id`               bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`        bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`         bigint unsigned  NOT NULL DEFAULT 0      COMMENT '门店ID [FK→org_store.id]',
  `surcharge_code`   varchar(32)      NOT NULL DEFAULT ''     COMMENT '附加费编码（门店内唯一）',
  `surcharge_name`   varchar(64)      NOT NULL DEFAULT ''     COMMENT '附加费名称，如 茶位费',
  `surcharge_type`   tinyint unsigned NOT NULL DEFAULT 1      COMMENT '附加费类型：1茶位费 2服务费 3包间费 4开瓶费 9其他',
  `calc_type`        tinyint unsigned NOT NULL DEFAULT 1      COMMENT '计算方式：1按人 2按桌 3按比例（订单金额）',
  `amount`           decimal(14,2)    NOT NULL DEFAULT 0.00   COMMENT '固定金额（元），按人/按桌时生效',
  `rate`             decimal(9,6)     NOT NULL DEFAULT 0.000000 COMMENT '比例值，0.100000=10%，按比例时生效',
  `min_amount`       decimal(14,2)    NOT NULL DEFAULT 0.00   COMMENT '单笔最低收费金额（元）',
  `max_amount`       decimal(14,2)    NOT NULL DEFAULT 0.00   COMMENT '单笔最高收费金额（元），0=不限',
  `apply_area_json`  json             DEFAULT NULL            COMMENT '适用区域/桌台范围JSON，如 {"area_ids":[1,2],"table_ids":[]}，空=全部',
  `meal_period_json` json             DEFAULT NULL            COMMENT '适用餐段JSON，如 {"period_ids":[1,2]}，空=全部餐段',
  `is_auto`          tinyint unsigned NOT NULL DEFAULT 1      COMMENT '是否开台自动计算并计入订单：0否 1是',
  `is_can_cancel`    tinyint unsigned NOT NULL DEFAULT 1      COMMENT '是否允许收银员手工取消：0否 1是',
  `start_time`       datetime         NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '生效开始时间',
  `end_time`         datetime         NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '生效结束时间，1970-01-01 00:00:00=长期有效',
  `sort_no`          int unsigned     NOT NULL DEFAULT 0      COMMENT '排序号，升序',
  `status`           tinyint unsigned NOT NULL DEFAULT 1      COMMENT '状态：0停用 1启用',
  `remark`           varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`       bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`       datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`       bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`       datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`       tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`          int unsigned     NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_surcharge_code` (`tenant_id`,`store_id`,`surcharge_code`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_type` (`tenant_id`,`store_id`,`surcharge_type`,`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='附加费设置（茶位费/服务费/包间费等）';

-- -----------------------------------------------------------------------------
-- 4. tbl_table_session 开台记录（台位会话）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `tbl_table_session` (
  `id`               bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`        bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`         bigint unsigned  NOT NULL DEFAULT 0      COMMENT '门店ID [FK→org_store.id]',
  `session_no`       varchar(32)      NOT NULL DEFAULT ''     COMMENT '开台会话号（堂食单前置单据号，全局唯一）',
  `table_id`         bigint unsigned  NOT NULL DEFAULT 0      COMMENT '桌台ID [FK→tbl_table.id]',
  `table_no`         varchar(32)      NOT NULL DEFAULT ''     COMMENT '桌台编号快照',
  `order_id`         bigint unsigned  NOT NULL DEFAULT 0      COMMENT '当前关联主订单ID（堂食单），0=未点单 [FK→ord_order.id]',
  `reservation_id`   bigint unsigned  NOT NULL DEFAULT 0      COMMENT '来源预订ID，0=非预订到店 [FK→tbl_reservation.id]',
  `open_type`        tinyint unsigned NOT NULL DEFAULT 1      COMMENT '开台方式：1开台 2预订到店 3并台 4扫码开台',
  `biz_date`         date             NOT NULL DEFAULT '1970-01-01' COMMENT '营业日（支持跨天营业）',
  `guest_qty`        int unsigned     NOT NULL DEFAULT 0      COMMENT '就餐人数',
  `adult_qty`        int unsigned     NOT NULL DEFAULT 0      COMMENT '成人数',
  `child_qty`        int unsigned     NOT NULL DEFAULT 0      COMMENT '儿童数',
  `waiter_id`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '服务员用户ID [FK→emp_user.id]',
  `open_user_id`     bigint unsigned  NOT NULL DEFAULT 0      COMMENT '开台操作人用户ID [FK→emp_user.id]',
  `close_user_id`    bigint unsigned  NOT NULL DEFAULT 0      COMMENT '清台操作人用户ID，0=未清台 [FK→emp_user.id]',
  `open_at`          datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '开台时间',
  `first_order_at`   datetime         NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '首次下单时间',
  `checkout_at`      datetime         NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '结账时间',
  `close_at`         datetime         NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '清台时间',
  `session_status`   tinyint unsigned NOT NULL DEFAULT 0      COMMENT '会话状态：0进行中 1已结账 2已清台 3已撤台',
  `turn_seq`         int unsigned     NOT NULL DEFAULT 1      COMMENT '翻台序号（同一桌台当日第几次开台，从1开始）',
  `is_merged`        tinyint unsigned NOT NULL DEFAULT 0      COMMENT '是否处于并台状态：0否 1是（并台为主会话）',
  `merge_main_session_id` bigint unsigned NOT NULL DEFAULT 0  COMMENT '并台后归属的主会话ID，0=自身为主 [FK→tbl_table_session.id]',
  `cancel_reason`    varchar(255)     NOT NULL DEFAULT ''     COMMENT '撤台原因',
  `remark`           varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`       bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`       datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`       bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`       datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`       tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`          int unsigned     NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_session_no` (`tenant_id`,`session_no`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_table` (`tenant_id`,`store_id`,`table_id`,`session_status`),
  KEY `idx_order` (`tenant_id`,`order_id`),
  KEY `idx_open_at` (`tenant_id`,`store_id`,`biz_date`,`open_at`),
  KEY `idx_main_session` (`tenant_id`,`merge_main_session_id`),
  KEY `idx_reservation` (`tenant_id`,`reservation_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='开台记录（台位会话，一桌可多次开台）';

-- -----------------------------------------------------------------------------
-- 5. tbl_table_log 桌台操作日志
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `tbl_table_log` (
  `id`             bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`      bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`       bigint unsigned  NOT NULL DEFAULT 0      COMMENT '门店ID [FK→org_store.id]',
  `table_id`       bigint unsigned  NOT NULL DEFAULT 0      COMMENT '桌台ID [FK→tbl_table.id]',
  `table_no`       varchar(32)      NOT NULL DEFAULT ''     COMMENT '桌台编号快照',
  `session_id`     bigint unsigned  NOT NULL DEFAULT 0      COMMENT '开台会话ID，0=无会话 [FK→tbl_table_session.id]',
  `oper_type`      tinyint unsigned NOT NULL DEFAULT 0      COMMENT '操作类型：1开台 2换台 3并台 4拆台 5清台 6预订 7取消预订 8改桌台状态',
  `from_table_id`  bigint unsigned  NOT NULL DEFAULT 0      COMMENT '变更前桌台ID，0=无 [FK→tbl_table.id]',
  `to_table_id`    bigint unsigned  NOT NULL DEFAULT 0      COMMENT '变更后桌台ID，0=无 [FK→tbl_table.id]',
  `from_status`    tinyint unsigned NOT NULL DEFAULT 0      COMMENT '变更前桌台状态：0空闲 1占用 2待结账 3已预订 4清洁中 5停用',
  `to_status`      tinyint unsigned NOT NULL DEFAULT 0      COMMENT '变更后桌台状态：0空闲 1占用 2待结账 3已预订 4清洁中 5停用',
  `content`        varchar(500)     NOT NULL DEFAULT ''     COMMENT '操作说明/详情',
  `operator_id`    bigint unsigned  NOT NULL DEFAULT 0      COMMENT '操作人用户ID [FK→emp_user.id]',
  `oper_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '操作时间',
  `remark`         varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`     bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`     datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`     bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`     datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`     tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  PRIMARY KEY (`id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_table` (`tenant_id`,`store_id`,`table_id`,`oper_at`),
  KEY `idx_session` (`tenant_id`,`session_id`),
  KEY `idx_oper_at` (`tenant_id`,`store_id`,`oper_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='桌台操作日志（开台/换台/并台/拆台/清台）';

-- -----------------------------------------------------------------------------
-- 6. tbl_reservation 预订
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `tbl_reservation` (
  `id`               bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`        bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`         bigint unsigned  NOT NULL DEFAULT 0      COMMENT '门店ID [FK→org_store.id]',
  `reserve_no`       varchar(32)      NOT NULL DEFAULT ''     COMMENT '预订单号（全局唯一）',
  `table_id`         bigint unsigned  NOT NULL DEFAULT 0      COMMENT '预订桌台ID，0=未指定桌台 [FK→tbl_table.id]',
  `table_no`         varchar(32)      NOT NULL DEFAULT ''     COMMENT '桌台编号快照',
  `member_id`        bigint unsigned  NOT NULL DEFAULT 0      COMMENT '会员ID，0=非会员 [FK→mbr_info.id]',
  `contact_name`     varchar(64)      NOT NULL DEFAULT ''     COMMENT '联系人姓名',
  `contact_phone`    varchar(20)      NOT NULL DEFAULT ''     COMMENT '联系电话',
  `guest_qty`        int unsigned     NOT NULL DEFAULT 0      COMMENT '预订就餐人数',
  `reserve_date`     date             NOT NULL DEFAULT '1970-01-01' COMMENT '预订日期（营业日）',
  `reserve_time`     datetime         NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '预订到店时间（含日期时间）',
  `arrive_time`      datetime         NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '实际到店时间',
  `arrive_grace_min` int unsigned     NOT NULL DEFAULT 15     COMMENT '到店保留时长（分钟），超时自动置为已超时',
  `reserve_status`   tinyint unsigned NOT NULL DEFAULT 0      COMMENT '预订状态：0待到店 1已到店 2已取消 3已超时 4已入座 5已爽约',
  `session_id`       bigint unsigned  NOT NULL DEFAULT 0      COMMENT '到店开台会话ID，0=未开台 [FK→tbl_table_session.id]',
  `deposit_amount`   decimal(14,2)    NOT NULL DEFAULT 0.00   COMMENT '订金金额（元）',
  `deposit_pay_status` tinyint unsigned NOT NULL DEFAULT 0    COMMENT '订金支付状态：0未支付 1支付中 2已支付 3部分退款 4全额退款 5支付失败',
  `deposit_pay_no`   varchar(32)      NOT NULL DEFAULT ''     COMMENT '订金支付流水号 [FK→ord_order_payment.pay_no]',
  `source`           tinyint unsigned NOT NULL DEFAULT 1      COMMENT '预订来源：1电话 2小程序 3美团/点评 4到店 5扫码 9其他',
  `confirm_user_id`  bigint unsigned  NOT NULL DEFAULT 0      COMMENT '受理人用户ID [FK→emp_user.id]',
  `cancel_at`        datetime         NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '取消时间',
  `cancel_reason`    varchar(255)     NOT NULL DEFAULT ''     COMMENT '取消原因',
  `remark`           varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注（忌口、生日、包间需求等）',
  `created_by`       bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`       datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`       bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`       datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`       tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`          int unsigned     NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_reserve_no` (`tenant_id`,`reserve_no`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_date_status` (`tenant_id`,`store_id`,`reserve_date`,`reserve_status`),
  KEY `idx_table` (`tenant_id`,`store_id`,`table_id`,`reserve_date`),
  KEY `idx_member` (`tenant_id`,`member_id`),
  KEY `idx_phone` (`tenant_id`,`store_id`,`contact_phone`),
  KEY `idx_session` (`tenant_id`,`session_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='预订';

-- -----------------------------------------------------------------------------
-- 7. tbl_queue 排队叫号
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `tbl_queue` (
  `id`             bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`      bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`       bigint unsigned  NOT NULL DEFAULT 0      COMMENT '门店ID [FK→org_store.id]',
  `queue_no`       varchar(32)      NOT NULL DEFAULT ''     COMMENT '排队号，如 A001（门店+营业日内唯一）',
  `queue_date`     date             NOT NULL DEFAULT '1970-01-01' COMMENT '排队营业日',
  `queue_type`     tinyint unsigned NOT NULL DEFAULT 1      COMMENT '排队桌型：1小桌 2中桌 3大桌 4包间',
  `guest_qty`      int unsigned     NOT NULL DEFAULT 0      COMMENT '就餐人数',
  `phone`          varchar(20)      NOT NULL DEFAULT ''     COMMENT '取号人手机号（用于叫号短信）',
  `member_id`      bigint unsigned  NOT NULL DEFAULT 0      COMMENT '会员ID，0=非会员 [FK→mbr_info.id]',
  `take_no_at`     datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '取号时间',
  `call_at`        datetime         NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '最近一次叫号时间',
  `call_times`     int unsigned     NOT NULL DEFAULT 0      COMMENT '叫号次数',
  `seat_at`        datetime         NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '入座时间',
  `table_id`       bigint unsigned  NOT NULL DEFAULT 0      COMMENT '入座桌台ID，0=未入座 [FK→tbl_table.id]',
  `session_id`     bigint unsigned  NOT NULL DEFAULT 0      COMMENT '入座开台会话ID，0=未开台 [FK→tbl_table_session.id]',
  `queue_status`   tinyint unsigned NOT NULL DEFAULT 0      COMMENT '排队状态：0等待 1已叫号 2已入座 3已过号 4已取消',
  `pass_at`        datetime         NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '过号时间',
  `cancel_at`      datetime         NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '取消时间',
  `cancel_reason`  varchar(255)     NOT NULL DEFAULT ''     COMMENT '取消原因',
  `remark`         varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`     bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`     datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`     bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`     datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`     tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`        int unsigned     NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_queue_no` (`tenant_id`,`store_id`,`queue_date`,`queue_no`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_date_status` (`tenant_id`,`store_id`,`queue_date`,`queue_status`),
  KEY `idx_member` (`tenant_id`,`member_id`),
  KEY `idx_phone` (`tenant_id`,`store_id`,`phone`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='排队叫号';

-- -----------------------------------------------------------------------------
-- 8. tbl_table_merge 并台/拆台关系
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `tbl_table_merge` (
  `id`               bigint unsigned  NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`        bigint unsigned  NOT NULL                COMMENT '租户ID [FK→sys_tenant.id]',
  `store_id`         bigint unsigned  NOT NULL DEFAULT 0      COMMENT '门店ID [FK→org_store.id]',
  `main_session_id`  bigint unsigned  NOT NULL DEFAULT 0      COMMENT '主会话ID（并台后承担结账的会话）[FK→tbl_table_session.id]',
  `sub_session_id`   bigint unsigned  NOT NULL DEFAULT 0      COMMENT '从会话ID（被并入的会话）[FK→tbl_table_session.id]',
  `main_table_id`    bigint unsigned  NOT NULL DEFAULT 0      COMMENT '主桌台ID [FK→tbl_table.id]',
  `sub_table_id`     bigint unsigned  NOT NULL DEFAULT 0      COMMENT '从桌台ID [FK→tbl_table.id]',
  `merge_type`       tinyint unsigned NOT NULL DEFAULT 1      COMMENT '合并类型：1并台 2拆台',
  `merge_status`     tinyint unsigned NOT NULL DEFAULT 0      COMMENT '关系状态：0已并台 1已拆台 2已作废',
  `merge_reason`     varchar(255)     NOT NULL DEFAULT ''     COMMENT '并台/拆台原因',
  `operator_id`      bigint unsigned  NOT NULL DEFAULT 0      COMMENT '操作人用户ID [FK→emp_user.id]',
  `approver_id`      bigint unsigned  NOT NULL DEFAULT 0      COMMENT '审批人用户ID，0=无需审批 [FK→emp_user.id]',
  `merged_at`        datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '并台时间',
  `split_at`         datetime         NOT NULL DEFAULT '1970-01-01 00:00:00' COMMENT '拆台时间，未拆台为默认值',
  `remark`           varchar(255)     NOT NULL DEFAULT ''     COMMENT '备注',
  `created_by`       bigint unsigned  NOT NULL DEFAULT 0      COMMENT '创建人用户ID [FK→emp_user.id]',
  `created_at`       datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_by`       bigint unsigned  NOT NULL DEFAULT 0      COMMENT '更新人用户ID [FK→emp_user.id]',
  `updated_at`       datetime         NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `is_deleted`       tinyint unsigned NOT NULL DEFAULT 0      COMMENT '删除标记：0否 1是',
  `version`          int unsigned     NOT NULL DEFAULT 0      COMMENT '乐观锁版本号',
  PRIMARY KEY (`id`),
  KEY `idx_t_store` (`tenant_id`,`store_id`),
  KEY `idx_main` (`tenant_id`,`main_session_id`,`merge_status`),
  KEY `idx_sub` (`tenant_id`,`sub_session_id`),
  KEY `idx_merged_at` (`tenant_id`,`store_id`,`merged_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci ROW_FORMAT=DYNAMIC COMMENT='并台/拆台关系';
