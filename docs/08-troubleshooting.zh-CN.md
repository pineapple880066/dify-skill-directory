# 08. 排错手册

## 1. `Cannot connect to the Docker daemon`

检查：

```bash
docker info
sudo -v
sudo docker info
```

没有 sudo 权限时，联系管理员代为部署或评估加入 docker 用户组。反复输入错误密码不会解决 Docker socket 权限。

## 2. `Dify network was not detected`

```bash
docker ps --filter label=com.docker.compose.service=api
docker network ls
```

确认 Dify 正在运行，然后指定网络：

```bash
./deploy.sh init docker_default
```

网络名以实际输出为准。

## 3. `list_skills` 返回 0

检查 `.env`：

```bash
grep '^SKILLS_HOST_PATH=' .env
```

检查挂载：

```bash
docker inspect dify-skill-directory --format '{{json .Mounts}}'
docker exec dify-skill-directory find /skills -maxdepth 3 -name SKILL.md -print
```

每个目录必须直接包含 `SKILL.md`。ZIP 内必须只有一个 Skill 根。

## 4. `invalid_package_count` 大于 0

```bash
./deploy.sh verify
./deploy.sh logs
```

返回的 `invalid_packages` 会包含来源文件名和原因。常见原因：

- YAML front matter 没有正确结束；
- `name` 含空格或中文；
- `skill_type` 不在三种类型中；
- knowledge Skill 声明了 `required_tools`；
- `entrypoint` 不存在；
- ZIP 包含多个根目录或路径穿越；
- 文件过大或压缩比异常。

## 5. Provider 保存时报 `Connection refused`

先确认服务：

```bash
./deploy.sh verify
docker inspect dify-skill-directory --format '{{json .NetworkSettings.Networks}}'
```

再确认 Dify plugin daemon 网络：

```bash
PLUGIN_ID=$(docker ps --filter label=com.docker.compose.service=plugin_daemon -q | head -n 1)
docker inspect "$PLUGIN_ID" --format '{{json .NetworkSettings.Networks}}'
```

两者必须至少共享一个网络。Provider 地址必须是：

```text
http://skill-directory:8080
```

不能使用 `localhost`，因为插件运行环境中的 localhost 不是宿主机服务。

## 6. Provider 报 401

获取服务 Key：

```bash
./deploy.sh show-key
```

检查是否：

- 多了引号；
- 复制了前后空格；
- 填成了其他工具的 Admin/Read-only Key；
- 修改 `.env` 后没有重建容器；
- Provider 仍保存旧 Key。

## 7. Custom Tool 被 SSRF 拦截

这不是 Provider Key 问题。见 [OpenAPI 备用方案](07-openapi-fallback.zh-CN.md)。优先改用原生插件。

## 8. `sufficient_context=false`

先测试固定 Skill：

```text
query = 用户原问题
skill = 精确 Skill name
```

如果固定 Skill 能命中，说明自动路由元数据不够清晰。改进：

- `description` 写入用户常用表达；
- `tags` 加入中文关键词和英文缩写；
- 引用文件名使用主题词；
- 将过大的综合 Skill 拆分；
- 固定分支直接传 Skill 名。

如果固定 Skill 也不能命中，确认引用文本确实包含相关内容且是 UTF-8。

## 9. 上下文有 Skill 说明但没有引用内容

可能原因：

- `max_sources` 太小，`SKILL.md` 已占用名额；
- `max_chars` 太小；
- 用户问题与引用文本缺少共同关键词；
- 相关内容在不支持的二进制文件中。

尝试：

```text
max_chars = 24000
max_sources = 12
```

同时把 PDF/Office 内容转换为 Markdown 引用。

## 10. Agent 十分钟后超时

查看 Agent 调用轨迹。若存在多次重复 list/search/read：

1. 改用快速工作流 `get_skill_context`。
2. 已知 Skill 时在提示词中固定名称。
3. 降低 Agent 最大迭代次数。
4. 只挂载当前任务需要的工具。
5. 不同时挂载 `get_skill_context` 和五个目录浏览工具。
6. 把业务动作拆成明确的 Workflow 节点。

## 11. `read_skill_file` 报 415

该接口只返回 UTF-8 文本扩展名。图片、PDF、Office 和脚本不会返回。先将文档转换为 `.md`、`.txt`、`.csv`、`.json`、`.yaml`、`.xml` 等支持格式。

## 12. 修改 Skill 后仍显示旧内容

服务不缓存扫描结果，通常无需重启。检查：

```bash
docker exec dify-skill-directory ls -la /skills
docker inspect dify-skill-directory --format '{{json .Mounts}}'
```

如果宿主机换了目录但 `.env` 没更新，修改后执行：

```bash
./deploy.sh up
```

## 13. 收集最小诊断信息

发给维护人员前先删除 Key 和业务内容，只提供：

```bash
docker version
docker compose version
docker ps --filter name=dify-skill-directory
docker inspect dify-skill-directory --format '{{json .State.Health}}'
docker inspect dify-skill-directory --format '{{json .NetworkSettings.Networks}}'
./deploy.sh verify
```

不要发送 `.env`、真实 Skill 文本、员工名单或 API Key。
