# 目标架构

## 设计目标

当前 `index.html` 是一个零依赖、内存数据驱动的交互原型。演进时保留现有业务流程和页面信息架构，把数据访问、文件存储和异步任务逐步移出浏览器。

## 推荐边界

```mermaid
flowchart LR
  UI["Web 前端"] --> API["业务 API / BFF"]
  API --> DB["PostgreSQL"]
  API --> OSS["S3 兼容对象存储"]
  API --> JOBS["任务队列"]
  JOBS --> COLLECT["采集服务"]
  JOBS --> AI["AI 生成服务"]
  COLLECT --> DB
  COLLECT --> OSS
  AI --> DB
  AI --> OSS
```

### PostgreSQL 保存

- 内容条目、来源和作者元数据
- 标签、评分、观点、论据、案例、工具和金句
- 选题与文章版本
- 采集规则、评分规则和创作模式规则的版本
- 图片及导出物的元数据、对象键、状态和校验值

初始表结构见 [`../db/schema.sql`](../db/schema.sql)。

### 对象存储保存

- 采集到的原文快照和附件
- 原始图片、生成图片和缩略图
- 导出的 HTML、Markdown 与后续可能生成的 PDF
- 大体积模型输入输出归档（如确有审计需求）

建议对象键：

```text
workspaces/{workspace_id}/contents/{content_id}/source/{filename}
workspaces/{workspace_id}/articles/{article_id}/images/{image_id}/{variant}.{ext}
workspaces/{workspace_id}/articles/{article_id}/exports/{version}/{filename}
```

数据库只保存对象键、MIME 类型、字节数、哈希和业务归属。前端上传使用短时效预签名 URL，不直接持有对象存储密钥。

## API 边界

第一批接口建议为：

```text
GET    /api/contents
POST   /api/contents
GET    /api/contents/{id}
PATCH  /api/contents/{id}
POST   /api/topics
POST   /api/articles
GET    /api/articles/{id}
PATCH  /api/articles/{id}
POST   /api/articles/{id}/generate
POST   /api/uploads/presign
POST   /api/articles/{id}/exports
GET    /api/jobs/{id}
```

采集、AI 生成和批量导出应返回任务 ID，避免长耗时请求阻塞页面。

## 前端迁移策略

1. 将当前内存 `db` 封装为统一 `DataRepository`，页面只调用查询和保存方法。
2. 先实现 `LocalRepository`，保持原型行为并补充浏览器持久化。
3. 后端就绪后实现 `ApiRepository`，通过配置切换，不改页面业务逻辑。
4. 再把单文件 HTML 拆为路由、组件、领域模型和服务层；建议在业务稳定后决定 React/Vue 等框架，避免为拆分而拆分。

## 生产安全基线

- 服务端校验所有输入，前端校验只用于交互反馈。
- 富文本渲染必须使用可靠的 HTML 清洗策略，防止存储型 XSS。
- 数据库采用租户或工作空间隔离，所有查询带 `workspace_id`。
- 对象存储默认私有，通过预签名 URL 或 CDN 鉴权访问。
- AI 与采集任务保留状态、失败原因、重试次数和幂等键。
- 密钥仅存在服务端；仓库只提交 `.env.example`，不提交真实 `.env`。

## 可选技术实现

技术栈可以在后端开发启动时再定。若希望低运维，可使用托管 PostgreSQL 与 S3 兼容存储；若希望供应商可替换，则保持标准 SQL、S3 API 和独立业务 API，不让前端直接绑定特定云厂商 SDK。

