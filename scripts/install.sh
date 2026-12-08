#!/usr/bin/env bash
# Universal Bash installer for ENGEZ (Agent Mode + /engez Skill)
# Repo: https://github.com/KHALgorithmX/engez
set -euo pipefail

REPO_URL="https://github.com/KHALgorithmX/engez.git"
INSTALL_AGY=0
INSTALL_CLAUDE=0
INSTALL_CODEX=0
INSTALL_OPENCODE=0
COPILOT_WORKSPACE=""

usage() {
  cat <<'EOF'
ENGEZ Installer — Cut the Talk. Ship Verified Code.

Usage:
  install.sh [options]

Options:
  --all                   Install for Antigravity, Claude Code, Codex, and OpenCode (default)
  --antigravity           Install Antigravity plugin (~/.gemini/config/plugins/engez)
  --claude                Install Claude Code agent (~/.claude/agents) and skill (~/.claude/skills)
  --codex                 Install OpenAI Codex agent (~/.codex/agents) and skill (~/.codex/skills)
  --opencode              Install OpenCode agent (~/.config/opencode/agents) and skill (~/.config/opencode/skills)
  --copilot <workspace>   Copy .github/agents/engez.agent.md into <workspace>/.github/agents/
  -h, --help              Show this help message
EOF
}

if [ $# -eq 0 ]; then
  INSTALL_AGY=1
  INSTALL_CLAUDE=1
  INSTALL_CODEX=1
  INSTALL_OPENCODE=1
else
  while [ $# -gt 0 ]; do
    case "$1" in
      --all)
        INSTALL_AGY=1
        INSTALL_CLAUDE=1
        INSTALL_CODEX=1
        INSTALL_OPENCODE=1
        shift
        ;;
      --antigravity)
        INSTALL_AGY=1
        shift
        ;;
      --claude)
        INSTALL_CLAUDE=1
        shift
        ;;
      --codex)
        INSTALL_CODEX=1
        shift
        ;;
      --opencode)
        INSTALL_OPENCODE=1
        shift
        ;;
      --copilot)
        case "${2:-}" in
          ""|-*)
            echo "ERROR: --copilot requires a valid non-empty workspace directory path" >&2
            exit 2
            ;;
        esac
        COPILOT_WORKSPACE="$2"
        shift 2
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      *)
        echo "ERROR: Unknown option: $1" >&2
        usage >&2
        exit 2
        ;;
    esac
  done
fi

CLEANUP_DIR=""
cleanup() {
  if [ -n "$CLEANUP_DIR" ] && [ -d "$CLEANUP_DIR" ]; then
    rm -rf "$CLEANUP_DIR"
  fi
}
trap cleanup EXIT

SCRIPT_SOURCE="${BASH_SOURCE[0]:-}"
SRC_ROOT=""
if [ -n "$SCRIPT_SOURCE" ] && [ -f "$SCRIPT_SOURCE" ]; then
  CANDIDATE="$(cd "$(dirname "$SCRIPT_SOURCE")/.." && pwd)"
  if [ -f "$CANDIDATE/skills/engez/SKILL.md" ] && [ -f "$CANDIDATE/.antigravity-plugin/plugin.json" ]; then
    SRC_ROOT="$CANDIDATE"
  fi
fi

if [ -z "$SRC_ROOT" ]; then
  command -v git >/dev/null 2>&1 || { echo "ERROR: git is required for remote install" >&2; exit 1; }
  CLEANUP_DIR="$(mktemp -d)"
  git clone --depth 1 --quiet "$REPO_URL" "$CLEANUP_DIR/engez"
  SRC_ROOT="$CLEANUP_DIR/engez"
fi

if [ "$INSTALL_AGY" -eq 1 ]; then
  AGY_DEST="${HOME}/.gemini/config/plugins/engez"
  mkdir -p "$AGY_DEST/agents" "$AGY_DEST/skills/engez/scripts" "$AGY_DEST/assets"
  cp "$SRC_ROOT/.antigravity-plugin/plugin.json" "$AGY_DEST/plugin.json"
  cp "$SRC_ROOT/agents/engez.md" "$AGY_DEST/agents/engez.md"
  cp "$SRC_ROOT/agents/engez-verifier.md" "$AGY_DEST/agents/engez-verifier.md"
  cp "$SRC_ROOT/skills/engez/SKILL.md" "$AGY_DEST/skills/engez/SKILL.md"
  cp "$SRC_ROOT/skills/engez/scripts/recon-stack.sh" "$AGY_DEST/skills/engez/scripts/recon-stack.sh"
  chmod +x "$AGY_DEST/skills/engez/scripts/recon-stack.sh"
  cp "$SRC_ROOT/assets/logo.svg" "$AGY_DEST/assets/logo.svg"
  [ -f "$SRC_ROOT/README.md" ] && cp "$SRC_ROOT/README.md" "$AGY_DEST/README.md"
  [ -f "$SRC_ROOT/LICENSE" ] && cp "$SRC_ROOT/LICENSE" "$AGY_DEST/LICENSE"
  echo "STATUS: ANTIGRAVITY PLUGIN INSTALLED -> $AGY_DEST"
fi

if [ "$INSTALL_CLAUDE" -eq 1 ]; then
  CLAUDE_AGENTS="${HOME}/.claude/agents"
  CLAUDE_SKILL="${HOME}/.claude/skills/engez"
  mkdir -p "$CLAUDE_AGENTS" "$CLAUDE_SKILL/scripts"
  cp "$SRC_ROOT/.claude-plugin/agents/engez.md" "$CLAUDE_AGENTS/engez.md"
  cp "$SRC_ROOT/.claude-plugin/agents/engez-verifier.md" "$CLAUDE_AGENTS/engez-verifier.md"
  cp "$SRC_ROOT/skills/engez/SKILL.md" "$CLAUDE_SKILL/SKILL.md"
  cp "$SRC_ROOT/skills/engez/scripts/recon-stack.sh" "$CLAUDE_SKILL/scripts/recon-stack.sh"
  chmod +x "$CLAUDE_SKILL/scripts/recon-stack.sh"
  echo "STATUS: CLAUDE CODE AGENT + SKILL INSTALLED -> ${HOME}/.claude"
fi

if [ "$INSTALL_CODEX" -eq 1 ]; then
  CODEX_AGENTS="${HOME}/.codex/agents"
  CODEX_SKILL="${HOME}/.codex/skills/engez"
  mkdir -p "$CODEX_AGENTS" "$CODEX_SKILL/scripts"
  cp "$SRC_ROOT/.codex/agents/engez.toml" "$CODEX_AGENTS/engez.toml"
  cp "$SRC_ROOT/.codex/agents/engez-verifier.toml" "$CODEX_AGENTS/engez-verifier.toml"
  cp "$SRC_ROOT/.claude-plugin/agents/engez.md" "$CODEX_AGENTS/engez.md"
  cp "$SRC_ROOT/skills/engez/SKILL.md" "$CODEX_SKILL/SKILL.md"
  cp "$SRC_ROOT/skills/engez/scripts/recon-stack.sh" "$CODEX_SKILL/scripts/recon-stack.sh"
  chmod +x "$CODEX_SKILL/scripts/recon-stack.sh"
  echo "STATUS: CODEX AGENT + SKILL INSTALLED -> ${HOME}/.codex"
fi

if [ "$INSTALL_OPENCODE" -eq 1 ]; then
  OPENCODE_AGENTS="${HOME}/.config/opencode/agents"
  OPENCODE_SKILL="${HOME}/.config/opencode/skills/engez"
  mkdir -p "$OPENCODE_AGENTS" "$OPENCODE_SKILL/scripts"
  cp "$SRC_ROOT/.opencode/agents/engez.md" "$OPENCODE_AGENTS/engez.md"
  cp "$SRC_ROOT/.opencode/agents/engez-verifier.md" "$OPENCODE_AGENTS/engez-verifier.md"
  cp "$SRC_ROOT/skills/engez/SKILL.md" "$OPENCODE_SKILL/SKILL.md"
  cp "$SRC_ROOT/skills/engez/scripts/recon-stack.sh" "$OPENCODE_SKILL/scripts/recon-stack.sh"
  chmod +x "$OPENCODE_SKILL/scripts/recon-stack.sh"
  echo "STATUS: OPENCODE AGENT + SKILL INSTALLED -> ${HOME}/.config/opencode"
fi

if [ -n "$COPILOT_WORKSPACE" ]; then
  mkdir -p "$COPILOT_WORKSPACE/.github/agents"
  cp "$SRC_ROOT/.github/agents/engez.agent.md" "$COPILOT_WORKSPACE/.github/agents/engez.agent.md"
  echo "STATUS: GITHUB COPILOT AGENT INSTALLED -> $COPILOT_WORKSPACE/.github/agents/engez.agent.md"
fi

echo "DONE. ENGEZ IS READY. GO SHIP."
