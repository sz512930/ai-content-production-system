# AI 内容生产系统

这是一个可交互的 AI 内容生产系统 V1.1 原型，覆盖采集、内容库、选题、创作、配图、排版和发布流程。

## 在线访问

项目通过 GitHub Pages 自动部署。仓库创建后，访问地址为：

`https://sz512930.github.io/ai-content-production-system/`

## 当前状态

- 单页静态原型，入口为 `index.html`
- 示例数据保存在浏览器内存中，刷新页面后恢复默认值
- 不依赖第三方 JavaScript、字体或图片资源
- GitHub Actions 在每次推送到 `main` 后自动发布

## 本地预览

在项目目录运行：

```bash
python3 -m http.server 4173
```

然后打开 `http://localhost:4173/`。

## 项目结构

```text
.
├── index.html                         # 当前完整原型
├── db/schema.sql                     # PostgreSQL 数据模型草案
├── docs/ARCHITECTURE.md              # 目标架构与对象存储设计
├── docs/ROADMAP.md                   # 从原型到生产系统的实施路径
└── .github/workflows/deploy-pages.yml # GitHub Pages 自动部署
```

## 下一阶段建议

建议采用“前端 + API + PostgreSQL + S3 兼容对象存储”的边界：结构化内容和状态进入 PostgreSQL，原文快照、图片和导出文件进入对象存储，所有写操作通过 API 完成。详细设计见 [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md)。

## 安全说明

不要把数据库密码、对象存储密钥或模型 API Key 写进前端代码或提交到仓库。生产密钥应仅保存在服务端环境变量或密钥管理服务中。

