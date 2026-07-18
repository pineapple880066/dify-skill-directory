# Dify Skill Directory

[简体中文](README.zh-CN.md)

Use local `SKILL.md` packages in self-hosted Dify without forcing every request through a vector database or a long Agent loop.

This repository contains:

- a read-only FastAPI service for directories and ZIP packages containing `SKILL.md`;
- a native Dify Tool plugin with six tools;
- OpenAPI schemas for Dify Custom Tools;
- deterministic single-call context retrieval for low-latency Workflows;
- step-by-step Chinese documentation for deployment, Workflow wiring, Agent mode, permissions, and troubleshooting.

## Two integration modes

| Mode | Dify setup | Model/tool turns | Best for |
| --- | --- | ---: | --- |
| Fast Workflow | `get_skill_context` -> IF/ELSE -> LLM | one tool call, one LLM call | production Q&A and slow/queued models |
| Agent directory browsing | Agent mounts list/open/files/search/read | variable, usually several | exploratory tasks where the model must navigate the directory |

The service differentiates `knowledge`, `workflow`, and `hybrid` Skills. It never executes scripts or business actions from a Skill package. Workflow permission checks and business tools remain explicit Dify nodes.

## Quick start

```bash
git clone https://github.com/pineapple880066/dify-skill-directory.git
cd dify-skill-directory
chmod +x deploy.sh scripts/*.sh
./deploy.sh init
./deploy.sh up
./deploy.sh verify
```

Download `dify-skill-directory-0.1.0.difypkg` from the latest Release, install it from Dify's Plugins page, then configure:

- Base URL: `http://skill-directory:8080`
- API key: output of `./deploy.sh show-key`

The complete UI walkthrough is in [README.zh-CN.md](README.zh-CN.md) and [docs/](docs/).

## Project layout

| Path | Purpose |
| --- | --- |
| `service/` | read-only Skill scanner, retrieval, and HTTP API |
| `plugin/` | native Dify Tool plugin |
| `openapi/` | full and fast-path Custom Tool schemas |
| `examples/skills/` | fictional test Skills |
| `docs/` | detailed Dify integration guides |

## Security boundary

Keep the service on Dify's private Docker network, mount Skill content read-only, and run authorization before reading protected content or invoking business actions. See [SECURITY.md](SECURITY.md).

Original code is licensed under Apache-2.0. Dify and the Dify Plugin SDK retain their upstream licenses and trademarks.
