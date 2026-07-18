# 05. Skill 编写与目录规范

## 1. 最小目录

```text
my-skill/
└── SKILL.md
```

推荐目录：

```text
my-skill/
├── SKILL.md
├── references/
│   ├── index.md
│   └── topic-a.md
└── workflows/
    └── start.md
```

`SKILL.md` 必须位于 Skill 根目录。Skill 根目录的直接子目录可以自由命名。

## 2. 完整 front matter

```yaml
---
name: access-request
description: 引导受控的系统权限申请
version: 1.0.0
skill_type: workflow
tags: [权限申请, access, onboarding]
required_tools: [employee_lookup, access_request_create]
permission_resource: access_request
risk_level: high
entrypoint: workflows/start.md
---
```

字段：

| 字段 | 必填 | 说明 |
| --- | --- | --- |
| `name` | 推荐 | API 使用的唯一名称，只允许字母、数字、点、下划线和连字符 |
| `description` | 推荐 | 自动路由的主要依据，写清“处理什么问题” |
| `version` | 否 | Skill 自身版本 |
| `skill_type` | 推荐 | `knowledge`、`workflow` 或 `hybrid` |
| `tags` | 否 | 最多 32 个标签，会参与自动路由，可使用中文 |
| `required_tools` | 流程型推荐 | Dify 中必须另外挂载的工具名称 |
| `permission_resource` | 受保护内容/动作推荐 | 传给外部权限系统的逻辑资源名 |
| `risk_level` | 否 | `low`、`medium`、`high` |
| `entrypoint` | 否 | 主流程文本，默认 `SKILL.md` |

`description` 和 `tags` 应写用户实际会使用的词，不要只写项目代号。

## 3. knowledge Skill

目标：从实际读取的内容回答，不执行动作。

```yaml
---
name: product-guide
description: 回答产品规格、兼容性和配置说明
skill_type: knowledge
tags: [产品, 规格, compatibility]
---
```

`SKILL.md` 应明确：

- 先读哪个索引；
- 哪些文件覆盖哪些主题；
- 内容缺失时如何回答；
- 禁止根据常识补写哪些字段。

knowledge Skill 不能声明 `required_tools`。既查询又执行动作时改用 `hybrid`。

## 4. workflow Skill

目标：描述步骤，但实际动作由 Dify 中明确的业务工具完成。

```yaml
skill_type: workflow
required_tools: [employee_lookup, ticket_create]
permission_resource: ticket
risk_level: high
entrypoint: workflows/create.md
```

流程文本至少写清：

1. 必需输入；
2. 权限检查位置；
3. 每一步调用哪个已挂载工具；
4. 是否需要用户确认；
5. 成功必须观察什么返回值；
6. 哪些情况立即停止；
7. 禁止执行的动作。

不要写“创建完成”这种无条件结果。应写“仅当 `ticket_create` 返回 success 和 ticket_id 时报告完成”。

## 5. hybrid Skill

目标：同一领域既能查资料，也能发起动作。

```yaml
skill_type: hybrid
required_tools: [service_health_read]
permission_resource: incident_diagnostics
risk_level: medium
```

在正文中明确分成：

```markdown
## Information requests
...

## Action requests
...
```

信息请求使用 knowledge 规则；动作请求使用 workflow 规则。

## 6. 第三方 Skill 不能修改时

在总 Skill 目录创建 `_skill_adapters.yaml`：

```yaml
version: 1
skills:
  downloaded-skill-name:
    skill_type: workflow
    tags: [部署, automation]
    required_tools: [deployment_request_create]
    permission_resource: deployment
    risk_level: high
    entrypoint: SKILL.md
```

可覆盖字段：

```text
skill_type
tags
required_tools
permission_resource
risk_level
entrypoint
```

名称必须与 Skill 实际解析出的 `name` 完全一致。

## 7. ZIP 格式

允许两种：

```text
SKILL.md
references/a.md
```

或：

```text
my-skill/SKILL.md
my-skill/references/a.md
```

不允许一个 ZIP 内放多个 Skill，也不允许根目录之外混入其他文件。

服务会拒绝或跳过：

- `../` 路径穿越；
- 绝对路径；
- 符号链接；
- 重复路径；
- 过高压缩比；
- 超过配置上限的文件和压缩包；
- 无效 YAML front matter。

## 8. 可读取文件

默认可返回：

```text
.md .txt .json .yaml .yml .csv .tsv .xml
```

文件必须是 UTF-8 文本。图片、PDF、Office 文件和二进制文件可以存在于目录中，但不会通过 `read_skill_file` 返回。应先离线转换成 Markdown 或文本引用。

脚本可以被识别为自动化资产，但永远不会执行。存在脚本且未声明类型时，服务会保守推断为 `hybrid` 并返回配置警告。

## 9. 提高路由准确率

1. `name` 保持短且稳定。
2. `description` 同时写领域和任务，例如“回答考勤与休假制度”，不要只写“内部助手”。
3. `tags` 加入用户会说的中文词、英文缩写和同义词。
4. 引用文件名使用可理解的主题名。
5. 一个 Skill 只负责一个清晰领域；过大的万能 Skill 很难路由。
6. 固定业务分支直接传 `skill`，不要依赖自动选择。

## 10. 本地验证

启动后：

```bash
./deploy.sh verify
```

检查：

```text
invalid_package_count = 0
```

然后在 Dify 调用 `list_skills`，确认每个 Skill 的：

```text
name
description
tags
skill_type
required_tools
permission_resource
configuration_warnings
```
