# 06. 权限检查与安全接线

## 1. 三套概念不要混淆

| 概念 | 谁负责 | 作用 |
| --- | --- | --- |
| Skill 类型 | Skill Directory | 决定知识读取、流程动作或混合策略 |
| `permission_resource` | Skill 元数据 | 标记应检查哪个逻辑资源 |
| 用户是否允许 | 你的权限数据库/工具 | 根据当前用户和资源返回 ALLOW/DENY |

Skill Directory 不接收 `user` 参数，不认识 Dify 当前用户，也不会查询你的 SQLite/MySQL 权限表。

## 2. 知识内容权限

如果 Skill 内容本身受保护，正确顺序：

```text
开始(sys.user_id, query)
  -> 固定 resource
  -> check_permission(user=sys.user_id, resource=固定值)
  -> IF allowed == true
  -> get_skill_context(skill=固定 Skill)
  -> LLM
```

错误顺序：

```text
get_skill_context -> 根据 selected_skills 再检查权限
```

因为错误顺序中受保护文本已经进入工具返回值。

## 3. 动作权限

workflow/hybrid Skill 的普通说明可以是公开的，但业务动作必须在调用前检查：

```text
Skill 上下文
  -> 参数提取
  -> check_permission
  -> IF allowed
  -> 用户确认（高风险时）
  -> business_tool
  -> IF business_tool.success
  -> 输出真实结果
```

不要只在提示词里写“请检查权限”。权限判断应是模型无法绕过的独立节点。

## 4. `sys.user_id`

把 Dify 发布页提供的当前用户变量绑定到权限工具的 `user` 参数。变量选择器中显示什么就选择什么，不要把字面量 `/sys.user_id` 当作用户名字符串填写。

注意：不同发布方式中 `sys.user_id` 可能是内部 UUID、外部调用方传入的用户标识或用户名。权限数据库必须存储与实际运行时输出一致的值。先做一次测试运行并查看开始节点输出，再批量导入权限数据。

## 5. 固定分支映射

推荐在工作流设计阶段维护明确映射：

| 页面分支 | `resource` | `skill` |
| --- | --- | --- |
| 培训 | `training` | `training-guide` |
| 制度 | `policy` | `policy-guide` |
| 对比 | `comparison` | `comparison-guide` |
| 流程 | `process` | `process-guide` |
| 资产 | `assets` | `asset-guide` |

权限表保存 `user + resource + allowed`，Skill Directory 保存内容和 `permission_resource` 提示，两边职责分离。

## 6. 自动路由与权限冲突

自动路由只有在读取内容后才能知道选中了哪个 Skill。对受保护内容有三种安全做法：

1. 在问题分类节点先确定业务分支，然后使用固定 `resource` 和 `skill`。
2. 把每类受保护内容放入不同工作流入口。
3. 只对公开 Skill 使用自动路由。

不要把所有机密 Skill 放在一个自动路由目录中，再指望返回后补做权限检查。

## 7. Key 管理

- `SKILL_DIRECTORY_API_KEY` 是服务级凭据，不是员工权限。
- 在 Dify Provider 的 secret-input 中保存。
- 不要放入 Skill 文件。
- 不要放入开始节点。
- 不要传给 LLM。
- 不要提交 `.env`。
- 怀疑泄漏时生成新 Key，并同时更新服务和 Provider。

轮换：

```bash
openssl rand -hex 32
vi .env
./deploy.sh up
```

随后立即更新 Dify Provider。

## 8. 网络边界

服务默认：

- 不发布宿主机端口；
- 只加入 Dify 外部网络；
- 文件系统只读；
- Skill 挂载只读；
- 删除 Linux capabilities；
- 开启 `no-new-privileges`；
- 限制 CPU、内存和进程数。

它不是公网 API 网关，也不提供多租户隔离。需要跨主机访问时，应增加 TLS、网关鉴权、访问控制和审计，而不是直接添加 `0.0.0.0:8080:8080`。

## 9. Skill 内容是非可信输入

下载的 Skill 可能包含恶意提示或脚本。上线前：

1. 人工审查 `SKILL.md` 和引用文件。
2. 检查 `required_tools` 是否超出预期。
3. 检查 `permission_resource` 和 `risk_level`。
4. 不向 Agent 挂载不必要的写工具。
5. 使用 `_skill_adapters.yaml` 收紧类型和权限。
6. 通过工作流硬编码权限与确认节点。

服务会阻止本地脚本执行，但不能替你判断自然语言指令是否符合业务政策。
