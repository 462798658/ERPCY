package com.meizizi.saas.module.basic.crud;

import com.meizizi.saas.common.error.BizException;
import com.meizizi.saas.common.error.ErrorCode;
import org.springframework.stereotype.Component;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * 基础资料中「结构同构」的配置类资源注册表。
 * 列表型资源统一走通用 CRUD，单例型资源（扫码点餐、KDS、叫号）走表单式读写。
 * 白名单同时承担字段校验与 SQL 拼接安全职责，未注册字段一律忽略。
 */
@Component("basicResourceRegistry")
public class BasicResourceRegistry {

    public enum FieldType { STRING, INT, DECIMAL, DATE }

    public record Field(String name, FieldType type, boolean required) {
    }

    public record Resource(String key, String table, String permPrefix, boolean storeScoped,
                           boolean singleton, String uniqueColumn, List<String> keywordColumns,
                           String orderBy, List<Field> fields) {

        public boolean hasField(String name) {
            return fields.stream().anyMatch(f -> f.name().equals(name));
        }
    }

    private static final Map<String, Resource> RESOURCES = new LinkedHashMap<>();

    private static Field str(String name, boolean required) {
        return new Field(name, FieldType.STRING, required);
    }

    private static Field num(String name, boolean required) {
        return new Field(name, FieldType.DECIMAL, required);
    }

    private static Field ints(String name, boolean required) {
        return new Field(name, FieldType.INT, required);
    }

    private static Field date(String name, boolean required) {
        return new Field(name, FieldType.DATE, required);
    }

    private static void list(String key, String table, String perm, boolean storeScoped,
                             String uniqueColumn, List<String> keywordColumns, String orderBy,
                             List<Field> fields) {
        RESOURCES.put(key, new Resource(key, table, perm, storeScoped, false,
                uniqueColumn, keywordColumns, orderBy, fields));
    }

    private static void form(String key, String table, String perm, List<Field> fields) {
        RESOURCES.put(key, new Resource(key, table, perm, true, true, null, List.of(),
                "id", fields));
    }

    static {
        list("unit", "dish_unit", "basic:unit", false, "unit_code",
                List.of("unit_name", "unit_code"), "sort_no, id", List.of(
                        str("unit_code", true), str("unit_name", true),
                        ints("unit_type", false), ints("is_decimal", false),
                        ints("sort_no", false), ints("status", false)));

        list("tag", "dish_tag", "basic:tag", false, "tag_name",
                List.of("tag_name"), "sort_no, id", List.of(
                        str("tag_name", true), str("tag_color", false), str("tag_icon", false),
                        ints("tag_type", false), ints("sort_no", false), ints("status", false)));

        list("financeCategory", "dish_finance_category", "basic:financeCategory", false,
                "finance_code", List.of("finance_name", "finance_code"), "sort_no, id", List.of(
                        str("finance_code", true), str("finance_name", true),
                        num("tax_rate", false), ints("sort_no", false), ints("status", false)));

        list("flavor", "dish_flavor_group", "basic:flavor", false, "group_name",
                List.of("group_name"), "sort_no, id", List.of(
                        str("group_name", true), ints("is_required", false),
                        ints("is_multiple", false), ints("max_select", false),
                        ints("sort_no", false), ints("status", false)));

        list("spec", "dish_spec_group", "basic:spec", false, "group_name",
                List.of("group_name"), "sort_no, id", List.of(
                        str("group_name", true), ints("is_multiple", false),
                        ints("sort_no", false), ints("status", false)));

        list("package", "dish_package", "basic:package", false, "package_no",
                List.of("package_name", "package_no"), "sort_no, id", List.of(
                        str("package_no", true), str("package_name", true),
                        ints("package_type", false), num("sale_price", false),
                        num("original_price", false), num("cost_price", false),
                        str("image_url", false), str("description", false),
                        date("valid_from", false), date("valid_to", false),
                        ints("sort_no", false), ints("status", false)));

        list("multiEat", "dish_multi_eat", "basic:multiEat", false, null,
                List.of("plan_name"), "id", List.of(
                        ints("dish_id", true), str("plan_name", true),
                        num("plan_price", false), ints("is_default", false),
                        ints("status", false)));

        list("dishCommission", "dish_commission_rule", "basic:dishCommission", false, null,
                List.of("rule_name"), "id", List.of(
                        ints("dish_id", false), ints("category_id", false),
                        str("rule_name", true), ints("calc_type", false),
                        num("commission_value", false), ints("apply_role", false),
                        ints("status", false)));

        list("mustOrder", "dish_must_order", "basic:mustOrder", false, null,
                List.of(), "id", List.of(
                        ints("dish_id", true), ints("must_type", false),
                        num("min_qty", false), ints("apply_scope", false),
                        ints("status", false)));

        list("payment", "cfg_payment_method", "basic:payment", false, "pay_code",
                List.of("pay_name", "pay_code"), "sort_no, id", List.of(
                        str("pay_code", true), str("pay_name", true),
                        ints("pay_type", false), str("channel_code", false),
                        ints("is_allow_refund", false), ints("is_need_check", false),
                        ints("is_need_change", false), ints("is_open_cash_box", false),
                        num("fee_rate", false), str("icon_url", false),
                        ints("sort_no", false), ints("status", false)));

        list("remark", "cfg_remark", "basic:remark", false, null,
                List.of("content"), "sort_no, id", List.of(
                        ints("remark_type", false), str("content", true),
                        ints("sort_no", false), ints("status", false)));

        list("reserveCommission", "cfg_reservation_commission", "basic:reserveCommission", false,
                null, List.of("rule_name"), "id", List.of(
                        str("rule_name", true), ints("calc_type", false),
                        num("commission_value", false), num("min_amount", false),
                        ints("apply_scope", false), str("apply_role", false),
                        ints("status", false)));

        list("buffet", "cfg_buffet_rule", "basic:buffet", true, null,
                List.of("rule_name"), "id", List.of(
                        str("rule_name", true), num("adult_price", false),
                        num("child_price", false), ints("child_height_limit", false),
                        ints("free_child_height", false), ints("time_limit_min", false),
                        ints("over_time_unit_min", false), num("over_time_price", false),
                        num("min_guest_qty", false), ints("status", false)));

        list("surcharge", "tbl_surcharge", "basic:surcharge", true, "surcharge_code",
                List.of("surcharge_name", "surcharge_code"), "sort_no, id", List.of(
                        str("surcharge_code", true), str("surcharge_name", true),
                        ints("surcharge_type", false), ints("calc_type", false),
                        num("amount", false), num("rate", false),
                        num("min_amount", false), num("max_amount", false),
                        ints("is_auto", false), ints("is_can_cancel", false),
                        ints("sort_no", false), ints("status", false)));

        form("scanOrder", "cfg_scan_order", "basic:scanOrder", List.of(
                ints("is_open", false), ints("table_qr_mode", false), ints("need_phone", false),
                ints("pay_before_eat", false), ints("auto_add_tea_fee", false),
                num("tea_fee_amount", false), ints("call_waiter_enable", false),
                ints("order_confirm_mode", false), ints("is_show_member_price", false),
                ints("is_allow_remark", false), ints("status", false)));

        form("kds", "cfg_kds_setting", "basic:kds", List.of(
                ints("screen_mode", false), ints("auto_start_sec", false),
                ints("timeout_warn_min", false), ints("timeout_alert_min", false),
                ints("show_price", false), ints("merge_same_dish", false),
                ints("is_voice", false), ints("refresh_sec", false),
                ints("sort_type", false), ints("is_show_table_no", false),
                ints("status", false)));

        form("queue", "cfg_queue_setting", "basic:queue", List.of(
                str("queue_prefix", false), ints("call_voice", false),
                ints("call_interval_sec", false), ints("call_times_limit", false),
                ints("over_wait_min", false), ints("is_sms_notify", false),
                ints("is_show_screen", false), ints("auto_call_enable", false),
                ints("status", false)));
    }

    public Resource require(String key) {
        Resource resource = RESOURCES.get(key);
        if (resource == null) {
            throw new BizException(ErrorCode.NOT_FOUND.getCode(), "未支持的资源类型：" + key);
        }
        return resource;
    }

    /**
     * 供 @PreAuthorize 使用：把资源键翻译为权限标识，如 unit + list → basic:unit:list。
     */
    public String perm(String key, String action) {
        return require(key).permPrefix() + ":" + action;
    }
}
