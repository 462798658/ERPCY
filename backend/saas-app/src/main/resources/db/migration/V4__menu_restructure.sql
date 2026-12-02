-- V4: 按后台功能架构调整菜单层级
-- 目标：一级模块 -> 二级功能（侧边栏），三级功能由页面内 Tab 承载
-- 旧导航菜单停用但保留数据，按钮权限重新挂到新菜单下

-- 工作台更名为经营概况
UPDATE sys_menu SET name = '经营概况', updated_at = NOW() WHERE id = 1001;

-- 停用旧导航节点（按钮权限不受影响）
UPDATE sys_menu SET status = 0, updated_at = NOW()
WHERE id IN (2001, 2002, 2004, 2005, 3000, 3001, 3002, 3003);

-- 新导航菜单
INSERT INTO sys_menu (id, parent_id, name, menu_type, path, permission, icon, sort_no, status,
                      created_at, updated_at, created_by, updated_by, deleted)
VALUES
    -- 基础资料
    (4000, 0, '基础资料', 'DIR', '/master-data', NULL, 'Files', 20, 1, NOW(), NOW(), 0, 0, 0),
    (4100, 4000, '桌台管理', 'MENU', '/master-data/tables', 'table:list', 'Grid', 1, 1, NOW(), NOW(), 0, 0, 0),
    (4200, 4000, '菜品管理', 'MENU', '/master-data/dishes', 'dish:list', 'Dish', 2, 1, NOW(), NOW(), 0, 0, 0),
    (4300, 4000, '经营设置', 'MENU', '/master-data/settings', 'bizsetting:list', 'SetUp', 3, 1, NOW(), NOW(), 0, 0, 0),
    -- 会员管理
    (5000, 0, '会员管理', 'DIR', '/member', NULL, 'UserFilled', 30, 1, NOW(), NOW(), 0, 0, 0),
    (5100, 5000, '会员信息', 'MENU', '/member/info', 'member:info:list', 'User', 1, 1, NOW(), NOW(), 0, 0, 0),
    (5200, 5000, '会员资产', 'MENU', '/member/assets', 'member:asset:list', 'Wallet', 2, 1, NOW(), NOW(), 0, 0, 0),
    (5300, 5000, '会员报表', 'MENU', '/member/reports', 'member:report:list', 'DataLine', 3, 1, NOW(), NOW(), 0, 0, 0),
    -- 营销管理
    (6000, 0, '营销管理', 'DIR', '/marketing', NULL, 'Promotion', 40, 1, NOW(), NOW(), 0, 0, 0),
    (6100, 6000, '菜品促销', 'MENU', '/marketing/dish-promotion', 'promotion:dish:list', 'PriceTag', 1, 1, NOW(), NOW(), 0, 0, 0),
    (6200, 6000, '会员营销', 'MENU', '/marketing/member', 'promotion:member:list', 'Present', 2, 1, NOW(), NOW(), 0, 0, 0),
    -- 报表中心
    (7000, 0, '报表中心', 'DIR', '/reports', NULL, 'DataAnalysis', 50, 1, NOW(), NOW(), 0, 0, 0),
    (7100, 7000, '销售报表', 'MENU', '/reports/sales', 'report:sales:list', 'TrendCharts', 1, 1, NOW(), NOW(), 0, 0, 0),
    (7200, 7000, '收银报表', 'MENU', '/reports/cashier', 'report:cashier:list', 'Money', 2, 1, NOW(), NOW(), 0, 0, 0),
    (7300, 7000, '营业报表', 'MENU', '/reports/business', 'report:business:list', 'Tickets', 3, 1, NOW(), NOW(), 0, 0, 0),
    (7400, 7000, '运营报表', 'MENU', '/reports/operation', 'report:operation:list', 'PieChart', 4, 1, NOW(), NOW(), 0, 0, 0),
    -- 企业挂账
    (8000, 0, '企业挂账', 'DIR', '/credit', NULL, 'Money', 60, 1, NOW(), NOW(), 0, 0, 0),
    (8100, 8000, '企业挂账资料', 'MENU', '/credit/accounts', 'credit:account:list', 'OfficeBuilding', 1, 1, NOW(), NOW(), 0, 0, 0),
    (8200, 8000, '企业挂账报表', 'MENU', '/credit/reports', 'credit:report:list', 'Document', 2, 1, NOW(), NOW(), 0, 0, 0),
    -- 系统管理二级
    (2010, 2000, '用户权限', 'MENU', '/system/access', 'system:access:list', 'User', 1, 1, NOW(), NOW(), 0, 0, 0),
    (2020, 2000, '商户门店', 'MENU', '/system/merchant', 'store:list', 'Shop', 2, 1, NOW(), NOW(), 0, 0, 0),
    (2030, 2000, '系统设置', 'MENU', '/system/settings', 'system:setting:list', 'Tools', 3, 1, NOW(), NOW(), 0, 0, 0),
    -- 页面内查询权限（旧菜单停用后保留查询能力）
    (2110, 2010, '员工查询', 'BUTTON', NULL, 'system:user:list', NULL, 1, 1, NOW(), NOW(), 0, 0, 0),
    (2210, 2010, '角色查询', 'BUTTON', NULL, 'system:role:list', NULL, 2, 1, NOW(), NOW(), 0, 0, 0),
    (3110, 4200, '分类查询', 'BUTTON', NULL, 'dish:category:list', NULL, 1, 1, NOW(), NOW(), 0, 0, 0),
    (3310, 4200, '属性查询', 'BUTTON', NULL, 'dish:attr:list', NULL, 2, 1, NOW(), NOW(), 0, 0, 0);

-- 按钮权限重新挂到新菜单
UPDATE sys_menu SET parent_id = 2010, updated_at = NOW() WHERE id BETWEEN 2101 AND 2105;
UPDATE sys_menu SET parent_id = 2010, updated_at = NOW() WHERE id BETWEEN 2201 AND 2204;
UPDATE sys_menu SET parent_id = 2020, updated_at = NOW() WHERE id BETWEEN 2301 AND 2304;
UPDATE sys_menu SET parent_id = 4100, updated_at = NOW() WHERE id BETWEEN 2401 AND 2404;
UPDATE sys_menu SET parent_id = 4200, updated_at = NOW() WHERE id BETWEEN 3101 AND 3103;
UPDATE sys_menu SET parent_id = 4200, updated_at = NOW() WHERE id BETWEEN 3201 AND 3204;
UPDATE sys_menu SET parent_id = 4200, updated_at = NOW() WHERE id BETWEEN 3301 AND 3302;

-- 清理旧导航的角色授权，避免角色树出现失效节点
DELETE FROM sys_role_menu WHERE menu_id IN (2001, 2002, 2004, 2005, 3000, 3001, 3002, 3003);
