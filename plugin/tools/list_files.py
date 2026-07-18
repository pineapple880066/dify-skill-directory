from __future__ import annotations

import json
from collections.abc import Generator
from typing import Any

from client import SkillDirectoryClient
from dify_plugin import Tool
from dify_plugin.entities.tool import ToolInvokeMessage


class ListFilesTool(Tool):
    def _invoke(
        self, tool_parameters: dict[str, Any]
    ) -> Generator[ToolInvokeMessage, None, None]:
        skill = str(tool_parameters.get("skill") or "").strip()
        if not skill:
            raise ValueError("skill is required")
        prefix = str(tool_parameters.get("prefix") or "").strip()
        payload = SkillDirectoryClient(self.runtime.credentials).post(
            "/v1/files", {"skill": skill, "prefix": prefix}
        )
        files = payload.get("files") or []
        files_json = json.dumps(files, ensure_ascii=False)

        yield self.create_variable_message("files_json", files_json)
        yield self.create_variable_message("count", int(payload.get("count") or 0))
        yield self.create_variable_message(
            "total_matching", int(payload.get("total_matching") or 0)
        )
        yield self.create_variable_message("truncated", bool(payload.get("truncated")))
        yield self.create_json_message(payload)
        yield self.create_text_message(files_json)
