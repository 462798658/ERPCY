-- =============================================================================
-- 文件：99-fk-optional.sql
-- 用途：可选——为主数据域补充数据库级物理外键（强约束模式）
-- 说明：
--   1. 主 DDL 脚本（10~22）不声明物理外键，关系由 [FK→表.列] 注释 + 索引表达；
--   2. 仅在「单库部署 + 无分库分表 + 无按日归档」场景下建议执行本脚本；
--   3. 执行顺序：10~22 全部执行完成后再执行本脚本；
--   4. 本脚本仅覆盖主数据域与强父子关系，交易流水表刻意不加外键（归档/批量写入）；
--   5. 各表索引均以 tenant_id 开头，外键列不是索引最左列，MySQL 会自动为外键列
--      创建单列索引（约 50 个），属预期行为；如不希望冗余索引，请先手工补齐外键列索引；
--   6. 执行前请备份；如需回滚，按文件末尾的回滚语句逐条删除约束。
-- 数据库：MySQL 8.0.32+
-- 生成日期：2026-12-12
-- =============================================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- -----------------------------------------------------------------------------
-- 1. 租户 → 组织/账号
-- -----------------------------------------------------------------------------
ALTER TABLE `org_region` ADD CONSTRAINT `fk_org_region_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `sys_tenant` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE `org_store` ADD CONSTRAINT `fk_org_store_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `sys_tenant` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE `emp_user` ADD CONSTRAINT `fk_emp_user_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `sys_tenant` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE `emp_role` ADD CONSTRAINT `fk_emp_role_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `sys_tenant` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;

-- -----------------------------------------------------------------------------
-- 2. 门店 → 桌台 / 仓库 / 设备 / 餐段
-- -----------------------------------------------------------------------------
ALTER TABLE `tbl_area` ADD CONSTRAINT `fk_tbl_area_store` FOREIGN KEY (`store_id`) REFERENCES `org_store` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE `tbl_table` ADD CONSTRAINT `fk_tbl_table_area` FOREIGN KEY (`area_id`) REFERENCES `tbl_area` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE `tbl_table_session` ADD CONSTRAINT `fk_tbl_session_table` FOREIGN KEY (`table_id`) REFERENCES `tbl_table` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE `org_store_meal_period` ADD CONSTRAINT `fk_meal_period_store` FOREIGN KEY (`store_id`) REFERENCES `org_store` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE `inv_warehouse` ADD CONSTRAINT `fk_inv_warehouse_store` FOREIGN KEY (`store_id`) REFERENCES `org_store` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE `dev_device` ADD CONSTRAINT `fk_dev_device_store` FOREIGN KEY (`store_id`) REFERENCES `org_store` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE `dev_printer` ADD CONSTRAINT `fk_dev_printer_store` FOREIGN KEY (`store_id`) REFERENCES `org_store` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;

-- -----------------------------------------------------------------------------
-- 3. 员工 / 角色 / 权限
-- -----------------------------------------------------------------------------
ALTER TABLE `emp_user_role` ADD CONSTRAINT `fk_user_role_user` FOREIGN KEY (`user_id`) REFERENCES `emp_user` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;
ALTER TABLE `emp_user_role` ADD CONSTRAINT `fk_user_role_role` FOREIGN KEY (`role_id`) REFERENCES `emp_role` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE `emp_role_permission` ADD CONSTRAINT `fk_role_perm_role` FOREIGN KEY (`role_id`) REFERENCES `emp_role` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;
ALTER TABLE `emp_role_permission` ADD CONSTRAINT `fk_role_perm_perm` FOREIGN KEY (`permission_id`) REFERENCES `emp_permission` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE `emp_user_store` ADD CONSTRAINT `fk_user_store_user` FOREIGN KEY (`user_id`) REFERENCES `emp_user` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;
ALTER TABLE `emp_user_store` ADD CONSTRAINT `fk_user_store_store` FOREIGN KEY (`store_id`) REFERENCES `org_store` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE `emp_employee` ADD CONSTRAINT `fk_employee_store` FOREIGN KEY (`store_id`) REFERENCES `org_store` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;

-- -----------------------------------------------------------------------------
-- 4. 菜品域（强父子）
-- -----------------------------------------------------------------------------
ALTER TABLE `dish_sku` ADD CONSTRAINT `fk_dish_sku_dish` FOREIGN KEY (`dish_id`) REFERENCES `dish_info` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;
ALTER TABLE `dish_spec_item` ADD CONSTRAINT `fk_spec_item_group` FOREIGN KEY (`group_id`) REFERENCES `dish_spec_group` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;
ALTER TABLE `dish_flavor_item` ADD CONSTRAINT `fk_flavor_item_group` FOREIGN KEY (`group_id`) REFERENCES `dish_flavor_group` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;
ALTER TABLE `dish_store_config` ADD CONSTRAINT `fk_store_config_dish` FOREIGN KEY (`dish_id`) REFERENCES `dish_info` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;
ALTER TABLE `dish_package_group` ADD CONSTRAINT `fk_pkg_group_pkg` FOREIGN KEY (`package_id`) REFERENCES `dish_package` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;
ALTER TABLE `dish_package_item` ADD CONSTRAINT `fk_pkg_item_pkg` FOREIGN KEY (`package_id`) REFERENCES `dish_package` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;
ALTER TABLE `dish_package_item` ADD CONSTRAINT `fk_pkg_item_dish` FOREIGN KEY (`dish_id`) REFERENCES `dish_info` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE `dish_tag_rel` ADD CONSTRAINT `fk_tag_rel_dish` FOREIGN KEY (`dish_id`) REFERENCES `dish_info` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;
ALTER TABLE `dish_tag_rel` ADD CONSTRAINT `fk_tag_rel_tag` FOREIGN KEY (`tag_id`) REFERENCES `dish_tag` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;
ALTER TABLE `dish_multi_eat` ADD CONSTRAINT `fk_multi_eat_dish` FOREIGN KEY (`dish_id`) REFERENCES `dish_info` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;
ALTER TABLE `dish_multi_eat_item` ADD CONSTRAINT `fk_multi_eat_item_plan` FOREIGN KEY (`plan_id`) REFERENCES `dish_multi_eat` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;

-- -----------------------------------------------------------------------------
-- 5. 订单域（仅订单头与明细的强父子关系）
-- -----------------------------------------------------------------------------
ALTER TABLE `ord_order_item` ADD CONSTRAINT `fk_order_item_order` FOREIGN KEY (`order_id`) REFERENCES `ord_order` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE `ord_order_item_flavor` ADD CONSTRAINT `fk_item_flavor_item` FOREIGN KEY (`order_item_id`) REFERENCES `ord_order_item` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;
ALTER TABLE `ord_order_item_combo` ADD CONSTRAINT `fk_item_combo_parent` FOREIGN KEY (`parent_item_id`) REFERENCES `ord_order_item` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;
ALTER TABLE `ord_order_payment` ADD CONSTRAINT `fk_order_payment_order` FOREIGN KEY (`order_id`) REFERENCES `ord_order` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE `ord_order_discount` ADD CONSTRAINT `fk_order_discount_order` FOREIGN KEY (`order_id`) REFERENCES `ord_order` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE `ord_cart_item` ADD CONSTRAINT `fk_cart_item_cart` FOREIGN KEY (`cart_id`) REFERENCES `ord_cart` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;

-- -----------------------------------------------------------------------------
-- 6. 会员域
-- -----------------------------------------------------------------------------
ALTER TABLE `mbr_wallet` ADD CONSTRAINT `fk_wallet_member` FOREIGN KEY (`member_id`) REFERENCES `mbr_info` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE `mbr_card` ADD CONSTRAINT `fk_card_member` FOREIGN KEY (`member_id`) REFERENCES `mbr_info` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE `mbr_group_member` ADD CONSTRAINT `fk_group_member_group` FOREIGN KEY (`group_id`) REFERENCES `mbr_group` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;
ALTER TABLE `mbr_group_member` ADD CONSTRAINT `fk_group_member_member` FOREIGN KEY (`member_id`) REFERENCES `mbr_info` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;

-- -----------------------------------------------------------------------------
-- 7. 营销域
-- -----------------------------------------------------------------------------
ALTER TABLE `mkt_promotion_rule` ADD CONSTRAINT `fk_promotion_rule_promotion` FOREIGN KEY (`promotion_id`) REFERENCES `mkt_promotion` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;
ALTER TABLE `mkt_promotion_scope` ADD CONSTRAINT `fk_promotion_scope_promotion` FOREIGN KEY (`promotion_id`) REFERENCES `mkt_promotion` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;
ALTER TABLE `mkt_activity_rule` ADD CONSTRAINT `fk_activity_rule_activity` FOREIGN KEY (`activity_id`) REFERENCES `mkt_activity` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;
ALTER TABLE `mkt_coupon_instance` ADD CONSTRAINT `fk_coupon_instance_template` FOREIGN KEY (`template_id`) REFERENCES `mkt_coupon_template` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;

-- -----------------------------------------------------------------------------
-- 8. 库存域
-- -----------------------------------------------------------------------------
ALTER TABLE `inv_dish_material` ADD CONSTRAINT `fk_dish_material_dish` FOREIGN KEY (`dish_id`) REFERENCES `dish_info` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;
ALTER TABLE `inv_dish_material` ADD CONSTRAINT `fk_dish_material_material` FOREIGN KEY (`material_id`) REFERENCES `inv_material` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE `inv_stock` ADD CONSTRAINT `fk_stock_warehouse` FOREIGN KEY (`warehouse_id`) REFERENCES `inv_warehouse` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE `inv_stock` ADD CONSTRAINT `fk_stock_material` FOREIGN KEY (`material_id`) REFERENCES `inv_material` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE `inv_bill_item` ADD CONSTRAINT `fk_bill_item_bill` FOREIGN KEY (`bill_id`) REFERENCES `inv_bill` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;

-- -----------------------------------------------------------------------------
-- 9. 外卖域
-- -----------------------------------------------------------------------------
ALTER TABLE `o2o_shop_bind` ADD CONSTRAINT `fk_shop_bind_store` FOREIGN KEY (`store_id`) REFERENCES `org_store` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE `o2o_order_item` ADD CONSTRAINT `fk_o2o_item_order` FOREIGN KEY (`o2o_order_id`) REFERENCES `o2o_order` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;
ALTER TABLE `o2o_settlement_item` ADD CONSTRAINT `fk_settle_item_settle` FOREIGN KEY (`settlement_id`) REFERENCES `o2o_settlement` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;

-- -----------------------------------------------------------------------------
-- 10. 财务域
-- -----------------------------------------------------------------------------
ALTER TABLE `fin_shift_payment` ADD CONSTRAINT `fk_shift_payment_shift` FOREIGN KEY (`shift_id`) REFERENCES `fin_shift` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;
ALTER TABLE `fin_shift_cash` ADD CONSTRAINT `fk_shift_cash_shift` FOREIGN KEY (`shift_id`) REFERENCES `fin_shift` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;
ALTER TABLE `fin_daily_close_detail` ADD CONSTRAINT `fk_close_detail_close` FOREIGN KEY (`close_id`) REFERENCES `fin_daily_close` (`id`) ON DELETE CASCADE ON UPDATE RESTRICT;
ALTER TABLE `fin_credit_bill` ADD CONSTRAINT `fk_credit_bill_account` FOREIGN KEY (`credit_account_id`) REFERENCES `fin_credit_account` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;
ALTER TABLE `fin_credit_repay` ADD CONSTRAINT `fk_credit_repay_account` FOREIGN KEY (`credit_account_id`) REFERENCES `fin_credit_account` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;

SET FOREIGN_KEY_CHECKS = 1;

-- =============================================================================
-- 回滚脚本（按需逐条执行）
-- =============================================================================
-- ALTER TABLE `org_region` DROP FOREIGN KEY `fk_org_region_tenant`;
-- ALTER TABLE `org_store` DROP FOREIGN KEY `fk_org_store_tenant`;
-- ALTER TABLE `emp_user` DROP FOREIGN KEY `fk_emp_user_tenant`;
-- ALTER TABLE `emp_role` DROP FOREIGN KEY `fk_emp_role_tenant`;
-- ALTER TABLE `tbl_area` DROP FOREIGN KEY `fk_tbl_area_store`;
-- ALTER TABLE `tbl_table` DROP FOREIGN KEY `fk_tbl_table_area`;
-- ALTER TABLE `tbl_table_session` DROP FOREIGN KEY `fk_tbl_session_table`;
-- ALTER TABLE `org_store_meal_period` DROP FOREIGN KEY `fk_meal_period_store`;
-- ALTER TABLE `inv_warehouse` DROP FOREIGN KEY `fk_inv_warehouse_store`;
-- ALTER TABLE `dev_device` DROP FOREIGN KEY `fk_dev_device_store`;
-- ALTER TABLE `dev_printer` DROP FOREIGN KEY `fk_dev_printer_store`;
-- ALTER TABLE `emp_user_role` DROP FOREIGN KEY `fk_user_role_user`, DROP FOREIGN KEY `fk_user_role_role`;
-- ALTER TABLE `emp_role_permission` DROP FOREIGN KEY `fk_role_perm_role`, DROP FOREIGN KEY `fk_role_perm_perm`;
-- ALTER TABLE `emp_user_store` DROP FOREIGN KEY `fk_user_store_user`, DROP FOREIGN KEY `fk_user_store_store`;
-- ALTER TABLE `emp_employee` DROP FOREIGN KEY `fk_employee_store`;
-- ALTER TABLE `dish_sku` DROP FOREIGN KEY `fk_dish_sku_dish`;
-- ALTER TABLE `dish_spec_item` DROP FOREIGN KEY `fk_spec_item_group`;
-- ALTER TABLE `dish_flavor_item` DROP FOREIGN KEY `fk_flavor_item_group`;
-- ALTER TABLE `dish_store_config` DROP FOREIGN KEY `fk_store_config_dish`;
-- ALTER TABLE `dish_package_group` DROP FOREIGN KEY `fk_pkg_group_pkg`;
-- ALTER TABLE `dish_package_item` DROP FOREIGN KEY `fk_pkg_item_pkg`, DROP FOREIGN KEY `fk_pkg_item_dish`;
-- ALTER TABLE `dish_tag_rel` DROP FOREIGN KEY `fk_tag_rel_dish`, DROP FOREIGN KEY `fk_tag_rel_tag`;
-- ALTER TABLE `dish_multi_eat` DROP FOREIGN KEY `fk_multi_eat_dish`;
-- ALTER TABLE `dish_multi_eat_item` DROP FOREIGN KEY `fk_multi_eat_item_plan`;
-- ALTER TABLE `ord_order_item` DROP FOREIGN KEY `fk_order_item_order`;
-- ALTER TABLE `ord_order_item_flavor` DROP FOREIGN KEY `fk_item_flavor_item`;
-- ALTER TABLE `ord_order_item_combo` DROP FOREIGN KEY `fk_item_combo_parent`;
-- ALTER TABLE `ord_order_payment` DROP FOREIGN KEY `fk_order_payment_order`;
-- ALTER TABLE `ord_order_discount` DROP FOREIGN KEY `fk_order_discount_order`;
-- ALTER TABLE `ord_cart_item` DROP FOREIGN KEY `fk_cart_item_cart`;
-- ALTER TABLE `mbr_wallet` DROP FOREIGN KEY `fk_wallet_member`;
-- ALTER TABLE `mbr_card` DROP FOREIGN KEY `fk_card_member`;
-- ALTER TABLE `mbr_group_member` DROP FOREIGN KEY `fk_group_member_group`, DROP FOREIGN KEY `fk_group_member_member`;
-- ALTER TABLE `mkt_promotion_rule` DROP FOREIGN KEY `fk_promotion_rule_promotion`;
-- ALTER TABLE `mkt_promotion_scope` DROP FOREIGN KEY `fk_promotion_scope_promotion`;
-- ALTER TABLE `mkt_activity_rule` DROP FOREIGN KEY `fk_activity_rule_activity`;
-- ALTER TABLE `mkt_coupon_instance` DROP FOREIGN KEY `fk_coupon_instance_template`;
-- ALTER TABLE `inv_dish_material` DROP FOREIGN KEY `fk_dish_material_dish`, DROP FOREIGN KEY `fk_dish_material_material`;
-- ALTER TABLE `inv_stock` DROP FOREIGN KEY `fk_stock_warehouse`, DROP FOREIGN KEY `fk_stock_material`;
-- ALTER TABLE `inv_bill_item` DROP FOREIGN KEY `fk_bill_item_bill`;
-- ALTER TABLE `o2o_shop_bind` DROP FOREIGN KEY `fk_shop_bind_store`;
-- ALTER TABLE `o2o_order_item` DROP FOREIGN KEY `fk_o2o_item_order`;
-- ALTER TABLE `o2o_settlement_item` DROP FOREIGN KEY `fk_settle_item_settle`;
-- ALTER TABLE `fin_shift_payment` DROP FOREIGN KEY `fk_shift_payment_shift`;
-- ALTER TABLE `fin_shift_cash` DROP FOREIGN KEY `fk_shift_cash_shift`;
-- ALTER TABLE `fin_daily_close_detail` DROP FOREIGN KEY `fk_close_detail_close`;
-- ALTER TABLE `fin_credit_bill` DROP FOREIGN KEY `fk_credit_bill_account`;
-- ALTER TABLE `fin_credit_repay` DROP FOREIGN KEY `fk_credit_repay_account`;
