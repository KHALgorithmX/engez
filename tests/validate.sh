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

if errors:
    print("VALIDATION FAILED:", file=sys.stderr)
    for e in errors:
        print(f"  - {e}", file=sys.stderr)
    sys.exit(1)

print("All Task 1 checks passed")
PY
