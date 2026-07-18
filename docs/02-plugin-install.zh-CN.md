# 02. 安装和配置 Dify 原生插件

## 1. 为什么优先用原生插件

原生插件的优势：

- 输出变量在 Workflow 中可以直接选择；
- Provider Key 使用秘密输入框保存；
- 不需要手写 OpenAPI；
- 通常不走 Custom Tool 的 SSRF-proxy URL 校验链路；
- Agent 能直接挂载六个细粒度工具。

## 2. 下载插件包

在 GitHub Releases 下载：

```text
dify-skill-directory-0.1.0.difypkg
SHA256SUMS
```

Linux 校验：

```bash
sha256sum -c SHA256SUMS
```

macOS 校验：

```bash
shasum -a 256 -c SHA256SUMS
```

## 3. 在 Dify 中安装

1. 登录具有插件管理权限的 Dify Workspace。
2. 点击页面右上角 **插件**。
3. 点击 **安装插件**。
4. 选择 **通过本地文件**。
5. 上传 `.difypkg`。
6. 核对插件只请求 Tool 权限，然后确认安装。

Dify 官方说明见 [Package as Local File and Share](https://docs.dify.ai/en/develop-plugin/publishing/marketplace-listing/release-by-file)。

## 4. 未签名包被拒绝

自托管 Dify 默认可能启用第三方插件签名校验。正确处理顺序：

1. 查看仓库源码与 Release 校验值。
2. 由管理员决定使用可信签名流程。
3. 只有在内网测试环境且理解风险时，才调整 Dify 的插件校验设置。

不要为了安装一个包直接关闭整套安全机制，也不要安装来源不明的 `.difypkg`。

## 5. 配置 Provider

先在服务器获取 Key：

```bash
cd /path/to/dify-skill-directory
./deploy.sh show-key
```

打开插件 Provider 配置，填写：

| 字段 | 值 |
| --- | --- |
| Base URL | `http://skill-directory:8080` |
| API key | `./deploy.sh show-key` 的完整输出 |

Base URL 不要填写：

- Markdown 链接；
- 带引号的字符串；
- 宿主机 `localhost`；
- Dify 浏览器页面地址；
- 末尾的具体接口路径。

保存时 Provider 会请求 `/v1/health` 验证连接。

## 6. 第一次测试

进入 Dify 工具测试页面，选择 `list_skills`，它没有输入参数。

正确结果至少包含：

```json
{
  "ok": true,
  "count": 1,
  "skills": [
    {
      "name": "incident-response",
      "skill_type": "knowledge"
    }
  ]
}
```

然后测试 `get_skill_context`：

| 参数 | 测试值 |
| --- | --- |
| query | `服务出现告警后先检查什么` |
| skill | 留空 |
| max_chars | `16000` |
| max_sources | `8` |
| max_skills | `2` |

重点检查输出：

```text
sufficient_context = true
retrieval_model_calls = 0
context 不为空
sources_json 包含文件路径
```

## 7. 六个工具输出

| 工具 | 主要输出变量 |
| --- | --- |
| `get_skill_context` | `context`, `sufficient_context`, `selected_skills_json`, `sources_json` |
| `list_skills` | `skills_json`, `skill_count` |
| `open_skill` | `instructions`, `skill_type` |
| `list_skill_files` | `files_json`, `count`, `total_matching`, `truncated` |
| `search_skills` | `matches_json`, `match_count` |
| `read_skill_file` | `content`, `path` |

Dify 工具还会提供默认的 `text` 和 `json` 输出。正式 Workflow 优先选择上表中的自定义变量，避免从大 JSON 中再写解析代码。

## 8. 从源码重新打包

安装 Dify CLI 后：

```bash
dify version
./scripts/package-plugin.sh
```

指定 CLI 路径：

```bash
DIFY_PLUGIN_CLI=/path/to/dify ./scripts/package-plugin.sh
```

产物位于 `dist/`。插件开发和打包格式以 [Dify Tool Plugin 文档](https://docs.dify.ai/en/develop-plugin/dev-guides-and-walkthroughs/tool-plugin)为准。
