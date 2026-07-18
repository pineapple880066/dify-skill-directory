# Dify Skill Directory

把本地目录或 ZIP 中的 `SKILL.md` 接入自托管 Dify。它不是另建一套知识库，也不会要求所有请求都经过向量化 RAG。

仓库同时提供：

- 只读 Skill Directory HTTP 服务；
- 可直接安装的 Dify 原生工具插件；
- 无法安装插件时使用的 OpenAPI Schema；
- 低延迟的单次上下文检索；
- 让 Agent 自己浏览目录的细粒度工具；
- 知识型、流程型、混合型 Skill 的不同适配策略；
- 权限检查、工作流接线和排错的完整说明。

## 先理解它做什么

```text
Skill 文件目录（只读）
       |
       v
skill-directory 服务
       |
       +-- get_skill_context：一次选 Skill、找引用、拼上下文
       |
       +-- list/open/files/search/read：让 Agent 分步骤浏览目录
       |
       v
Dify 原生工具插件或 Custom Tool
       |
       v
Dify Workflow / Chatflow / Agent
```

服务只读取有边界的 UTF-8 文本，不执行 Skill 压缩包中的 Python、Shell、JavaScript 或其他脚本。流程授权和业务动作必须由 Dify 中明确的权限工具、IF/ELSE 和业务工具节点完成。

## 推荐哪种接法

| 模式 | 节点结构 | 速度 | 使用场景 |
| --- | --- | --- | --- |
| 快速工作流 | 开始 -> 权限（可选）-> `get_skill_context` -> IF/ELSE -> LLM -> 结束 | 最快且稳定 | 正式问答、模型排队慢、固定业务分支 |
| Agent 浏览目录 | Agent 挂载 list/open/files/search/read | 较慢 | Skill 很复杂，确实需要模型逐层选择文件 |
| 显式流程型 | 权限 -> Skill 上下文 -> 参数提取 -> 业务工具 -> 结果判断 | 可控 | 创建、修改、审批、发消息等动作 |

普通生产问答优先使用第一种。`get_skill_context` 本身不调用模型，因此一次请求通常只有一次工具调用和最后一次 LLM 调用。

## 一、部署服务

环境要求：

- 自托管 Dify；
- Docker Engine 与 Compose v2；
- 有权启动自己的 Docker 容器；
- Skill 文件位于服务器本地目录。

执行：

```bash
git clone https://github.com/pineapple880066/dify-skill-directory.git
cd dify-skill-directory
chmod +x deploy.sh scripts/*.sh
./deploy.sh init
./deploy.sh up
./deploy.sh verify
```

`init` 会尝试从正在运行的 Dify API 容器检测 Docker 网络，并生成 64 位十六进制 API Key。如果自动检测失败：

```bash
docker network ls
./deploy.sh init 你的Dify网络名
```

真实 Skill 目录例如 `/home/your-user/private-data/dify-skills`。编辑 `.env`：

```dotenv
SKILLS_HOST_PATH=/home/your-user/private-data/dify-skills
```

然后重建：

```bash
./deploy.sh up
./deploy.sh verify
```

服务不发布宿主机端口，只能通过 Dify 所在 Docker 网络访问。更完整的 Docker、sudo、更新和验证步骤见 [部署说明](docs/01-deployment.zh-CN.md)。

## 二、安装 Dify 原生插件

从 GitHub Release 下载：

```text
dify-skill-directory-0.1.0.difypkg
```

Dify 页面操作：

1. 右上角打开 **插件**。
2. 点击 **安装插件**。
3. 选择 **通过本地文件**。
4. 上传 `.difypkg` 并确认权限。
5. 打开插件的 Provider 配置。
6. `Base URL` 填 `http://skill-directory:8080`。
7. `API key` 填服务器上 `./deploy.sh show-key` 的输出。
8. 保存后测试 `list_skills` 或 `get_skill_context`。

自托管 Dify 默认可能校验插件签名。未签名包被拒绝时，应先审查源码，再由 Dify 管理员决定签名或调整校验设置。详细步骤见 [插件安装](docs/02-plugin-install.zh-CN.md)。

## 三、最快的工作流接法

画布结构：

```text
开始(query)
   |
   v
权限检查（内容受保护时必须在这里）
   |
   v
Skill Directory / get_skill_context
   |
   v
IF/ELSE: sufficient_context == true
   | true                         | false
   v                              v
LLM                           结束：未找到相关 Skill
   |
   v
结束(answer)
```

`get_skill_context` 节点参数：

| 参数 | 填写方式 |
| --- | --- |
| `query` | 绑定开始节点的完整用户问题 |
| `skill` | 已知 Skill 时填固定名称；自动路由时留空 |
| `max_chars` | 默认 `16000` |
| `max_sources` | 默认 `8` |
| `max_skills` | 默认 `2` |

IF/ELSE 条件：

```text
get_skill_context.sufficient_context 等于 true
```

LLM 系统提示词：

```text
你必须严格依据下面的 Skill 上下文回答。
不得编造上下文中不存在的事实。
如果上下文要求调用业务工具，但当前工作流没有对应工具结果，不得声称动作已经完成。

<skill_context>
{{get_skill_context.context}}
</skill_context>
```

LLM 用户消息绑定开始节点的原始问题。结束节点输出 LLM 的 `text`。

完整逐项配置、失败分支文字输出和测试用例见 [快速工作流](docs/03-fast-workflow.zh-CN.md)。

## 四、六个工具分别做什么

| 工具 | 用途 | 建议谁调用 |
| --- | --- | --- |
| `get_skill_context` | 一次选择 Skill、检索引用并拼接上下文 | 普通 Workflow |
| `list_skills` | 返回 Skill 目录和类型 | Agent 或排错 |
| `open_skill` | 读取 `SKILL.md` 和类型适配规则 | Agent |
| `list_skill_files` | 列出 Skill 内文件路径 | Agent |
| `search_skills` | 精确文本搜索，返回文件和行号 | Agent |
| `read_skill_file` | 分页读取一个 UTF-8 文本文件 | Agent |

Agent 模式的工具顺序、系统提示词和停止条件见 [Agent 模式](docs/04-agent-mode.zh-CN.md)。

## 五、Skill 分三类

```yaml
---
name: employee-handbook
description: 回答员工手册、考勤和休假问题
version: 1.0.0
skill_type: knowledge
tags: [员工手册, 考勤, 休假]
---
```

| `skill_type` | 允许行为 | 推荐接法 |
| --- | --- | --- |
| `knowledge` | 读取内容并回答，不执行业务动作 | 快速工作流 |
| `workflow` | 返回步骤；实际动作只能由挂载的 Dify 工具执行 | 显式流程或受控 Agent |
| `hybrid` | 区分“查资料”和“执行动作” | IF/ELSE 分流 |

流程型字段示例：

```yaml
skill_type: workflow
required_tools: [employee_lookup, account_create]
permission_resource: onboarding
risk_level: high
entrypoint: workflows/start.md
```

现成 Skill 不能改时，可在 Skill 根目录放 `_skill_adapters.yaml` 做外部适配。字段定义、目录结构、ZIP 规则和三类完整示例见 [Skill 编写规范](docs/05-skill-authoring.zh-CN.md)。

## 六、权限边界

`permission_resource` 是给工作流设计者和 Agent 的提示，不是数据库授权本身。本服务不知道当前用户，也不会自动放行或拒绝。

受保护内容必须按下面顺序：

```text
sys.user_id -> 你的权限检查工具 -> IF/ELSE allowed == true -> Skill 工具
```

不要先调用 `get_skill_context` 再检查读取权限，因为这时内容已经被读取。自动选择 Skill 与受保护内容同时存在时，应先通过问题分类或固定分支确定 `skill` 和 `resource`，完成权限检查后再调用 Skill。

权限接线详见 [权限与安全](docs/06-permissions.zh-CN.md)。

## 七、不能安装插件时

在 **工具 -> 自定义工具** 中导入：

- `openapi/dify-skill-context-fast.yaml`：只暴露最快的单次上下文接口；
- `openapi/dify-skill-directory-tool.yaml`：暴露全部 HTTP 接口。

鉴权选择 API Key/Header：

```text
Header: X-API-Key
Value: ./deploy.sh show-key 的输出
```

Custom Tool 会经过 Dify SSRF 防护，访问私有 Docker 域名时可能被拦截。优先使用原生插件；必须使用 OpenAPI 时见 [OpenAPI 备用方案](docs/07-openapi-fallback.zh-CN.md)。

## 八、排错入口

```bash
./deploy.sh verify
./deploy.sh logs
docker inspect dify-skill-directory --format '{{json .NetworkSettings.Networks}}'
```

常见问题：

- Docker daemon 无权限；
- Provider 报 `Connection refused`；
- Custom Tool 被 SSRF protection 拦截；
- `list_skills` 返回 0；
- ZIP 或 `SKILL.md` 被判定无效；
- `sufficient_context=false`；
- Agent 工具调用太多导致超时。

逐项处理见 [排错手册](docs/08-troubleshooting.zh-CN.md)。

## 官方参考

- [Dify Tool Plugin](https://docs.dify.ai/en/develop-plugin/dev-guides-and-walkthroughs/tool-plugin)
- [Dify CLI](https://docs.dify.ai/en/develop-plugin/getting-started/cli)
- [通过本地文件安装插件](https://docs.dify.ai/en/develop-plugin/publishing/marketplace-listing/release-by-file)
- [Tool 返回值与工作流变量](https://docs.dify.ai/en/develop-plugin/features-and-specs/plugin-types/tool)

原创代码使用 Apache-2.0。仓库不包含公司名单、内部 Skill、服务器配置、私有 IP、业务凭据或用户数据。
