-- 切换到《02-数据库设计》分域模型前的基线清理。
-- V1/V2 为早期脚手架表（plat_/biz_ 前缀、deleted 逻辑删除），无法与新模型兼容，
-- 且仓库内仅含演示数据，故在此清理后由 V4 起按分域脚本重建。
DROP TABLE IF EXISTS sys_role_menu;
DROP TABLE IF EXISTS sys_menu;
DROP TABLE IF EXISTS sys_login_log;
DROP TABLE IF EXISTS sys_user_store;
DROP TABLE IF EXISTS sys_user_role;
DROP TABLE IF EXISTS sys_role;
DROP TABLE IF EXISTS sys_user;
DROP TABLE IF EXISTS biz_store;
DROP TABLE IF EXISTS plat_tenant;
