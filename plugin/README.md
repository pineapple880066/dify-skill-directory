# Skill Directory Dify Plugin

This provider connects Dify to the self-hosted Skill Directory service.

Use `get_skill_context` in a normal Workflow. It selects relevant Skills and returns prompt-ready, source-labelled context in one deterministic call with no additional model invocation.

Use `list_skills`, `open_skill`, `list_skill_files`, `search_skills`, and `read_skill_file` when an Agent needs to inspect a Skill directory step by step. This mode is more flexible but usually slower because the Agent may perform several model/tool turns.

Configure the Provider with:

- Base URL: `http://skill-directory:8080`
- API key: the same value as `SKILL_DIRECTORY_API_KEY` in the service `.env`

The plugin and service only read bounded UTF-8 text. They never execute scripts or business actions from a Skill package.
