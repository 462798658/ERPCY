# ERPCY

小鹿连锁餐饮 SaaS 收银后台（总部 + 多门店）。

> 当前阶段：**V1 开发中**。已完成工程脚手架、多租户隔离底座、租户编码登录、门店列表端到端纵切。
>
> **V1 首期**：多租户、权限、门店、基础资料、会员、营销配置、系统管理、平台运营；**不含交易收银**。
>
> **V2**：交易收银、经营看板、P0 交易类报表、企业挂账；第三方首期全部 Mock。
>
> 部署形态：公有云 SaaS + 私有云 SaaS。

## 文档

| 文档 | 内容 |
| --- | --- |
| [整体架构与多租户隔离方案](docs/architecture.md) | 架构分层、模块划分、请求链路、公有云/私有云部署、租户隔离机制 |
| [需求与架构规格](docs/spec.md) | V1/V2 功能范围、业务流程、数据架构、接口规范、前端架构、非功能需求 |
| [分阶段任务](docs/tasks.md) | V1 Phase 0-7、V2 Phase 8-11 任务拆分、依赖、里程碑与 DoD |
| [验收清单](docs/checklist.md) | V1/V2 分开验收：多租户、权限、功能、性能、安全、部署 |

## 工程结构

```
backend/                 Spring Boot 3.3 + MyBatis-Plus 3.5 多模块
  saas-common/           统一响应、错误码、公共模型
  saas-framework/        租户上下文、MyBatis 租户拦截器、JWT、TraceId、审计填充
  saas-app/              认证、租户、门店、启动类与配置
frontend/                Vue3 + TypeScript + Vite + Element Plus
docs/                    架构、需求、任务与验收文档
docker-compose.yml       本地 MySQL 8 / Redis 7 / MinIO
```

## 本地启动

### 1. 启动基础设施（可选，已有 MySQL/Redis 可跳过）

```bash
docker compose up -d
```

### 2. 启动后端

```bash
cd backend
mvn -DskipTests package
java -jar saas-app/target/saas-app-0.1.0-SNAPSHOT.jar
```

- 首次启动由 Flyway 自动建表，并写入演示租户与账号。
- 接口文档：http://localhost:8080/swagger-ui.html
- 无 Redis 时可设置 `AUTH_SESSION_STORE_ENABLED=false` 退化为纯 JWT 校验。

### 3. 启动前端

```bash
cd frontend
npm install
npm run dev
```

访问 http://localhost:5173 。

### 演示账号

| 租户编码 | 账号 | 密码 | 说明 |
| --- | --- | --- | --- |
| `demo` | `admin` | `admin123` | 总部管理员，可见全部门店 |
| `demo` | `manager` | `manager123` | 中心店店长，仅可见授权门店 |

### 常用环境变量

| 变量 | 默认值 | 说明 |
| --- | --- | --- |
| `DB_HOST` / `DB_PORT` / `DB_NAME` | `127.0.0.1` / `3306` / `saas` | MySQL 连接 |
| `DB_USER` / `DB_PASSWORD` | `root` / `root` | MySQL 账号 |
| `REDIS_HOST` / `REDIS_PORT` | `127.0.0.1` / `6379` | Redis 连接 |
| `JWT_SECRET` | 开发默认值 | 生产必须覆盖，长度不少于 32 字节 |
| `AUTH_SESSION_STORE_ENABLED` | `true` | 是否用 Redis 保存可撤销会话 |
| `SAAS_BOOTSTRAP_ENABLED` | `true` | 是否写入演示数据，生产请关闭 |

## 质量校验

```bash
cd backend && mvn test          # 后端编译 + 单元测试
cd frontend && npm run build    # 前端类型检查 + 生产构建
```

CI 配置见 [.github/workflows/ci.yml](.github/workflows/ci.yml)。
