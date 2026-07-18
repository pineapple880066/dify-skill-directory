from __future__ import annotations

import re
from pathlib import Path

import yaml
from openapi_spec_validator import validate

ROOT = Path(__file__).resolve().parents[1]
MARKDOWN_LINK = re.compile(r"\[[^\]]+\]\(([^)]+)\)")


def load_yaml(path: Path) -> dict:
    with path.open(encoding="utf-8") as handle:
        value = yaml.safe_load(handle)
    assert isinstance(value, dict), path
    return value


def test_openapi_documents_are_valid_and_have_unique_operation_ids() -> None:
    for path in sorted((ROOT / "openapi").glob("*.yaml")):
        document = load_yaml(path)
        validate(document)
        operation_ids: list[str] = []
        for path_item in document.get("paths", {}).values():
            for method in ("get", "post", "put", "patch", "delete"):
                operation = path_item.get(method)
                if operation:
                    operation_ids.append(operation["operationId"])
        assert operation_ids
        assert len(operation_ids) == len(set(operation_ids)), path


def test_plugin_manifest_references_six_existing_tools() -> None:
    plugin_dir = ROOT / "plugin"
    manifest = load_yaml(plugin_dir / "manifest.yaml")
    assert manifest["type"] == "plugin"
    assert manifest["verified"] is False
    assert manifest["repo"] == "https://github.com/pineapple880066/dify-skill-directory"
    assert (plugin_dir / "_assets" / manifest["icon"]).is_file()

    provider = load_yaml(plugin_dir / manifest["plugins"]["tools"][0])
    assert (plugin_dir / provider["extra"]["python"]["source"]).is_file()
    tool_names = set()
    for tool_path in provider["tools"]:
        tool = load_yaml(plugin_dir / tool_path)
        tool_names.add(tool["identity"]["name"])
        assert (plugin_dir / tool["extra"]["python"]["source"]).is_file()
    assert tool_names == {
        "get_skill_context",
        "list_skills",
        "open_skill",
        "list_skill_files",
        "search_skills",
        "read_skill_file",
    }


def test_local_artifacts_are_ignored() -> None:
    ignore_rules = (ROOT / ".gitignore").read_text(encoding="utf-8").splitlines()
    for required in (".env", ".DS_Store", "__pycache__/", "*.py[cod]", "dist/"):
        assert required in ignore_rules


def test_relative_markdown_links_exist() -> None:
    for markdown in ROOT.rglob("*.md"):
        for target in MARKDOWN_LINK.findall(markdown.read_text(encoding="utf-8")):
            if target.startswith(("#", "http://", "https://", "mailto:")):
                continue
            relative = target.split("#", 1)[0]
            assert (markdown.parent / relative).exists(), (markdown, target)
