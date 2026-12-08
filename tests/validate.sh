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
    "## Code Quality & Performance Bar",
    "## Rationalization Red Flags",
    "## Definition of \"DONE\"",
    "## Tone Escalation Table",
    "## What ENGEZ Is NOT",
]

required_v11_tokens = [
    "1%",
    "npx skills find",
    "npx skills add",
    "-g -y",
    "1,000",
    "100 GitHub stars",
    "gh api repos/",
    "command -v npx",
    "firecrawl",
    "search_web",
    "WebSearch",
    "N+1",
    "AbortSignal",
    "BEFORE -> AFTER",
    "recon-stack.sh",
    "Blast-Radius",
    "Root-Cause",
    "Targeted-First Test Loop",
    "Parallel Worker Fan-Out",
    "5-Point Diff Invariant Audit",
    "engez-verifier",
]

prompt_files = {
    "skill": root / "skills/engez/SKILL.md",
    "agy_agent": root / "agents/engez.md",
    "claude_agent": root / ".claude-plugin/agents/engez.md",
    "copilot_agent": root / ".github/agents/engez.agent.md",
    "opencode_agent": root / ".opencode/agents/engez.md",
}

for kind, p in prompt_files.items():
    if not p.is_file():
        fail(f"missing required file: {p.relative_to(root)}")
        continue
    fm, body = parse_frontmatter(p)
    for sec in required_sections:
        if sec not in body:
            fail(f"{p.relative_to(root)}: missing section {sec!r}")
    for tok in required_v11_tokens:
        if tok not in body:
            fail(f"{p.relative_to(root)}: missing v1.1 capability token {tok!r}")
    if kind == "skill":
        if fm.get("name") != "engez":
            fail(f"skills/engez/SKILL.md: expected name='engez', got {fm.get('name')!r}")
        desc = str(fm.get("description", ""))
        if not desc.startswith("Use when"):
            fail("skills/engez/SKILL.md: SDO description must start with 'Use when'")
        if len(desc) >= 500:
            fail(f"skills/engez/SKILL.md: SDO description must be < 500 chars, got {len(desc)}")
        if any(spoiler in desc for spoiler in ("Phase 1", "Phase 2", "Phase 3", "Phase 4", "RECON", "STRIKE", "VERIFY", "REPORT")):
            fail("skills/engez/SKILL.md: SDO description must not summarize workflow phases")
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
        expected_tools = "[read_file, edit_file, write_file, run_command, manage_task, search_web, invoke_subagent, manage_subagents, ask_question, update_focus, update_steps, schedule]"
        if fm.get("tools") != expected_tools:
            fail(f"agents/engez.md: 'tools' must explicitly declare full built-in toolset {expected_tools!r}, got {fm.get('tools')!r}")
        if not fm.get("description"):
            fail("agents/engez.md: missing description")
        if "Usage: /engez" in body:
            fail("agents/engez.md: Agent Mode must not tell user 'Usage: /engez'")
        if "## Empty or Greeting-Only Messages" not in body:
            fail("agents/engez.md: missing '## Empty or Greeting-Only Messages'")
    elif kind == "claude_agent":
        if set(fm.keys()) != {"name", "description"} or fm.get("name") != "engez":
            fail(f".claude-plugin/agents/engez.md: expected exact keys {{'name','description'}} with name='engez', got {fm!r}")
        if "engez:engez" not in str(fm.get("description", "")):
            fail(".claude-plugin/agents/engez.md: description must document plugin-namespaced 'engez:engez' usage")
        if "Usage: /engez" in body or "## Empty or Greeting-Only Messages" not in body:
            fail(".claude-plugin/agents/engez.md: invalid Agent Mode greeting section")
    elif kind == "copilot_agent":
        if fm.get("name") != "Engez" or not fm.get("description"):
            fail(f".github/agents/engez.agent.md: expected name='Engez' and description, got {fm!r}")
        if "Usage: /engez" in body or "## Empty or Greeting-Only Messages" not in body:
            fail(".github/agents/engez.agent.md: invalid Agent Mode greeting section")
    elif kind == "opencode_agent":
        if fm.get("mode") != "all" or not fm.get("description"):
            fail(f".opencode/agents/engez.md: expected mode='all' and description, got {fm!r}")
        if "Usage: /engez" in body or "## Empty or Greeting-Only Messages" not in body:
            fail(".opencode/agents/engez.md: invalid Agent Mode greeting section")

# Verify Codex TOML agent and shared-protocol parity across all prompt targets
import tomllib

codex_toml_path = root / ".codex/agents/engez.toml"
codex_instr = ""
if not codex_toml_path.is_file():
    fail("missing required file: .codex/agents/engez.toml")
else:
    codex_data = tomllib.loads(codex_toml_path.read_text(encoding="utf-8"))
    if codex_data.get("name") != "engez" or not codex_data.get("description"):
        fail(".codex/agents/engez.toml: must declare top-level name='engez' and description for standalone Codex discovery")
    if codex_data.get("sandbox_mode") != "workspace-write":
        fail(f".codex/agents/engez.toml: expected sandbox_mode='workspace-write', got {codex_data.get('sandbox_mode')!r}")
    codex_instr = codex_data.get("developer_instructions", "")
    for sec in required_sections:
        if sec not in codex_instr:
            fail(f".codex/agents/engez.toml: missing section {sec!r}")
    for tok in required_v11_tokens:
        if tok not in codex_instr:
            fail(f".codex/agents/engez.toml: missing v1.1 token {tok!r}")

if all(p.is_file() for p in prompt_files.values()) and codex_toml_path.is_file():
    def extract_protocol_tail(txt: str) -> str:
        idx = txt.find("## Execution Protocol")
        return txt[idx:].strip() if idx != -1 else ""
    ref_tail = extract_protocol_tail(prompt_files["skill"].read_text(encoding="utf-8"))
    for kind, p in prompt_files.items():
        if extract_protocol_tail(p.read_text(encoding="utf-8")) != ref_tail:
            fail(f"{p.relative_to(root)}: protocol body drifted from skills/engez/SKILL.md")
    if extract_protocol_tail(codex_instr) != ref_tail:
        fail(".codex/agents/engez.toml: developer_instructions protocol body drifted from skills/engez/SKILL.md")

# Task v2.0-2: Validate engez-verifier adversarial read-only subagent across all 4 agent harnesses
verifier_agy = root / "agents/engez-verifier.md"
if not verifier_agy.is_file():
    fail("missing required file: agents/engez-verifier.md")
else:
    vfm, vbody = parse_frontmatter(verifier_agy)
    if vfm.get("name") != "engez-verifier" or vfm.get("mainAgent") is not False or vfm.get("subagent") is not True:
        fail(f"agents/engez-verifier.md: invalid frontmatter {vfm!r}")
    if vfm.get("tools") != "[read_file, run_command, search_web]":
        fail(f"agents/engez-verifier.md: expected read/verify tools '[read_file, run_command, search_web]', got {vfm.get('tools')!r}")
    if "5-Point" not in vbody or "READ-ONLY" not in vbody:
        fail("agents/engez-verifier.md: body must enforce READ-ONLY 5-Point adversarial diff audit")

verifier_claude = root / ".claude-plugin/agents/engez-verifier.md"
vbody_ref = ""
if verifier_agy.is_file():
    _, vbody_ref = parse_frontmatter(verifier_agy)

if not verifier_claude.is_file():
    fail("missing required file: .claude-plugin/agents/engez-verifier.md")
else:
    vcfm, vcbody = parse_frontmatter(verifier_claude)
    if vcfm.get("name") != "engez-verifier" or not vcfm.get("description") or vcfm.get("tools") != '["Read", "Grep", "Glob", "Bash"]':
        fail(f".claude-plugin/agents/engez-verifier.md: invalid frontmatter {vcfm!r}")
    if vcbody.strip() != vbody_ref.strip():
        fail(".claude-plugin/agents/engez-verifier.md: body drifted from agents/engez-verifier.md")

verifier_oc = root / ".opencode/agents/engez-verifier.md"
if not verifier_oc.is_file():
    fail("missing required file: .opencode/agents/engez-verifier.md")
else:
    vofm, vobody = parse_frontmatter(verifier_oc)
    if vofm.get("mode") != "subagent" or not vofm.get("description") or "write: false" not in str(vofm.get("tools", "")) or "edit: false" not in str(vofm.get("tools", "")):
        fail(f".opencode/agents/engez-verifier.md: expected mode='subagent', description, and read-only tools (write: false, edit: false), got {vofm!r}")
    if vobody.strip() != vbody_ref.strip():
        fail(".opencode/agents/engez-verifier.md: body drifted from agents/engez-verifier.md")

verifier_cx = root / ".codex/agents/engez-verifier.toml"
if not verifier_cx.is_file():
    fail("missing required file: .codex/agents/engez-verifier.toml")
else:
    vcx = tomllib.loads(verifier_cx.read_text(encoding="utf-8"))
    if vcx.get("name") != "engez-verifier" or not vcx.get("description"):
        fail(".codex/agents/engez-verifier.toml: must declare top-level name='engez-verifier' and description")
    if vcx.get("sandbox_mode") != "read-only" or vcx.get("developer_instructions", "").strip() != vbody_ref.strip():
        fail(".codex/agents/engez-verifier.toml: expected sandbox_mode='read-only' and exact verifier body parity")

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
    if re.search(r"\bKHALgorithm\b(?!X)", content, re.I):
        fail(f"{rel}: contains bare 'KHALgorithm' instead of 'KHALgorithmX'")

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
    if agy.get("name") != "engez" or agy.get("displayName") != "Engez" or agy.get("version") != "2.0.0":
        fail(f".antigravity-plugin/plugin.json: expected name='engez', displayName='Engez', version='2.0.0', got {agy!r}")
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
    if cp.get("name") != "engez" or cp.get("version") != "2.0.0":
        fail(".claude-plugin/plugin.json: must define name='engez' and version='2.0.0'")
    if "hooks" in cp:
        fail(".claude-plugin/plugin.json: must NOT include 'hooks' field")
    expected_claude_agents = ["./.claude-plugin/agents/engez.md", "./.claude-plugin/agents/engez-verifier.md"]
    if cp.get("agents") != expected_claude_agents:
        fail(f".claude-plugin/plugin.json: agents must be explicit array {expected_claude_agents!r}, got {cp.get('agents')!r}")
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
        if mf_rel == "gemini-extension.json" and data.get("version") != "2.0.0":
            fail(f"gemini-extension.json: expected version='2.0.0', got {data.get('version')!r}")
        if mf_rel == ".claude-plugin/marketplace.json":
            plugins_arr = data.get("plugins", [])
            if not plugins_arr or plugins_arr[0].get("version") != "2.0.0":
                fail(".claude-plugin/marketplace.json: expected plugins[0].version == '2.0.0'")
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

# Task 3: POSIX installer (idempotent + isolated HOME), LICENSE, and README.md validation
import subprocess
import tempfile

installer = root / "scripts/install.sh"
if not installer.is_file():
    fail("missing required file: scripts/install.sh")
else:
    if not (installer.stat().st_mode & 0o111):
        fail("scripts/install.sh: must be executable (chmod +x)")
    # Test 1: Full install + second idempotent run in isolated HOME
    with tempfile.TemporaryDirectory() as tmp_home:
        th = pathlib.Path(tmp_home)
        for run_idx in (1, 2):
            res = subprocess.run(
                ["bash", str(installer)],
                env={"HOME": tmp_home, "PATH": "/usr/bin:/bin"},
                capture_output=True,
                text=True,
            )
            if res.returncode != 0:
                fail(f"scripts/install.sh run {run_idx} failed (rc={res.returncode}): {res.stderr}")
        expected_pairs = [
            (".gemini/config/plugins/engez/plugin.json", ".antigravity-plugin/plugin.json"),
            (".gemini/config/plugins/engez/agents/engez.md", "agents/engez.md"),
            (".gemini/config/plugins/engez/agents/engez-verifier.md", "agents/engez-verifier.md"),
            (".gemini/config/plugins/engez/skills/engez/SKILL.md", "skills/engez/SKILL.md"),
            (".gemini/config/plugins/engez/skills/engez/scripts/recon-stack.sh", "skills/engez/scripts/recon-stack.sh"),
            (".gemini/config/plugins/engez/assets/logo.svg", "assets/logo.svg"),
            (".claude/agents/engez.md", ".claude-plugin/agents/engez.md"),
            (".claude/agents/engez-verifier.md", ".claude-plugin/agents/engez-verifier.md"),
            (".claude/skills/engez/SKILL.md", "skills/engez/SKILL.md"),
            (".claude/skills/engez/scripts/recon-stack.sh", "skills/engez/scripts/recon-stack.sh"),
            (".codex/skills/engez/SKILL.md", "skills/engez/SKILL.md"),
            (".codex/skills/engez/scripts/recon-stack.sh", "skills/engez/scripts/recon-stack.sh"),
            (".codex/agents/engez.toml", ".codex/agents/engez.toml"),
            (".codex/agents/engez-verifier.toml", ".codex/agents/engez-verifier.toml"),
            (".codex/agents/engez.md", ".claude-plugin/agents/engez.md"),
            (".config/opencode/agents/engez.md", ".opencode/agents/engez.md"),
            (".config/opencode/agents/engez-verifier.md", ".opencode/agents/engez-verifier.md"),
            (".config/opencode/skills/engez/SKILL.md", "skills/engez/SKILL.md"),
            (".config/opencode/skills/engez/scripts/recon-stack.sh", "skills/engez/scripts/recon-stack.sh"),
        ]
        for expected_rel, src_rel in expected_pairs:
            dest_file = th / expected_rel
            if not dest_file.is_file():
                fail(f"scripts/install.sh: missing installed file in $HOME/{expected_rel}")
            elif dest_file.read_bytes() != (root / src_rel).read_bytes():
                fail(f"scripts/install.sh: $HOME/{expected_rel} content does not match {src_rel}")
            elif expected_rel.endswith(".sh") and not (dest_file.stat().st_mode & 0o111):
                fail(f"scripts/install.sh: $HOME/{expected_rel} is missing executable bit")

    # Test 4: --copilot valid workspace + invalid empty/flag arguments
    with tempfile.TemporaryDirectory() as tmp_ws:
        tw = pathlib.Path(tmp_ws)
        res_ok = subprocess.run(
            ["bash", str(installer), "--copilot", str(tw)],
            env={"HOME": tmp_ws, "PATH": "/usr/bin:/bin"},
            capture_output=True,
            text=True,
        )
        copilot_dest = tw / ".github/agents/engez.agent.md"
        if res_ok.returncode != 0 or not copilot_dest.is_file():
            fail(f"scripts/install.sh --copilot <dir> failed: {res_ok.stderr}")
        elif copilot_dest.read_bytes() != (root / ".github/agents/engez.agent.md").read_bytes():
            fail("scripts/install.sh --copilot content mismatch")

        for bad_args in (["--copilot"], ["--copilot", ""], ["--copilot", "--claude"], ["--copilot", "-p"], ["--unknown-flag"]):
            res_bad = subprocess.run(
                ["bash", str(installer), *bad_args],
                cwd=tmp_ws,
                env={"HOME": tmp_ws, "PATH": "/usr/bin:/bin"},
                capture_output=True,
                text=True,
            )
            if res_bad.returncode == 0:
                fail(f"scripts/install.sh {' '.join(bad_args)!r} unexpectedly succeeded with rc=0")
        if (tw / "--claude").exists():
            fail("scripts/install.sh --copilot --claude created stray './--claude' directory")

    # Test 2: --claude flag installs only Claude Code files without touching ~/.gemini
    with tempfile.TemporaryDirectory() as tmp_claude:
        tc = pathlib.Path(tmp_claude)
        res = subprocess.run(
            ["bash", str(installer), "--claude"],
            env={"HOME": tmp_claude, "PATH": "/usr/bin:/bin"},
            capture_output=True,
            text=True,
        )
        if res.returncode != 0:
            fail(f"scripts/install.sh --claude failed: {res.stderr}")
        if (tc / ".gemini").exists():
            fail("scripts/install.sh --claude should not touch ~/.gemini")
        if not (tc / ".claude/agents/engez.md").is_file() or not (tc / ".claude/skills/engez/SKILL.md").is_file():
            fail("scripts/install.sh --claude missing ~/.claude/agents/engez.md or ~/.claude/skills/engez/SKILL.md")

    # Test 3: --antigravity flag installs only Antigravity plugin without touching ~/.claude
    with tempfile.TemporaryDirectory() as tmp_agy:
        ta = pathlib.Path(tmp_agy)
        res = subprocess.run(
            ["bash", str(installer), "--antigravity"],
            env={"HOME": tmp_agy, "PATH": "/usr/bin:/bin"},
            capture_output=True,
            text=True,
        )
        if res.returncode != 0:
            fail(f"scripts/install.sh --antigravity failed: {res.stderr}")
        if (ta / ".claude").exists():
            fail("scripts/install.sh --antigravity should not touch ~/.claude")
        if not (ta / ".gemini/config/plugins/engez/plugin.json").is_file():
            fail("scripts/install.sh --antigravity missing ~/.gemini/config/plugins/engez/plugin.json")

    # Test 5: --codex and --opencode isolated flags
    with tempfile.TemporaryDirectory() as tmp_cx:
        tcx = pathlib.Path(tmp_cx)
        res_cx = subprocess.run(
            ["bash", str(installer), "--codex"],
            env={"HOME": tmp_cx, "PATH": "/usr/bin:/bin"},
            capture_output=True,
            text=True,
        )
        if res_cx.returncode != 0 or not (tcx / ".codex/agents/engez.toml").is_file() or not (tcx / ".codex/skills/engez/SKILL.md").is_file():
            fail(f"scripts/install.sh --codex failed: {res_cx.stderr}")
        if (tcx / ".gemini").exists() or (tcx / ".claude").exists() or (tcx / ".config/opencode").exists():
            fail("scripts/install.sh --codex touched non-codex directories")

    with tempfile.TemporaryDirectory() as tmp_oc:
        toc = pathlib.Path(tmp_oc)
        res_oc = subprocess.run(
            ["bash", str(installer), "--opencode"],
            env={"HOME": tmp_oc, "PATH": "/usr/bin:/bin"},
            capture_output=True,
            text=True,
        )
        if res_oc.returncode != 0 or not (toc / ".config/opencode/agents/engez.md").is_file() or not (toc / ".config/opencode/skills/engez/SKILL.md").is_file():
            fail(f"scripts/install.sh --opencode failed: {res_oc.stderr}")
        if (toc / ".gemini").exists() or (toc / ".claude").exists() or (toc / ".codex").exists():
            fail("scripts/install.sh --opencode touched non-opencode directories")

lic = root / "LICENSE"
if not lic.is_file():
    fail("missing required file: LICENSE")
elif "MIT License" not in lic.read_text(encoding="utf-8"):
    fail("LICENSE: must be MIT License")

readme = root / "README.md"
if not readme.is_file():
    fail("missing required file: README.md")
else:
    rt = readme.read_text(encoding="utf-8")
    for token in [
        "https://github.com/KHALgorithmX/engez",
        "npx skills add KHALgorithmX/engez",
        "agy --agent engez",
        "claude --agent engez:engez",
        "/engez:engez",
        "claude --agent engez",
        "/engez",
        "انجز",
        "npx skills find",
        "1,000",
        "BEFORE -> AFTER",
        "1%",
        "--codex",
        "--opencode",
        "~/.codex/",
        "~/.config/opencode/",
        "Zero Prerequisites",
        "recon-stack.sh",
        "engez-verifier",
    ]:
        if token not in rt:
            fail(f"README.md: missing required reference {token!r}")

# Task v2.0-1: Test skills/engez/scripts/recon-stack.sh across Node/Python/Rust/non-git fixtures
import time

recon_script = root / "skills/engez/scripts/recon-stack.sh"
if not recon_script.is_file():
    fail("missing required file: skills/engez/scripts/recon-stack.sh")
else:
    if not (recon_script.stat().st_mode & 0o111):
        fail("skills/engez/scripts/recon-stack.sh: must be executable (chmod 0755)")

    # Fixture A: TypeScript + pnpm + vitest + eslint
    with tempfile.TemporaryDirectory() as fx_ts:
        ft = pathlib.Path(fx_ts)
        (ft / "pnpm-lock.yaml").write_text("lockfileVersion: '9.0'\n", encoding="utf-8")
        (ft / "tsconfig.json").write_text("{}\n", encoding="utf-8")
        (ft / "package.json").write_text(
            json.dumps({
                "name": "demo-ts",
                "scripts": {"lint": "eslint .", "typecheck": "tsc --noEmit", "test": "vitest run"},
                "devDependencies": {"vitest": "^2.0.0", "typescript": "^5.0.0"},
            }),
            encoding="utf-8",
        )
        t0 = time.monotonic()
        r_ts = subprocess.run(["bash", str(recon_script), str(ft)], capture_output=True, text=True)
        elapsed_ms = (time.monotonic() - t0) * 1000
        if r_ts.returncode != 0:
            fail(f"recon-stack.sh failed on TS fixture: {r_ts.stderr}")
        if elapsed_ms > 500:
            fail(f"recon-stack.sh too slow: {elapsed_ms:.1f}ms > 500ms")
        for expected_tok in ("STACK:", "nodejs", "PM: pnpm", "pnpm run lint", "pnpm run typecheck", "pnpm test", "vitest run"):
            if expected_tok not in r_ts.stdout:
                fail(f"recon-stack.sh TS output missing {expected_tok!r}; got:\n{r_ts.stdout}")

    # Fixture B: Python + uv + pytest + ruff + mypy
    with tempfile.TemporaryDirectory() as fx_py:
        fp = pathlib.Path(fx_py)
        (fp / "uv.lock").write_text("version = 1\n", encoding="utf-8")
        (fp / "pyproject.toml").write_text(
            "[project]\nname='demo'\n[tool.pytest.ini_options]\n[tool.ruff]\n[tool.mypy]\n",
            encoding="utf-8",
        )
        r_py = subprocess.run(["bash", str(recon_script), str(fp)], capture_output=True, text=True)
        if r_py.returncode != 0:
            fail(f"recon-stack.sh failed on Python fixture: {r_py.stderr}")
        for expected_tok in ("python", "uv run ruff check", "uv run mypy", "uv run pytest"):
            if expected_tok not in r_py.stdout:
                fail(f"recon-stack.sh Python output missing {expected_tok!r}; got:\n{r_py.stdout}")

    # Fixture C: Rust Cargo workspace
    with tempfile.TemporaryDirectory() as fx_rs:
        fr = pathlib.Path(fx_rs)
        (fr / "Cargo.toml").write_text("[package]\nname='demo'\nversion='0.1.0'\n", encoding="utf-8")
        r_rs = subprocess.run(["bash", str(recon_script), str(fr)], capture_output=True, text=True)
        if r_rs.returncode != 0 or "cargo test" not in r_rs.stdout or "cargo clippy" not in r_rs.stdout:
            fail(f"recon-stack.sh Rust output invalid:\n{r_rs.stdout}")

    # Fixture D: >64KB dirty git repo SIGPIPE test + Bun/Vitest + false-positive devDependencies + monorepo subdir
    with tempfile.TemporaryDirectory() as fx_dirty:
        fd = pathlib.Path(fx_dirty)
        subprocess.run(["git", "init", "-q"], cwd=fd, check=True)
        subprocess.run(["git", "commit", "--allow-empty", "-q", "-m", "init"], cwd=fd, check=True)
        # Create 2500 untracked files with long names (>120KB git status output) to trigger head -n 20 SIGPIPE
        for idx in range(2500):
            (fd / f"untracked_long_filename_item_for_sigpipe_overflow_{idx:04d}.txt").write_text("x", encoding="utf-8")
        (fd / "bun.lock").write_text("", encoding="utf-8")
        (fd / "package.json").write_text(
            json.dumps({
                "name": "bun-vitest-monorepo",
                "scripts": {"test": "vitest run"},
                "devDependencies": {"lint": "1.0.0", "typecheck": "1.0.0"},
            }),
            encoding="utf-8",
        )
        r_dirty = subprocess.run(["bash", str(recon_script), str(fd)], capture_output=True, text=True)
        if r_dirty.returncode != 0 or "RECENT_COMMITS:" not in r_dirty.stdout:
            fail(f"recon-stack.sh crashed on >64KB dirty git repo (rc={r_dirty.returncode}):\n{r_dirty.stdout}\n{r_dirty.stderr}")
        if "bun run test" not in r_dirty.stdout or "bunx vitest run <file>" not in r_dirty.stdout:
            fail(f"recon-stack.sh Bun+Vitest mismatch:\n{r_dirty.stdout}")
        if "bun run lint" in r_dirty.stdout or "bun run typecheck" in r_dirty.stdout:
            fail(f"recon-stack.sh false-positived on devDependencies keys:\n{r_dirty.stdout}")

    # Fixture E: Monorepo subpackage inheriting root pnpm-lock.yaml
    with tempfile.TemporaryDirectory() as fx_mono:
        fm_dir = pathlib.Path(fx_mono)
        subprocess.run(["git", "init", "-q"], cwd=fm_dir, check=True)
        (fm_dir / "pnpm-lock.yaml").write_text("lockfileVersion: '9.0'\n", encoding="utf-8")
        sub = fm_dir / "apps/web"
        sub.mkdir(parents=True)
        (sub / "tsconfig.json").write_text("{}\n", encoding="utf-8")
        (sub / "package.json").write_text(json.dumps({"name": "web", "scripts": {"test": "vitest run"}}), encoding="utf-8")
        r_mono = subprocess.run(["bash", str(recon_script), str(sub)], capture_output=True, text=True)
        if r_mono.returncode != 0 or "PM: pnpm" not in r_mono.stdout or "pnpm exec tsc --noEmit" not in r_mono.stdout:
            fail(f"recon-stack.sh monorepo subdir output invalid:\n{r_mono.stdout}")

if errors:
    print("VALIDATION FAILED:", file=sys.stderr)
    for e in errors:
        print(f"  - {e}", file=sys.stderr)
    sys.exit(1)

print("All validation and installer checks passed")
PY
