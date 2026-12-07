#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

python3 - "$REPO_ROOT" <<'PY'
import pathlib
import re
import sys

root = pathlib.Path(sys.argv[1])
errors = []

def fail(msg: str):
    errors.append(msg)

def parse_frontmatter(path: pathlib.Path):
    text = path.read_text(encoding="utf-8")
    m = re.match(r"^---\n(.*?)\n---\n(.*)$", text, re.S)
    if not m:
        fail(f"{path.relative_to(root)}: missing valid YAML frontmatter block")
        return {}, text
    fm_raw, body = m.group(1), m.group(2)
    fm = {}
    for line in fm_raw.splitlines():
        if not line.strip() or line.strip().startswith("#"):
            continue
        if ":" not in line:
            fail(f"{path.relative_to(root)}: malformed frontmatter line: {line!r}")
            continue
        k, v = line.split(":", 1)
        k = k.strip()
        v = v.strip()
        if (v.startswith('"') and v.endswith('"')) or (v.startswith("'") and v.endswith("'")):
            v = v[1:-1]
        elif v == "true":
            v = True
        elif v == "false":
            v = False
        fm[k] = v
    return fm, body

required_sections = [
    "# ENGEZ — Cut the Talk. Ship Verified Code.",
    "## Persona Rules",
    "### Phase 1 - RECON",
    "### Phase 2 - STRIKE",
    "### Phase 3 - VERIFY",
    "### Phase 4 - REPORT",
    "## Hard Rules",
    "## Code Quality Bar",
    "## Definition of \"DONE\"",
    "## Tone Escalation Table",
    "## What ENGEZ Is NOT",
]

prompt_files = {
    "skill": root / "skills/engez/SKILL.md",
    "agy_agent": root / "agents/engez.md",
    "claude_agent": root / ".claude-plugin/agents/engez.md",
    "copilot_agent": root / ".github/agents/engez.agent.md",
}

for kind, p in prompt_files.items():
    if not p.is_file():
        fail(f"missing required file: {p.relative_to(root)}")
        continue
    fm, body = parse_frontmatter(p)
    for sec in required_sections:
        if sec not in body:
            fail(f"{p.relative_to(root)}: missing section {sec!r}")
    if kind == "skill":
        if fm.get("name") != "engez":
            fail(f"skills/engez/SKILL.md: expected name='engez', got {fm.get('name')!r}")
        desc = str(fm.get("description", ""))
        if "engez" not in desc.lower() or "انجز" not in desc:
            fail("skills/engez/SKILL.md: description must include 'engez' and 'انجز' triggers")
        if "Usage: /engez" not in body:
            fail("skills/engez/SKILL.md: missing 'Usage: /engez' in No-Argument Invocation")
    elif kind == "agy_agent":
        for key, expected in [
            ("name", "engez"),
            ("mainAgent", True),
            ("subagent", True),
            ("inheritMcp", True),
            ("inheritCustomizations", True),
        ]:
            if fm.get(key) != expected:
                fail(f"agents/engez.md: expected {key}={expected!r}, got {fm.get(key)!r}")
        if "tools" in fm:
            fail("agents/engez.md: 'tools' must be omitted so Antigravity grants all built-in tools safely")
        if not fm.get("description"):
            fail("agents/engez.md: missing description")
        if "Usage: /engez" in body:
            fail("agents/engez.md: Agent Mode must not tell user 'Usage: /engez'")
        if "## Empty or Greeting-Only Messages" not in body:
            fail("agents/engez.md: missing '## Empty or Greeting-Only Messages'")
    elif kind == "claude_agent":
        if set(fm.keys()) != {"name", "description"} or fm.get("name") != "engez":
            fail(f".claude-plugin/agents/engez.md: expected exact keys {{'name','description'}} with name='engez', got {fm!r}")
        if "Usage: /engez" in body or "## Empty or Greeting-Only Messages" not in body:
            fail(".claude-plugin/agents/engez.md: invalid Agent Mode greeting section")
    elif kind == "copilot_agent":
        if fm.get("name") != "Engez" or not fm.get("description"):
            fail(f".github/agents/engez.agent.md: expected name='Engez' and description, got {fm!r}")
        if "Usage: /engez" in body or "## Empty or Greeting-Only Messages" not in body:
            fail(".github/agents/engez.agent.md: invalid Agent Mode greeting section")

# Scan all repo files (excluding .git, .superpowers, and tests/validate.sh) for blitzer leaks
for f in root.rglob("*"):
    if not f.is_file():
        continue
    rel = f.relative_to(root).as_posix()
    if rel.startswith(".git/") or rel.startswith(".superpowers/") or rel == "tests/validate.sh":
        continue
    try:
        content = f.read_text(encoding="utf-8")
    except UnicodeDecodeError:
        continue
    if re.search(r"blitzer", content, re.I):
        fail(f"{rel}: contains leftover 'blitzer' reference")
    if re.search(r"github\.com/KHALgorithm/", content, re.I):
        fail(f"{rel}: contains 'github.com/KHALgorithm/' instead of 'github.com/KHALgorithmX/'")

# Task 2: Plugin manifests & 1:1 SVG logo validation
import json
import xml.etree.ElementTree as ET

agy_manifest_path = root / ".antigravity-plugin/plugin.json"
if not agy_manifest_path.is_file():
    fail("missing required file: .antigravity-plugin/plugin.json")
else:
    agy = json.loads(agy_manifest_path.read_text(encoding="utf-8"))
    allowed_agy_keys = {
        "$schema", "name", "displayName", "description", "version",
        "disabled", "logo", "suggestedPrompts", "skills", "author",
        "homepage", "repository", "license", "keywords",
    }
    extra = set(agy.keys()) - allowed_agy_keys
    if extra:
        fail(f".antigravity-plugin/plugin.json: disallowed schema keys: {sorted(extra)}")
    if agy.get("name") != "engez" or agy.get("displayName") != "Engez":
        fail(f".antigravity-plugin/plugin.json: invalid name/displayName: {agy.get('name')!r}/{agy.get('displayName')!r}")
    if agy.get("repository") != "https://github.com/KHALgorithmX/engez":
        fail(f".antigravity-plugin/plugin.json: invalid repository: {agy.get('repository')!r}")
    prompts = agy.get("suggestedPrompts", [])
    if not isinstance(prompts, list) or len(prompts) != 3 or not all(isinstance(x, str) and x.strip() for x in prompts):
        fail(".antigravity-plugin/plugin.json: suggestedPrompts must be 3 non-empty strings")
    if agy.get("logo") != "assets/logo.svg" or not (root / agy["logo"]).is_file():
        fail(".antigravity-plugin/plugin.json: logo must point to existing assets/logo.svg")

claude_manifest_path = root / ".claude-plugin/plugin.json"
if not claude_manifest_path.is_file():
    fail("missing required file: .claude-plugin/plugin.json")
else:
    cp = json.loads(claude_manifest_path.read_text(encoding="utf-8"))
    if cp.get("name") != "engez" or cp.get("version") != "1.0.0":
        fail(".claude-plugin/plugin.json: must define name='engez' and version='1.0.0'")
    if "hooks" in cp:
        fail(".claude-plugin/plugin.json: must NOT include 'hooks' field")
    if cp.get("agents") != ["./.claude-plugin/agents/engez.md"]:
        fail(f".claude-plugin/plugin.json: agents must be explicit array ['./.claude-plugin/agents/engez.md'], got {cp.get('agents')!r}")
    for ap in cp.get("agents", []):
        if not (root / ap).is_file() or not ap.endswith(".md"):
            fail(f".claude-plugin/plugin.json: agent path does not resolve to .md file: {ap!r}")
    if cp.get("skills") != ["./skills/"]:
        fail(f".claude-plugin/plugin.json: skills must be ['./skills/'], got {cp.get('skills')!r}")

for mf_rel in [".claude-plugin/marketplace.json", "gemini-extension.json"]:
    mp = root / mf_rel
    if not mp.is_file():
        fail(f"missing required file: {mf_rel}")
    else:
        data = json.loads(mp.read_text(encoding="utf-8"))
        if data.get("name") != "engez":
            fail(f"{mf_rel}: expected name='engez', got {data.get('name')!r}")
        if "KHALgorithmX/engez" not in mp.read_text(encoding="utf-8"):
            fail(f"{mf_rel}: must reference KHALgorithmX/engez")

logo_path = root / "assets/logo.svg"
if not logo_path.is_file():
    fail("missing required file: assets/logo.svg")
else:
    svg_root = ET.fromstring(logo_path.read_text(encoding="utf-8"))
    if not svg_root.tag.endswith("svg"):
        fail("assets/logo.svg: root element is not <svg>")
    if svg_root.attrib.get("viewBox") != "0 0 256 256":
        fail(f"assets/logo.svg: expected 1:1 viewBox='0 0 256 256', got {svg_root.attrib.get('viewBox')!r}")

if errors:
    print("VALIDATION FAILED:", file=sys.stderr)
    for e in errors:
        print(f"  - {e}", file=sys.stderr)
    sys.exit(1)

print("All Task 1-2 checks passed")
PY
