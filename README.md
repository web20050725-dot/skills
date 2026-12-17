# Skills

个人通用 Agent Skills 仓库，适用于 Antigravity 等支持 `SKILL.md` 规范的 AI 编程助手。

## 收录列表

| Skill | 说明 |
|---|---|
| [doc-driven-dev](./doc-driven-dev/SKILL.md) | 文档驱动 + 工作包（WP）制的智能体协作开发流程（提炼自 Atlas 项目），含 15 份文档模板与一键脚手架脚本 |

## 使用方式

### 全局安装（所有项目生效）

将需要的 skill 目录复制到全局配置目录：

- **Antigravity**：`~/.gemini/config/skills/<skill-name>/`

### 项目级安装（随仓库共享）

复制到目标项目的 `.agents/skills/<skill-name>/` 并提交到 Git。
