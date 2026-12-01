# 美滋滋连锁餐饮 SaaS 收银后台 — 整体架构与多租户隔离方案

| 项目 | 内容 |
| --- | --- |
| 版本 | v0.2（已按确认意见更新） |
| 日期 | 2026-12-01 |
| 关联文档 | [spec.md](./spec.md)、[tasks.md](./tasks.md)、[checklist.md](./checklist.md) |
| 交付批次 | V1：不含交易收银；V2：交易收银、交易类报表、企业挂账 |

---

## 1. 目标与已确认决策

### 1.1 架构目标

1. 一套系统服务多个商户（租户），每个租户拥有独立总部、门店、员工、菜品、会员与经营数据。
2. 总部 + 多门店两级管理，总部跨店汇总，门店只操作本店数据。
3. 租户之间强隔离：接口、缓存、异步任务、导出文件、报表均不得跨租户泄露。
4. 同一套代码支持公有云 SaaS 与私有云 SaaS 部署，不绑定云厂商。
5. 首期采用模块化单体，后续可拆分报表、交易模块；规模增长后按 `tenant_id` 分库/分片。
6. 登录、权限、敏感操作、跨店查询、数据导出全程可审计。

### 1.2 已确认决策

| 决策项 | 结论 |
| --- | --- |
| 租户隔离 | 共享库共享表 + `tenant_id`；无 VIP 独立库 |
| 租户识别 | 登录页输入租户编码 |
| 交易收银 | 首期不纳入，V2 交付 |
| 第三方对接 | 支付、打印、短信、小程序/公众号首期全部适配器 + Mock |
| 报表范围 | P0 清单已认可；交易类 P0 报表随 V2 交付 |
| 部署形态 | 公有云 SaaS + 私有云 SaaS |
| 规模指标 | 租户数、门店数、日订单量、峰值 QPS 待补充 |

### 1.3 交付边界

| 批次 | 范围 |
| --- | --- |
| **V1** | 平台租户开通、认证与 RBAC、门店与基础资料、会员（充值/赠送/调整）、营销配置、系统管理、平台运营；报表框架与会员充值/积分/开卡报表；第三方 Mock |
| **V2** | 交易收银、经营看板、P0 销售/收银/营业/运营报表、企业挂账、会员消费/积分累计/券核销联动、真实第三方对接（按需） |

---

## 2. 整体架构

### 2.1 分层说明

- **客户端**：总部管理端、门店管理端（V2 含收银台）、平台运营端，均为 Vue3 SPA。
- **接入层**：Nginx 负责 HTTPS、静态资源、反向代理、限流、灰度；可选 WAF。
- **应用层**：Spring Boot 模块化单体，按业务域拆模块；V1 不启动交易写链路。
- **支撑层**：MySQL 主从、Redis、可选 MQ、S3 兼容对象存储、定时任务。
- **运维层**：Docker 镜像、Prometheus/Grafana、Loki/ELK、备份与恢复。

### 2.2 模块与批次

| 模块 | 职责 | 批次 |
| --- | --- | --- |
| `auth` | 登录、登出、验证码、JWT、密码策略、在线会话 | V1 |
| `tenant` | 租户开通、套餐字段、到期、初始化、停用 | V1 |
| `system` | 角色、员工、菜单、按钮权限、数据范围、日志、参数 | V1 |
| `store` | 商户信息、门店区域、门店、门店菜品、设备 | V1 |
| `basic` | 桌台、菜品、套餐、做法、单位、规格、角标、财务分类、经营设置 | V1 |
| `member` | 会员、资产、充值、积分、优惠券、会员报表 | V1 |
| `marketing` | 菜品促销、会员营销、积分商城 | V1 配置 / V2 交易生效 |
| `trade` | 开台、点餐、结账、支付、退款、反结账、交班、打印、KDS | V2 |
| `report` | 看板、交易报表、会员报表、预聚合、异步导出 | V1 框架+会员报表 / V2 交易报表 |
| `credit` | 企业挂账、还款、对账 | V2 |
| `common/framework` | 统一响应、异常、租户上下文、拦截器、缓存、审计 | V1 |

### 2.3 逻辑架构图

```mermaid
flowchart TB
    subgraph CLIENT["客户端"]
        C1["总部管理端 Vue3"]
        C2["门店管理端 Vue3（V2 收银台）"]
        C3["平台运营端"]
    end

    subgraph ACCESS["接入层"]
        N["Nginx / HTTPS / 限流 / 灰度"]
    end

    subgraph APP["应用服务层 · Spring Boot 模块化单体"]
        AUTH["auth V1"]
        TENANT["tenant V1"]
        SYS["system V1"]
        STORE["store V1"]
        BASIC["basic V1"]
        MEMBER["member V1"]
        MKT["marketing V1/V2"]
        TRADE["trade V2"]
        REPORT["report V1/V2"]
        CREDIT["credit V2"]
        FW["framework 租户上下文/拦截器/审计"]
    end

    subgraph DATA["数据与中间件"]
        DB[("MySQL 8 主从")]
        REDIS[("Redis 7")]
        MQ["MQ（可选）"]
        OSS["对象存储 OSS/S3/MinIO"]
        JOB["定时任务"]
    end

    CLIENT --> N --> APP
    APP --> DB
    APP --> REDIS
    APP --> MQ
    APP --> OSS
    JOB --> DB
    JOB --> REDIS
```

### 2.4 模块约束

1. `report` 只读访问其他模块，不反向修改业务数据。
2. 禁止跨模块直接注入 Mapper；跨模块走 Service API 或领域事件。
3. `trade` 不直接修改会员余额，通过会员资产服务完成（V2）。
4. V1 保留交易/挂账的表结构与模块边界，避免 V2 返工，但不交付交易写链路。

---

## 3. 技术架构

| 层次 | 技术 | 建议版本 |
| --- | --- | --- |
| 语言 | Java | 17 LTS |
| 后端 | Spring Boot | 3.3.x |
| 安全 | Spring Security 6 + JWT | - |
| ORM | MyBatis-Plus | 3.5.x |
| 数据库 | MySQL | 8.0 |
| 缓存 | Redis | 7.x |
| 接口文档 | SpringDoc + Knife4j | OpenAPI 3 |
| 导出 | EasyExcel | 3.x/4.x |
| 对象映射 | MapStruct | 1.6.x |
| 任务 | XXL-Job / Spring Task | - |
| 消息 | RabbitMQ/RocketMQ（可选） | - |
| 对象存储 | OSS/S3/MinIO | - |
| 前端 | Vue 3.4 + TypeScript 5 + Vite 5 | - |
| UI | Element Plus | 2.x |
| 状态/路由 | Pinia + Vue Router 4 | - |
| 图表 | ECharts | 5.x |
| 部署 | Docker + Nginx | - |

后端包结构：

```
com.meizizi.saas
├── common
├── framework
└── module
    ├── auth / tenant / system / store / basic
    ├── member / marketing
    ├── trade（V2） / credit（V2）
    └── report
```

---

## 4. 关键请求链路

### 4.1 业务请求

1. 浏览器携带 `Authorization: Bearer <JWT>`；门店视角带 `X-Store-Id`。
2. Nginx 转发到应用实例。
3. JWT 过滤器校验签名、过期时间、令牌版本（Redis），解析 `tenantId/userId/platformAdmin`。
4. 租户过滤器校验租户状态，写入 `TenantContext`。
5. 门店校验：`X-Store-Id` 必须属于当前租户且在当前用户授权门店内，写入 `StoreContext`。
6. 权限校验：接口级鉴权 + 按钮权限码。
7. Controller → Service → Mapper。
8. MyBatis 租户拦截器追加 `tenant_id`；数据权限拦截器追加 `store_id` 条件。
9. `finally` 清理上下文，防止线程复用串租户。

```mermaid
sequenceDiagram
    autonumber
    participant B as 浏览器
    participant F as JWT/租户过滤器
    participant C as Controller
    participant S as Service
    participant M as MyBatis-Plus
    participant DB as MySQL
    B->>F: JWT + X-Store-Id
    F->>F: 校验租户/门店，写入上下文
    F->>C: 放行
    C->>S: 业务调用
    S->>M: 查询/写入
    M->>M: 自动追加 tenant_id + 数据权限
    M->>DB: SQL
    DB-->>B: 统一响应
    Note over F,S: finally 清理上下文
```

### 4.2 登录（租户编码）

1. 登录页输入租户编码 + 账号 + 密码 + 验证码。
2. 校验租户存在且状态可用、账号状态正常。
3. BCrypt 校验密码；失败锁定；记录登录日志。
4. 生成 JWT（含 `tenantId、userId、jti、tokenVersion`），Redis 保存会话与权限快照。
5. 返回令牌、用户信息、可切换门店、菜单树、按钮权限码。
6. 前端动态注册路由、控制按钮。

---

## 5. 部署架构

### 5.1 公有云 / 私有云双形态

| 维度 | 公有云 SaaS | 私有云 SaaS |
| --- | --- | --- |
| 多租户 | 平台统一运营，多租户共享库 | 同一套多租户代码；可单租户实例或集团多租户 |
| 部署 | 云主机/K8s，多实例弹性 | 客户机房/K8s/虚机，离线镜像或安装包 |
| 数据库 | 云 MySQL 主从 | 客户 MySQL 8 |
| 缓存 | 云 Redis | 客户 Redis 7 |
| 存储 | OSS/S3 | MinIO/客户 S3 兼容存储 |
| 配置 | `public-cloud` profile | `private-cloud` profile |
| 升级 | 平台滚动升级 | 版本化安装包/镜像，客户窗口升级 |
| 许可 | 订阅制 | 可选离线许可证（待确认） |

代码约束：

1. 不使用云厂商专有 SDK 作为核心依赖；对象存储走 S3 兼容接口。
2. 配置外置，镜像不内置密钥；私有云支持离线镜像仓库。
3. 私有云单租户实例仍保留 `tenant_id` 逻辑，不做代码分支。
4. 支付、短信、打印、小程序、公众号均通过适配器，Mock 与真实实现可切换。

```mermaid
flowchart LR
    U["用户"] --> N["Nginx / CDN"]
    N --> A1["应用实例 1"]
    N --> A2["应用实例 2"]
    A1 --> DB[("MySQL 主库")]
    A2 --> DB
    A1 --> R[("Redis")]
    A2 --> R
    A1 --> OSS["对象存储"]
    JOB["调度节点"] --> DB
    JOB --> R
    MON["监控/日志"] --> A1
    MON --> A2
```

### 5.2 部署要点

| 项 | 方案 |
| --- | --- |
| 环境 | dev / test / staging / prod |
| 应用 | 无状态多实例，会话放 Redis |
| 数据库 | 主从；报表读副本（V2）；按 `tenant_id` 建索引 |
| 缓存 | Redis 哨兵/集群，Key 带租户前缀 |
| 文件 | `tenant/{tenantId}/{module}/...` |
| 发布 | Docker 镜像、滚动发布、Flyway 迁移 |
| 监控 | 接口 P95、错误率、慢 SQL、连接池、Redis、任务失败 |
| 私有云 | docker-compose / K8s manifests / 离线镜像包 / 升级回滚脚本 |
| 备份 | MySQL 全量 + binlog；Redis RDB/AOF；对象存储版本化 |

---

## 6. 多租户隔离方案（已确认）

### 6.1 租户模型

- **平台方**：SaaS 运营主体，拥有平台运营端。
- **租户**：一个商户/品牌，对应一个总部，是计费与隔离的基本单位。
- **总部**：租户内管理组织，可跨门店。
- **门店**：租户下经营单元，拥有独立桌台、订单（V2）、收银员、营业数据。
- **员工**：归属租户，可授权一个或多个门店；角色决定功能权限与数据范围。

```mermaid
flowchart TB
    P["平台运营方"] --> TA["租户 A"]
    P --> TB["租户 B"]
    TA --> HA["总部 A"]
    HA --> SA1["门店 A-1"]
    HA --> SA2["门店 A-2"]
    TB --> HB["总部 B"]
    HB --> SB1["门店 B-1"]
```

| 维度 | 字段 | 作用 |
| --- | --- | --- |
| 租户隔离 | `tenant_id` | 商户之间完全不可见 |
| 门店隔离 | `store_id` | 同租户内门店数据隔离 |
| 用户隔离 | `user_id / cashier_id` | 收银员仅看本人单据（V2） |
| 平台隔离 | `plat_*` 表无 `tenant_id` | 仅平台运营端访问 |

### 6.2 方案选型（已确认）

| 方案 | 结论 |
| --- | --- |
| 独立数据库/租户 | 不采用，成本高、运维复杂 |
| 独立 Schema/租户 | 不采用，连接池与迁移复杂 |
| **共享库共享表 + `tenant_id`** | **采用** |
| 混合模式 / VIP 独立库 | 不采用；无 VIP 独立库需求 |

理由：租户数量多、单租户数据量中等；共享库成本与运维效率最优；MyBatis-Plus 租户插件成熟；平台需要跨租户统计；后续可按 `tenant_id` 分库/分片，但不按客户独立库。

### 6.3 数据模型规范

1. 所有租户业务表必须包含 `tenant_id BIGINT NOT NULL`，放在联合索引首列。
2. 门店业务表必须包含 `store_id BIGINT NOT NULL`；总部级配置可为空。
3. 唯一约束必须包含 `tenant_id`，如 `(tenant_id, store_code)`、`(tenant_id, username)`、`(tenant_id, order_no)`（V2）。
4. 主键使用雪花 ID；业务单号单独生成。
5. 禁止物理外键，使用逻辑关联 + 应用层校验。
6. 逻辑删除 `deleted` + `deleted_at`。
7. 金额 `DECIMAL(12,2)`；时间 `DATETIME`；业务时区 `Asia/Shanghai`。
8. 平台表统一 `plat_` 前缀且不含 `tenant_id`。

### 6.4 租户上下文

```
TenantContext
├── tenantId        来自 JWT，不接受前端传参
├── userId / username
├── platformAdmin
├── storeIds        授权门店集合
└── currentStoreId  当前门店（可空表示全部门店）
```

要求：

- `ThreadLocal` 保存；异步任务使用 `TaskDecorator` / `TransmittableThreadLocal`。
- `finally` 必须清理，防止 Tomcat 线程复用串租户。
- 禁止从请求参数、Header、Body 读取 `tenantId`。
- 平台运营端独立 `PlatformContext` 与登录体系。
- 缺少租户上下文时抛 `TenantContextMissingException`，默认拒绝。

### 6.5 MyBatis-Plus 租户拦截器

| SQL | 行为 |
| --- | --- |
| SELECT | 为 FROM/JOIN 的租户表追加 `tenant_id = ?` |
| INSERT | 自动填充当前租户 |
| UPDATE/DELETE | 追加 `tenant_id = ?` |
| 分页 | COUNT 与数据 SQL 均生效 |

忽略清单：

- 平台表：`plat_tenant`、`plat_tenant_package`、`plat_tenant_subscription`、`plat_user`、`plat_operation_log`
- 全局定义表：`sys_menu`、`sys_dict_type`、`sys_dict_item`
- 框架表：`flyway_schema_history`、`qrtz_*`、`xxl_job_*`
- 明确标注 `@InterceptorIgnore(tenantLine = "true")` 的平台级 Mapper

风险控制：

1. 禁止业务 Mapper 手写 `${}`；动态条件走 Wrapper 或参数绑定。
2. 复杂 SQL（UNION、子查询、递归、存储过程）必须评审并补隔离测试。
3. 租户插件与 JSqlParser 版本匹配，升级时回归验证。
4. 新增业务表必须在建表检查清单确认 `tenant_id` 与联合索引。
5. CI 运行双租户隔离测试。

### 6.6 门店级数据权限

| 范围 | 含义 | 典型角色 |
| --- | --- | --- |
| `ALL` | 本租户全部门店 | 总部管理员、财务总监 |
| `STORE` | 指定门店集合 | 店长、门店财务 |
| `SELF` | 仅本人创建/经手单据 | 收银员（V2） |

实现：

1. `sys_role.data_scope` + `sys_user_store` 授权关系。
2. 多角色取并集；存在 `ALL` 则全租户可见。
3. `@DataScope` + MyBatis 拦截器追加 `store_id IN (...)` 或 `cashier_id = ?`。
4. `X-Store-Id` 必须校验在授权门店内；总部可选“全部门店”。
5. 越权统一返回 404/403，不泄露资源是否存在。
6. 导出、打印、报表、异步任务同样继承数据范围。

### 6.7 Redis 隔离

Key 规范：`saas:{tenantId}:{module}:{business}:{key}`

| Key | 用途 |
| --- | --- |
| `saas:1001:auth:token:{userId}:{jti}` | 登录态 |
| `saas:1001:auth:perm:{userId}` | 权限快照 |
| `saas:1001:cache:dict:{type}` | 字典缓存 |
| `saas:1001:lock:checkout:{orderId}` | 结账锁（V2） |
| `saas:1001:idem:{key}` | 幂等键（V2） |

要求：统一 `TenantKeyGenerator`；缓存 Value 可区分租户；锁 Key 带租户与门店；批量清理按前缀，禁止 `KEYS *`。

### 6.8 异步、文件与定时任务

| 场景 | 隔离要求 |
| --- | --- |
| 线程池 | `TaskDecorator` 复制上下文，结束清理 |
| MQ（V2） | 消息体带 `tenantId/storeId`，消费前恢复上下文 |
| 定时任务 | 按租户遍历并设置上下文；平台任务显式忽略租户 |
| 导出 | 记录租户/用户/条件；文件路径带租户前缀；下载校验归属 |
| 文件 | 短时效签名 URL；禁止永久公开链接 |
| 导入 | 校验租户字段，禁止写入其他租户 |

### 6.9 租户生命周期

```mermaid
stateDiagram-v2
    [*] --> 开通中
    开通中 --> 正常: 初始化完成
    正常 --> 即将到期: 到期前提醒
    即将到期 --> 只读: 到期未续费
    只读 --> 正常: 续费
    只读 --> 停用: 宽限期结束
    停用 --> 正常: 重新开通
    停用 --> 注销: 数据保留期结束
```

开通初始化：

1. 创建租户、编码、套餐、到期时间。
2. 初始化总部、默认门店、营业日参数。
3. 初始化角色：总部管理员、门店店长、财务；V2 增加收银员。
4. 创建管理员账号，首次登录强制改密。
5. 初始化字典、付款方式、打印模板、参数。
6. 记录开通日志（V1 Mock 短信通知）。

### 6.10 平台运营与跨租户

- 平台账号存 `plat_user`，独立登录入口与 JWT 受众。
- 平台端只访问平台表与脱敏统计，不默认进入租户业务数据。
- 协助排查采用授权 + 有效期 + 全程审计 + 只读优先，禁止静默 impersonation。
- 跨租户查询走 `PlatformQueryService`，禁止业务 Mapper 直接忽略租户拦截。

### 6.11 隔离验证

| 测试 | 内容 |
| --- | --- |
| 双租户 CRUD | 相同编码互不冲突、互不可见 |
| 越权 | A 租户令牌访问 B 资源 ID，期望 404/403 |
| 门店越权 | 店长访问未授权门店数据/报表/导出 |
| 缓存 | 相同业务 ID 在不同租户不串值 |
| 异步 | 线程池/任务结束后上下文正确恢复与清理 |
| 文件 | 跨租户下载被拒绝 |
| 私有云 | 单租户实例仍按 `tenant_id` 隔离 |

---

## 7. 数据架构概览

| 数据域 | 前缀 | 含 `tenant_id` | 批次 |
| --- | --- | --- | --- |
| 平台 | `plat_` | 否 | V1 |
| 权限系统 | `sys_` | 是（菜单/字典除外） | V1 |
| 门店/基础资料 | `biz_` | 是 | V1 |
| 会员 | `mem_` | 是 | V1 |
| 营销 | `mkt_` | 是 | V1 配置 / V2 核销 |
| 交易 | `trade_` | 是 | V2 |
| 报表 | `rpt_` | 是 | V1 会员报表 / V2 交易报表 |
| 挂账 | `credit_` | 是 | V2 |
| 日志 | `log_` | 是 | V1 |

关键约定：

- 主键雪花 ID；金额 `DECIMAL(12,2)`；时间 `DATETIME`；营业日 `biz_date`（V2）。
- 订单、挂账、提成保存名称/价格/规则快照（V2）。
- 资金类操作幂等键 + 唯一索引 + 分布式锁（V1 会员充值、V2 交易）。
- 报表：明细实时查询 + 日汇总预聚合 + 异步导出；V1 仅会员报表，V2 交易报表。

---

## 8. 安全架构

| 领域 | 措施 |
| --- | --- |
| 认证 | BCrypt、验证码、失败锁定、JWT 短时效 + 令牌版本 |
| 授权 | RBAC + 菜单/按钮权限码 + 接口鉴权 + 数据范围 |
| 租户安全 | 服务端注入租户、默认拒绝、跨租户测试、平台访问审计 |
| 传输 | HTTPS、CORS 白名单、安全响应头 |
| 输入 | 参数校验、SQL 参数绑定、文件类型/大小限制、XSS 过滤 |
| 资金 | 幂等键、唯一流水、敏感操作二次确认（V1 充值/V2 交易） |
| 审计 | 登录、操作、敏感操作、导出、跨店查询日志 |
| 数据 | 手机号脱敏、备份加密、最小权限数据库账号 |
| 私有云 | 离线镜像校验、可选许可证、客户密钥托管 |

---

## 9. 剩余待确认项

1. **规模数值**：租户数、门店数、日订单量、峰值 QPS。
2. **V1 报表边界**：V1 仅“报表框架 + 会员充值/积分/开卡报表”，P0 交易报表随 V2；是否认可？
3. **V1 会员/营销范围**：V1 会员消费、积分累计、券核销与收银联动是否确认随 V2？
4. **私有云交付**：离线镜像/安装包、国产化数据库/中间件、许可证授权。
5. **真实第三方对接时间**：V2 是否必须真实对接支付/打印，还是继续 Mock。
6. **P0 报表口径**：计算口径、数据来源、更新时间、退款/反结账归属。
7. **数据保留与注销**：停用租户保留期限、注销后归档或删除。
8. **安全合规**：等保、审计日志保留期限、敏感数据加密范围。
9. **平台运营范围**：V1 仅租户开通/停用，还是包含套餐计费。
10. **门店菜品模型**：是否确认“总部菜品库 + 门店上下架/门店价”。
