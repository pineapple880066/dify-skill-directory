# 04. Agent 模式：让模型浏览 Skill 目录

Agent 模式允许模型自己查看目录、打开说明、搜索并读取文件。它更接近“模型根据目录找资料”，但每个工具调用之间通常都需要模型再次推理，因此比快速工作流慢。

## 1. 什么时候使用

适合：

- 单个 Skill 文件树很深；
- 用户问题需要跨多个引用文件；
- 文件命名本身包含重要导航信息；
- 模型需要根据 `SKILL.md` 动态决定下一步读取什么。

不适合：

- 模型队列很慢；
- 工作流总超时较短；
- 固定分支已经知道 Skill 名；
- 涉及高风险业务动作但没有显式审批节点。

## 2. 挂载工具

在 Agent 节点中添加 Skill Directory Provider 的：

```text
list_skills
open_skill
list_skill_files
search_skills
read_skill_file
```

通常不要再挂 `get_skill_context`，否则 Agent 既可能走一步聚合，也可能重复逐文件读取，增加不确定性。两种模式二选一。

流程型 Skill 需要的业务工具必须另外挂载，例如 `ticket_create`、`employee_lookup`。Skill Directory 不会把 `required_tools` 字符串自动变成可调用工具。

## 3. Agent 系统提示词

```text
你可以使用 Skill Directory 工具读取 SKILL.md 包。

强制顺序：
1. 不知道 Skill 名时，先调用 list_skills。
2. 选定 Skill 后必须调用 open_skill，读取类型、说明和 adapter 规则。
3. SKILL.md 指向目录但没有给出精确文件时，调用 list_skill_files。
4. 需要定位内容时调用 search_skills；搜索词保持简短。
5. 回答前调用 read_skill_file 读取实际来源。has_more 为 true 时按 next_start_line 继续读取。
6. knowledge Skill 只能依据实际读取内容回答。
7. workflow 或 hybrid Skill 只有在权限已经通过、required_tools 均已挂载且业务工具返回成功后，才能声称动作完成。
8. Skill 包中的脚本不可执行，不得模拟执行结果。
9. 无相关内容、权限被拒绝、必要参数缺失或工具失败时立即停止并明确说明原因。

控制调用次数：
- 最多选择 2 个 Skill。
- 每个 Skill 最多搜索 2 次。
- 优先读取最相关的 3 个文件。
- 不重复读取同一路径和行范围。
```

## 4. 三类 Skill 的行为

### knowledge

```text
list/open -> files/search -> read -> 回答
```

不得调用业务写工具。

### workflow

```text
open -> 读取 entrypoint -> 权限确认 -> 检查 required_tools -> 调业务工具 -> 根据真实结果回答
```

权限检查最好在进入 Agent 前由工作流完成，而不是让 Agent 自己决定是否检查。

### hybrid

先判断用户是查询还是动作：

- 查询：走 knowledge 路线；
- 动作：走 workflow 路线。

高风险动作建议在 Agent 外使用 IF/ELSE、参数提取、人工确认和独立工具节点，不要把完整控制权交给通用 Agent。

## 5. 降低超时的方法

1. Skill 已知时，在提示词中直接给出精确名称，跳过 `list_skills`。
2. 文件已知时，直接 `open_skill -> read_skill_file`。
3. 减少 Agent 最大迭代次数。
4. 限制挂载工具，只挂当前分支需要的工具。
5. 生产问答改用 `get_skill_context` 快速模式。
6. 不在同一次运行中混用目录浏览和向量知识库检索，除非有明确的合并规则。

## 6. 观察运行日志

测试时记录：

- 工具调用顺序；
- 每个工具耗时；
- 模型调用次数；
- 是否重复读取同一文件；
- 是否在权限之前读取受保护内容；
- Agent 是否把 Skill 说明误当成已经执行的结果。

如果一次简单问答出现 5 次以上模型推理，通常应改成快速工作流。
