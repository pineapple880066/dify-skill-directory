# 07. OpenAPI Custom Tool 备用方案

只有无法安装原生插件时才使用这一方案。Custom Tool 的请求通常经过 Dify SSRF 防护，私有地址配置比原生插件更复杂。

## 1. 选择 Schema

### 快速版

```text
openapi/dify-skill-context-fast.yaml
```

只包含 `/v1/context`，适合普通 Workflow。

### 完整版

```text
openapi/dify-skill-directory-tool.yaml
```

包含 health、list、open、files、read、search、context。

## 2. 导入

1. 打开 Dify **工具**。
2. 进入 **自定义工具**。
3. 点击创建或导入 OpenAPI Schema。
4. 直接上传 YAML 文件，避免从终端复制导致缩进或引号损坏。
5. 鉴权选择 API Key。
6. 位置选择 Header。
7. Header 名称填写 `X-API-Key`。
8. 值填写服务器 `./deploy.sh show-key` 的输出。

Schema 的服务器地址已经是：

```text
http://skill-directory:8080
```

## 3. 测试顺序

完整 Schema：

```text
skill_health -> skill_list -> skill_get_context
```

快速 Schema：

```text
skill_get_context
```

## 4. SSRF protection 拦截

典型错误：

```text
Access to 'http://skill-directory:8080/...' was blocked by SSRF protection.
```

这说明网络地址被 Dify 的安全代理拒绝，不是 API Key 错误。

优先解决方案：安装本仓库原生插件。

必须使用 Custom Tool 时：

1. 确认 `skill-directory` 与 Dify `ssrf_proxy` 能通过共享网络解析。
2. 按你当前 Dify 版本支持的方式，把 `skill-directory` 加入私有域名 allowlist。
3. 新版 Dify 提供 `SSRF_PROXY_ALLOW_PRIVATE_DOMAINS` 时，可将值设置为 `skill-directory`。
4. 重新创建 `ssrf_proxy`，仅 restart 通常不会应用 Compose 环境变化。
5. 检查运行中容器实际配置，不要只看宿主机 `.env`。

检查运行变量：

```bash
PROXY_ID=$(docker ps --filter label=com.docker.compose.service=ssrf_proxy -q | head -n 1)
docker inspect "$PROXY_ID" --format '{{range .Config.Env}}{{println .}}{{end}}' | \
  grep '^SSRF_PROXY_ALLOW_PRIVATE_DOMAINS='
```

检查 DNS：

```bash
docker exec "$PROXY_ID" getent hosts skill-directory
```

通过代理验证：

```bash
API_ID=$(docker ps --filter label=com.docker.compose.service=api -q | head -n 1)
docker exec "$API_ID" sh -c '
curl -sS --max-time 10 --noproxy "" \
  -x "$SSRF_PROXY_HTTP_URL" \
  -H "X-API-Key: REPLACE_WITH_KEY" \
  http://skill-directory:8080/v1/health
'
```

不要通过完全禁用 SSRF proxy 来解决，这会扩大所有 HTTP/Custom Tool 请求的攻击面。

## 5. 不同 Dify 版本

Dify 的 Compose 文件、Squid 模板和 allowlist 变量会变化。若环境变量没有进入运行容器：

1. 用 `docker inspect` 找到 Dify 的 `com.docker.compose.project.working_dir`。
2. 让 Dify 管理员修改实际部署使用的 Compose/环境文件。
3. 执行当前版本官方建议的 `docker compose up -d --force-recreate ssrf_proxy`。
4. 再用代理请求验证 200。

不要直接套用其他版本的 Squid 文件覆盖当前配置。

## 6. 工作流变量

Custom Tool 输出结构可能主要出现在默认 `json` 中。若 UI 没有显示独立的 `context` 变量，可增加代码节点：

```python
def main(payload: dict) -> dict:
    return {
        "context": payload.get("context", ""),
        "sufficient_context": bool(payload.get("sufficient_context")),
    }
```

原生插件已经定义自定义输出变量，因此通常不需要这一步。
