# 美滋滋连锁餐饮 SaaS 收银后台 — 整体架构与多租户隔离方案

| 项目 | 内容 |
| --- | --- |
| 文档版本 | v0.1（待确认） |
| 编写日期 | 2026-12-01 |
| 适用范围 | 连锁餐饮 SaaS 收银后台（总部 + 多门店） |
| 关联文档 | [spec.md](./spec.md)、[tasks.md](./tasks.md)、[checklist.md](./checklist.md) |

> 本文先给出整体架构的文字说明与多租户隔离方案。所有结论以“待确认项”标注的地方，需业务方确认后再进入编码阶段。

---

## 1. 架构目标与设计原则

### 1.1 架构目标

1. **一套系统服务多个商户（租户）**：平台方运营 SaaS，每个商户拥有独立的总部、门店、员工、菜品、会员与经营数据。
2. **总部 + 多门店两级管理**：总部可跨店查看与配置，门店只能操作本店数据；同一租户内数据按门店再隔离。
3. **租户之间强隔离**：任何接口、缓存、异步任务、导出文件、报表都不能发生跨租户数据泄露。
4. **支撑收银高频写入与报表重查询**：交易链路低延迟、幂等、可追溯；报表采用预聚合 + 异步导出，避免拖垮交易库。
5. **可渐进式演进**：首期采用模块化单体，模块边界清晰；后续可将报表、交易、消息等模块独立拆分，必要时按租户分库。
6. **安全合规可审计**：登录、权限、敏感操作、跨店查询、数据导出全程留痕。

### 1.2 设计原则

| 原则 | 说明 |
| --- | --- |
| 模块化单体优先 | 首期不引入微服务复杂度，按业务域划分 Maven 模块/包，禁止跨模块直接访问 Mapper |
| 租户标识服务端注入 | `tenant_id` 只从登录态（JWT）解析，绝不信任前端请求参数或 Header |
| 双层数据隔离 | 租户级 `tenant_id` + 门店级 `store_id`，分别由租户拦截器与数据权限拦截器负责 |
| 默认拒绝 | 业务请求缺少租户上下文时直接报错，不允许“查全表”兜底 |
| 读写分离与预聚合 | 交易写主库；报表优先读汇总表/只读副本；导出异步化 |
| 幂等与可追溯 | 结账、支付、退款、反结账、充值等资金操作必须幂等并记录流水 |
| 契约先行 | 前后端以 OpenAPI 契约为准，前端可并行开发 |
| 渐进演进 | 先共享库共享表，达到规模或合规要求后按租户迁移独立库 |

---

## 2. 整体架构文字说明

系统采用“**前后端分离 + 模块化单体 + 共享库多租户**”的整体形态，自上而下分为六层。

### 2.1 用户与接入层

- **总部管理端（Vue3 SPA）**：面向商户总部管理员、运营、财务，支持跨门店查看、基础资料下发、报表汇总。
- **门店收银端（Vue3 SPA，首期可为同一后台的门店视角）**：面向店长、收银员，完成开台、点餐、结账、交班、本店报表。
- **平台运营端（独立入口，首期可简化）**：面向 SaaS 平台方，负责租户开通、套餐、到期停用、平台级监控，**不进入租户业务数据**，如需协助排查必须走授权与审计。
- **接入层**：Nginx 负责 HTTPS 终止、静态资源、反向代理、限流与灰度；可选 WAF。所有请求统一携带 JWT，门店切换通过 `X-Store-Id` 传递。

### 2.2 应用服务层

首期是一个 Spring Boot 应用（模块化单体），按业务域拆包/拆 Maven Module：

| 模块 | 职责 |
| --- | --- |
| `auth` 认证授权 | 登录、登出、验证码、JWT、密码策略、会话与在线设备 |
| `tenant` 租户 | 租户开通、套餐、到期、初始化、停用 |
| `system` 系统权限 | 角色、员工、菜单、按钮权限、数据范围、操作日志、参数、字典 |
| `store` 商户门店 | 商户注册信息、门店区域、门店、门店菜品授权、设备 |
| `basic` 基础资料 | 桌台区域/桌台/附加费、菜品分类/菜品/套餐/做法/单位/规格/角标/一菜多吃/财务分类、经营设置 |
| `trade` 交易收银 | 开台点餐、订单、结账支付、退款、反结账、交班、预订、叫号、KDS、打印、敏感操作 |
| `member` 会员 | 会员类型/资料/发卡/设置/分群、余额、积分、优惠券、充值规则、会员报表 |
| `marketing` 营销 | 菜品促销、会员营销、积分商城 |
| `report` 报表 | 看板、销售/收银/营业/运营报表、预聚合、异步导出 |
| `credit` 企业挂账 | 企业资料、挂账、还款、对账 |
| `common` / `framework` | 统一响应、异常、租户上下文、拦截器、缓存、审计、工具 |

### 2.3 支撑与数据层

- **MySQL 8.0**：业务主库，主从部署；所有租户业务表带 `tenant_id`，门店数据带 `store_id`。
- **Redis 7**：登录态、权限缓存、字典/配置缓存、验证码、幂等键、分布式锁、限流、订单号序列。
- **消息队列（可选）**：报表聚合、导出、短信、打印任务的异步解耦；首期可用 Spring 事件 + 线程池，规模上来后替换 RabbitMQ/RocketMQ。
- **对象存储（MinIO/OSS）**：报表导出文件、门店 Logo、商品图片、导入模板。
- **定时任务**：营业日汇总、报表预聚合、租户到期检查、数据清理；建议 XXL-Job，或用带分布式锁的 Spring Task 起步。
- **外部系统**：微信/支付宝/聚合支付、短信、团购平台、外卖平台、打印设备、小程序/公众号授权；首期以适配器接口 + Mock 实现为主。

### 2.4 运维监控层

- Docker 镜像 + Nginx + 多实例部署；开发环境 docker-compose 一键启动。
- 健康检查（Actuator）、Prometheus + Grafana 指标、Loki/ELK 日志、TraceId 全链路串联。
- 数据库备份（全量 + binlog）、Redis 持久化、对象存储生命周期策略。

### 2.5 逻辑架构图

```mermaid
flowchart TB
    subgraph CLIENT["客户端"]
        C1["总部管理端<br/>Vue3 + Element Plus"]
        C2["门店收银端<br/>Vue3"]
        C3["平台运营端<br/>独立入口"]
    end

    subgraph ACCESS["接入层"]
        N["Nginx<br/>HTTPS / 静态资源 / 限流 / 灰度"]
    end

    subgraph APP["应用服务层 · Spring Boot 模块化单体"]
        AUTH["auth 认证授权"]
        TENANT["tenant 租户"]
        SYS["system 权限与系统"]
        STORE["store 商户门店"]
        BASIC["basic 基础资料"]
        TRADE["trade 交易收银"]
        MEMBER["member 会员"]
        MKT["marketing 营销"]
        REPORT["report 报表"]
        CREDIT["credit 企业挂账"]
        FW["framework 租户上下文 / 拦截器 / 审计 / 缓存"]
    end

    subgraph DATA["数据与中间件"]
        DB[("MySQL 8.0<br/>主库 + 只读副本")]
        REDIS[("Redis 7<br/>会话 / 缓存 / 锁")]
        MQ["消息队列<br/>可选"]
        OSS["对象存储<br/>导出 / 图片"]
        JOB["定时任务<br/>预聚合 / 清理"]
    end

    subgraph OPS["运维监控"]
        MON["Prometheus + Grafana"]
        LOG["Loki / ELK"]
    end

    CLIENT --> N --> APP
    APP --> DB
    APP --> REDIS
    APP --> MQ
    APP --> OSS
    JOB --> DB
    JOB --> REDIS
    APP --> MON
    APP --> LOG
```

### 2.6 模块依赖关系

```mermaid
flowchart LR
    COMMON["common / framework"] --> AUTH
    COMMON --> SYS
    COMMON --> TENANT
    AUTH --> SYS
    TENANT --> STORE
    SYS --> STORE
    STORE --> BASIC
    BASIC --> TRADE
    STORE --> TRADE
    TRADE --> MEMBER
    TRADE --> CREDIT
    MEMBER --> MKT
    TRADE --> REPORT
    MEMBER --> REPORT
    BASIC --> REPORT
    SYS --> REPORT
    CREDIT --> REPORT
    MKT --> REPORT
```

约束：

1. `report` 只读访问其他模块的数据（通过只读查询服务或数据库视图），不得反向修改业务数据。
2. 模块之间禁止直接注入对方的 Mapper；跨模块调用走 Service API 或领域事件。
3. `trade` 不直接修改会员余额，充值/扣减通过会员模块提供的资产服务完成，保证资金流水唯一入口。
4. 所有模块共享 `framework` 的租户上下文、审计、异常与响应封装。

---

## 3. 技术架构

### 3.1 技术选型

| 层次 | 技术 | 建议版本 | 说明 |
| --- | --- | --- | --- |
| 语言 | Java | 17 LTS | Spring Boot 3 最低要求 |
| 后端框架 | Spring Boot | 3.3.x | Web、Validation、Actuator |
| 安全 | Spring Security 6 + JWT | - | 无状态认证 + 权限表达式 |
| ORM | MyBatis-Plus | 3.5.x | 租户插件、数据权限、分页、逻辑删除 |
| 数据库 | MySQL | 8.0 | InnoDB、utf8mb4、主从 |
| 缓存 | Redis | 7.x | 会话、缓存、锁、限流 |
| 接口文档 | SpringDoc + Knife4j | OpenAPI 3 | 前后端契约 |
| 报表导出 | EasyExcel | 3.x/4.x | 大数据量流式导出 |
| 对象映射 | MapStruct | 1.6.x | DTO/VO 转换 |
| 定时任务 | XXL-Job（建议）/ Spring Task | - | 分布式调度 |
| 消息 | RabbitMQ / RocketMQ（可选） | - | 异步解耦 |
| 对象存储 | MinIO / 阿里云 OSS | - | 文件与导出 |
| 前端框架 | Vue | 3.4+ | Composition API |
| 前端语言 | TypeScript | 5.x | 类型约束 |
| 构建 | Vite | 5.x | 开发与打包 |
| UI | Element Plus | 2.x | 后台组件库 |
| 状态/路由 | Pinia + Vue Router 4 | - | 状态与动态路由 |
| 图表 | ECharts | 5.x | 看板与报表 |
| HTTP | Axios | 1.x | 拦截器统一处理 |
| 部署 | Docker + Nginx | - | 多环境 |

> 版本为建议基线，实际以团队现有基础设施与安全基线为准。

### 3.2 后端代码分层

```
com.meizizi.saas
├── common            # 通用工具、常量、枚举、异常、统一响应
├── framework         # 租户上下文、拦截器、安全、缓存、审计、MyBatis 配置
├── module
│   ├── auth          # 登录、令牌、验证码
│   ├── tenant        # 租户生命周期
│   ├── system        # 角色、员工、菜单、日志、参数
│   ├── store         # 门店、区域、设备
│   ├── basic         # 桌台、菜品、套餐、做法、规格、经营设置
│   ├── trade         # 订单、支付、退款、反结账、交班、预订、KDS
│   ├── member        # 会员、资产、优惠券、积分
│   ├── marketing     # 促销、会员营销、积分商城
│   ├── report        # 看板、报表、导出
│   └── credit        # 企业挂账
└── SaasApplication
```

每个模块内统一 `controller / service / mapper / entity / dto / vo / enums` 结构；模块间只暴露 `api` 包下的接口。

---

## 4. 关键请求链路

### 4.1 普通业务请求

1. 浏览器携带 `Authorization: Bearer <JWT>`，门店视角额外携带 `X-Store-Id`。
2. Nginx 转发到应用实例。
3. **JWT 过滤器**校验签名、过期时间、令牌版本（Redis），解析 `tenantId / userId / isPlatformAdmin`。
4. **租户过滤器**校验租户状态（正常/到期/停用），写入 `TenantContext`（ThreadLocal）。
5. **门店校验**：若携带 `X-Store-Id`，校验该门店属于当前租户且在当前用户授权门店范围内；写入 `StoreContext`。
6. **权限校验**：接口级 `@PreAuthorize` / 按钮权限码校验。
7. Controller → Service → Mapper。
8. **MyBatis 租户拦截器**自动追加 `tenant_id = ?`；**数据权限拦截器**按角色范围追加 `store_id` 条件。
9. 返回统一响应；`finally` 中清理 `TenantContext / StoreContext`，防止线程池串租户。

```mermaid
sequenceDiagram
    autonumber
    participant B as 浏览器
    participant N as Nginx
    participant F as JWT/租户过滤器
    participant C as Controller
    participant S as Service
    participant M as MyBatis-Plus
    participant DB as MySQL
    participant R as Redis

    B->>N: HTTPS + JWT + X-Store-Id
    N->>F: 转发请求
    F->>R: 校验令牌版本 / 加载权限
    R-->>F: 登录态与权限
    F->>F: 校验租户状态，写入 TenantContext / StoreContext
    F->>C: 放行
    C->>S: 业务调用
    S->>M: 查询/写入
    M->>M: 自动追加 tenant_id + 数据权限条件
    M->>DB: 执行 SQL
    DB-->>S: 结果
    S-->>B: 统一响应
    Note over F,S: finally 清理上下文，避免线程复用污染
```

### 4.2 登录链路

1. 输入租户编码（或子域名）+ 账号 + 密码 + 验证码。
2. 校验租户存在且状态可用（未到期/未停用），校验账号状态。
3. BCrypt 校验密码；连续失败锁定；记录登录日志。
4. 生成 JWT（含 `tenantId、userId、jti、tokenVersion`），Redis 保存会话与权限快照。
5. 返回令牌、用户信息、可切换门店列表、菜单树、按钮权限码。
6. 前端根据菜单动态注册路由，根据权限码控制按钮。

### 4.3 报表与看板链路

1. 交易数据实时写入订单/支付/退款表。
2. 定时任务按营业日生成门店、菜品、支付方式、会员、收银员等汇总表。
3. 看板与汇总类报表读汇总表；明细类报表带 `tenant_id + store_id + 时间` 走覆盖索引查询。
4. 大数据量导出进入异步任务，生成 Excel 到对象存储，前端轮询下载链接。
5. 所有报表查询强制继承当前用户的数据范围。

---

## 5. 部署架构

```mermaid
flowchart LR
    U["用户浏览器"] --> CDN["Nginx / CDN<br/>HTTPS / 静态资源"]
    CDN --> APP1["Spring Boot 实例 1"]
    CDN --> APP2["Spring Boot 实例 2"]
    APP1 --> MYSQL[("MySQL 主库")]
    APP2 --> MYSQL
    APP1 --> REPLICA[("MySQL 只读副本")]
    APP2 --> REPLICA
    APP1 --> REDIS[("Redis 哨兵/集群")]
    APP2 --> REDIS
    APP1 --> MQ["MQ（可选）"]
    APP2 --> MQ
    APP1 --> OSS["对象存储"]
    JOB["调度节点"] --> MYSQL
    JOB --> REDIS
    MON["Prometheus / Grafana / 日志"] --> APP1
    MON --> APP2
```

部署要点：

| 项 | 方案 |
| --- | --- |
| 环境 | dev / test / staging / prod 四套隔离环境，配置与数据分离 |
| 应用 | 无状态多实例，会话放 Redis，可水平扩容 |
| 数据库 | 主从复制；报表与导出读副本；按 `tenant_id` 设计索引 |
| 缓存 | Redis 哨兵或集群；Key 统一带租户前缀 |
| 文件 | 对象存储，按 `tenant/{tenantId}/` 分目录 |
| 发布 | 镜像 + 滚动发布；数据库变更用 Flyway 版本化 |
| 监控 | 接口 P95、错误率、慢 SQL、连接池、Redis 命中率、任务失败告警 |

---

## 6. 多租户隔离方案

### 6.1 租户模型

- **平台方**：SaaS 运营主体，拥有平台运营端。
- **租户（Tenant）**：一个商户/品牌，对应一个总部，是计费与隔离的基本单位。
- **总部（HQ）**：租户内的管理组织，可跨门店。
- **门店（Store）**：租户下的经营单元，拥有独立的桌台、订单、收银员、营业数据。
- **员工（User）**：归属于租户，可被授权一个或多个门店；角色决定功能权限与数据范围。

```mermaid
flowchart TB
    PLAT["平台运营方"] --> T1["租户 A · 商户/品牌"]
    PLAT --> T2["租户 B · 商户/品牌"]
    T1 --> H1["总部 A"]
    H1 --> S11["门店 A-1"]
    H1 --> S12["门店 A-2"]
    H1 --> S13["门店 A-N"]
    T2 --> H2["总部 B"]
    H2 --> S21["门店 B-1"]
    H2 --> S22["门店 B-2"]
```

隔离维度：

| 维度 | 字段 | 作用 |
| --- | --- | --- |
| 租户隔离 | `tenant_id` | 商户之间完全不可见，所有业务表必带 |
| 门店隔离 | `store_id` | 同租户内门店数据隔离，总部按权限跨店 |
| 用户隔离 | `user_id / cashier_id` | 收银员仅看本人单据（按角色配置） |
| 平台隔离 | 无 `tenant_id` 的 `plat_*` 表 | 仅平台运营端访问 |

### 6.2 隔离方案选型

| 方案 | 隔离强度 | 成本 | 扩展性 | 适用场景 |
| --- | --- | --- | --- | --- |
| A. 独立数据库/租户 | 最高 | 最高 | 运维复杂，租户多时不可控 | 金融、强合规、超大客户 |
| B. 独立 Schema/租户 | 高 | 高 | 连接池与迁移复杂 | 中大型客户定制 |
| C. 共享库共享表 + `tenant_id` | 中高（靠代码与测试保障） | 最低 | 最好，便于跨租户运营 | 标准化 SaaS，本项目建设期首选 |
| D. 混合模式 | 可分级 | 中 | 好 | 标准租户走 C，VIP/合规客户独立库 |

**结论：首期采用方案 C（共享库共享表 + `tenant_id`），并在架构上预留方案 D 的迁移能力。**

选择理由：

1. 连锁餐饮租户数量多、单租户数据量中等，共享库成本与运维效率最优。
2. MyBatis-Plus 提供成熟的 `TenantLineInnerInterceptor`，可统一注入租户条件。
3. 平台需要跨租户统计（租户数、订单量、到期提醒），共享库实现成本低。
4. 通过“租户上下文 + 强制拦截 + 自动化隔离测试”可以把泄露风险控制在可接受范围。
5. 后续大客户或合规要求出现时，可按 `tenant_id` 将数据迁移到独立库，应用层只需切换数据源路由。

### 6.3 数据模型隔离规范

1. **所有租户业务表必须包含 `tenant_id BIGINT NOT NULL`**，且放在联合索引首列。
2. **所有门店业务表必须包含 `store_id BIGINT NOT NULL`**（总部级配置表可为空）。
3. **唯一约束必须包含 `tenant_id`**，例如：
   - `uk_tenant_store_code (tenant_id, store_code)`
   - `uk_tenant_username (tenant_id, username)`
   - `uk_tenant_order_no (tenant_id, order_no)`
4. **主键使用雪花 ID**，避免自增 ID 暴露数据规模；业务单号单独生成。
5. **禁止物理外键**，使用逻辑关联 + 应用层校验，便于分库迁移。
6. **逻辑删除字段 `deleted`**，所有查询自动带 `deleted = 0`，并纳入租户拦截范围。
7. **金额统一 `DECIMAL(12,2)`**，禁止浮点；时间统一 `DATETIME`，业务时区 `Asia/Shanghai`。
8. **平台级表统一 `plat_` 前缀且不含 `tenant_id`**，与租户表物理分离，便于识别与审计。

### 6.4 租户上下文（TenantContext）

```text
TenantContext
├── tenantId        当前租户 ID（来自 JWT，不接受前端传参）
├── userId          当前用户 ID
├── username
├── platformAdmin   是否平台运营账号
├── storeIds        用户被授权的门店集合
├── currentStoreId  当前切换的门店（可为空表示全部门店）
└── traceId         链路追踪 ID
```

落地要求：

- 使用 `ThreadLocal` 保存上下文；异步任务使用 `TaskDecorator` 或 `TransmittableThreadLocal` 传递并清理。
- 过滤器/拦截器 `finally` 必须调用 `TenantContext.clear()`，防止 Tomcat 线程复用导致串租户。
- 业务代码中**禁止**从 `request.getParameter("tenantId")`、Header、Body 读取租户 ID。
- 平台运营端使用独立的 `PlatformContext` 与独立登录体系，不与租户账号混用。
- 缺少租户上下文时，租户相关 Mapper 调用直接抛出 `TenantContextMissingException`，默认拒绝而非放行。

### 6.5 MyBatis-Plus 租户拦截器

**自动注入规则：**

| SQL 类型 | 行为 |
| --- | --- |
| SELECT | 为 FROM / JOIN 中的租户表追加 `tenant_id = ?` |
| INSERT | 若实体含 `tenant_id` 且为空，自动填充当前租户 |
| UPDATE / DELETE | 追加 `tenant_id = ?`，防止越权修改 |
| 分页查询 | 在 COUNT 与数据 SQL 中均生效 |

**忽略清单（`TenantLineHandler#ignoreTable`）：**

- 平台表：`plat_tenant`、`plat_tenant_package`、`plat_tenant_subscription`、`plat_user`、`plat_operation_log`
- 全局定义表：`sys_menu`、`sys_dict_type`、`sys_dict_item`
- 框架表：`flyway_schema_history`、`qrtz_*`、`xxl_job_*`
- 明确标注 `@InterceptorIgnore(tenantLine = "true")` 的平台级 Mapper 方法

**风险控制：**

1. 禁止在业务 Mapper 中手写 `${}` 拼接；所有动态条件走 `Wrapper` 或参数绑定。
2. 复杂 SQL（UNION、子查询、递归、存储过程）必须评审，并补充隔离集成测试。
3. 租户插件与 JSqlParser 版本必须匹配，升级 Spring Boot/MyBatis-Plus 时回归验证。
4. 所有新增业务表必须在建表规范检查清单中确认包含 `tenant_id` 与联合索引。
5. 代码评审增加“租户隔离”检查项；CI 中运行隔离测试用例。

### 6.6 门店级数据权限

角色数据范围 `data_scope` 定义：

| 范围 | 含义 | 典型角色 |
| --- | --- | --- |
| `ALL` | 本租户全部门店 | 总部管理员、财务总监 |
| `STORE` | 指定门店集合 | 店长、门店财务 |
| `SELF` | 仅本人创建/经手的单据 | 收银员 |

实现方式：

1. `sys_role` 保存 `data_scope`；`sys_user_store` 保存员工与门店的授权关系。
2. 用户多角色时，数据范围取**并集**；存在 `ALL` 则直接全租户可见。
3. 通过 `@DataScope` 注解 + MyBatis 拦截器，在 SQL 中追加 `store_id IN (...)` 或 `cashier_id = ?`。
4. 门店切换 Header `X-Store-Id` 仅作为“当前视角”，必须校验在授权门店集合内；总部可选择“全部门店”。
5. 没有门店权限的用户访问他店 ID 时，统一返回 404/403，不泄露资源是否存在。
6. 导出、打印、报表、异步任务同样继承数据范围，不能只在列表接口做校验。

### 6.7 Redis 隔离

**Key 规范：**

```
saas:{tenantId}:{module}:{business}:{key}
```

示例：

| Key | 用途 | TTL |
| --- | --- | --- |
| `saas:1001:auth:token:{userId}:{jti}` | 登录态 | 2h |
| `saas:1001:auth:perm:{userId}` | 权限快照 | 30min |
| `saas:1001:cache:dict:{type}` | 字典缓存 | 1h + 随机抖动 |
| `saas:1001:trade:order:seq:{date}:{storeId}` | 订单号序列 | 24h |
| `saas:1001:lock:checkout:{orderId}` | 结账分布式锁 | 30s |
| `saas:1001:idem:{key}` | 幂等键 | 24h |

要求：

- 统一使用 `TenantKeyGenerator` / `TenantRedisTemplate` 包装，禁止业务代码裸拼 Key。
- 缓存 Value 必须能区分租户，避免不同租户相同业务 ID 命中同一缓存。
- 分布式锁 Key 必须带租户与门店，防止跨租户锁竞争。
- 缓存删除/更新同样带租户前缀；批量清理按租户前缀扫描，禁止 `KEYS *`。

### 6.8 异步、消息与定时任务

| 场景 | 隔离要求 |
| --- | --- |
| 线程池 | 使用 `TaskDecorator` 复制 `TenantContext`，任务结束清理 |
| MQ 消息 | 消息体显式携带 `tenantId / storeId`，消费端先恢复上下文再处理 |
| 定时任务 | 按租户遍历，每个租户设置上下文后执行；平台任务显式使用忽略租户的 Mapper |
| 报表导出 | 导出任务记录 `tenant_id / user_id / 查询条件`；文件路径带租户前缀；下载校验归属 |
| 短信/打印 | 任务记录租户与门店，失败重试不得跨租户 |
| 缓存预热 | 按租户维度预热，禁止无租户上下文的全表扫描 |

### 6.9 文件与导出隔离

- 对象存储路径：`tenant/{tenantId}/{module}/{yyyyMM}/{uuid}.xlsx`。
- 下载接口必须校验文件归属当前租户；禁止直接暴露对象存储永久 URL，使用短时效签名 URL。
- 导出任务列表按租户与用户过滤；导出内容遵循数据权限。
- 导入模板校验租户字段，禁止通过导入写入其他租户数据。

### 6.10 租户生命周期

```mermaid
stateDiagram-v2
    [*] --> 开通中: 平台创建租户
    开通中 --> 正常: 初始化完成
    正常 --> 即将到期: 到期前 30/7/1 天提醒
    即将到期 --> 只读: 到期未续费（宽限期）
    只读 --> 正常: 续费
    只读 --> 停用: 宽限期结束
    停用 --> 正常: 重新开通
    停用 --> 注销: 客户申请 + 数据保留期结束
    注销 --> [*]: 数据归档/删除
```

**开通初始化（模板化）：**

1. 创建租户记录、租户编码、套餐与到期时间。
2. 初始化总部组织、默认门店、默认仓库/营业日参数。
3. 初始化角色：总部管理员、门店店长、收银员、财务；绑定默认菜单与数据范围。
4. 创建总部管理员账号，生成初始密码并强制首次修改。
5. 初始化字典、付款方式、打印模板、参数默认值。
6. 记录开通日志，发送账号通知。

**停用/到期：**

- 登录时校验租户状态；到期进入只读（可查不可写）或直接停用，按商务策略配置。
- 定时任务每日检查到期租户并发送提醒。
- 停用租户的定时任务跳过；数据保留，支持导出与恢复。

### 6.11 平台运营端与跨租户访问

- 平台账号存 `plat_user`，独立登录入口与独立 JWT 受众（audience）。
- 平台端只能访问平台表与脱敏统计，不默认提供进入租户业务数据的入口。
- 如确需协助排查，采用“**授权协助模式**”：租户管理员授权 + 有效期 + 全程审计 + 只读优先，禁止静默 impersonation。
- 任何跨租户查询必须走显式的 `PlatformQueryService`，禁止在业务 Mapper 上直接忽略租户拦截。

### 6.12 隔离验证与测试

| 测试类型 | 内容 |
| --- | --- |
| 单元/集成测试 | 两个租户构造相同业务编码，验证互不可见、互不可改 |
| 越权测试 | 用租户 A 的令牌访问租户 B 的资源 ID，期望 404/403 |
| 门店越权测试 | 门店 A 用户访问门店 B 的订单/报表/导出 |
| 缓存隔离测试 | 相同业务 Key 在不同租户下不串值 |
| 异步隔离测试 | 线程池/MQ/定时任务执行后上下文正确恢复与清理 |
| SQL 审计 | 扫描业务 SQL 是否缺少 `tenant_id` 条件 |
| 渗透测试 | IDOR、越权、SQL 注入、文件越权下载 |
| 数据迁移演练 | 单租户导出、独立库迁移与回滚 |

### 6.13 演进路线

1. **首期**：共享库共享表 + 强制租户拦截 + 数据权限 + 隔离测试。
2. **中期**：报表读写分离、预聚合、导出异步化；热点数据缓存。
3. **规模期**：按 `tenant_id` 分库（ShardingSphere）或 VIP 租户独立库；报表库/ES 独立。
4. **平台化**：开放 API、租户级配额与计费、跨区域部署。

---

## 7. 数据架构概览

### 7.1 数据域划分

| 数据域 | 表前缀 | 是否含 `tenant_id` | 说明 |
| --- | --- | --- | --- |
| 平台 | `plat_` | 否 | 租户、套餐、平台账号、平台日志 |
| 权限系统 | `sys_` | 是（菜单/字典除外） | 用户、角色、菜单、门店授权、日志、参数 |
| 门店 | `biz_store` 等 | 是 | 门店、区域、设备、支付/打印/短信配置 |
| 基础资料 | `biz_` | 是 | 桌台、菜品、套餐、做法、规格、经营设置 |
| 交易 | `trade_` | 是 | 订单、明细、支付、退款、交班、预订、敏感操作 |
| 会员 | `mem_` | 是 | 会员、资产、优惠券、积分、充值 |
| 营销 | `mkt_` | 是 | 促销、会员营销、积分商城 |
| 报表 | `rpt_` | 是 | 日汇总、维度汇总、导出任务 |
| 企业挂账 | `credit_` | 是 | 企业、挂账单、还款、对账 |
| 日志 | `log_` | 是 | 操作日志、登录日志、接口审计 |

### 7.2 关键设计约定

| 项 | 约定 |
| --- | --- |
| 主键 | `BIGINT` 雪花 ID，应用生成 |
| 租户 | 所有业务表 `tenant_id NOT NULL`，联合索引首列 |
| 门店 | 门店业务表 `store_id NOT NULL`；总部配置表可空 |
| 金额 | `DECIMAL(12,2)`，Java `BigDecimal`，接口序列化为字符串 |
| 时间 | `DATETIME`，统一 `Asia/Shanghai`；报表按 `biz_date` 营业日 |
| 状态 | 统一枚举 + 字典，禁止魔法值 |
| 删除 | `deleted TINYINT` 逻辑删除 + `deleted_at` |
| 审计 | `created_by / created_at / updated_by / updated_at` |
| 快照 | 订单明细保存菜品名称、单价、做法、规格快照，避免主数据变更影响历史 |
| 幂等 | 资金类操作使用业务幂等键 + 唯一索引 + 分布式锁 |

### 7.3 缓存与报表策略

- **缓存**：权限、字典、门店配置、支付方式、菜品分类等读多写少数据；写后主动失效。
- **报表**：
  - 明细报表：基于订单/支付明细表 + 覆盖索引实时查询，限制最大时间跨度。
  - 汇总报表：定时任务生成日/月汇总表，看板与排行优先读汇总。
  - 导出：统一异步任务，EasyExcel 流式写对象存储，限制单次导出行数与并发。
- **对账**：支付流水、订单、退款三方按日对账，差异进入异常表并告警。

---

## 8. 安全架构

| 领域 | 措施 |
| --- | --- |
| 认证 | BCrypt 密码、验证码、失败锁定、JWT 短时效 + 刷新、令牌版本注销 |
| 授权 | RBAC + 菜单/按钮权限码 + 接口级鉴权 + 数据范围 |
| 租户安全 | 服务端注入租户、默认拒绝、跨租户测试、平台访问审计 |
| 传输 | 全站 HTTPS、CORS 白名单、安全响应头 |
| 输入 | 参数校验、SQL 参数绑定、文件类型/大小校验、XSS 过滤 |
| 资金 | 幂等键、唯一流水、操作留痕、敏感操作二次确认与权限 |
| 审计 | 登录日志、操作日志、敏感操作日志、导出日志、跨店查询日志 |
| 数据 | 手机号等脱敏展示、备份加密、最小权限数据库账号 |
| 接口 | 限流、防重放（时间戳 + nonce）、回调验签 |

---

## 9. 待确认项

以下决策会影响详细设计与工作量，需业务方确认：

1. **租户隔离模式**是否确认采用“共享库共享表 + `tenant_id`”，是否有个别 VIP 客户需要独立库？
2. **租户识别方式**：登录页输入租户编码，还是使用独立子域名（如 `brand.saas.com`）？是否需要两者都支持？
3. **交易收银模块**：源文档未单独列出订单/支付/交班，但报表与看板依赖它，是否纳入首期 P0？
4. **支付渠道**：首期对接真实微信/支付宝，还是先做适配器 + Mock，后续接入？
5. **报表范围**：报表中心约 40 张报表，是否全部首期交付？建议按 P0/P1/P2 分批。
6. **硬件与生态**：打印设备、KDS、叫号、小程序/公众号是否首期对接真实设备/平台？
7. **部署形态**：私有化部署还是公有云 SaaS？是否要求信创/等保？
8. **规模基线**：预计租户数、门店数、日订单量、峰值 QPS，用于性能与分库阈值设计。
9. **数据保留与注销**：停用租户数据保留多久？注销后是归档还是物理删除？
10. **平台运营端**：首期是否需要完整的租户开通、套餐计费、到期停用后台？
