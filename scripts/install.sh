#!/usr/bin/env bash
# Universal POSIX/Bash installer for ENGEZ (Agent Mode + /engez Skill)
# Repo: https://github.com/KHALgorithmX/engez
set -euo pipefail

REPO_URL="https://github.com/KHALgorithmX/engez.git"
INSTALL_AGY=0
INSTALL_CLAUDE=0
COPILOT_WORKSPACE=""

usage() {
  cat <<'EOF'
ENGEZ Installer — Cut the Talk. Ship Verified Code.

Usage:
  install.sh [options]

Options:
  --all                   Install for both Antigravity and Claude Code (default)
  --antigravity           Install Antigravity plugin (Agent Mode + Subagent + /engez Skill)
  --claude                Install Claude Code agent (~/.claude/agents) and /engez skill (~/.claude/skills)
  --copilot <workspace>   Copy .github/agents/engez.agent.md into <workspace>/.github/agents/
  -h, --help              Show this help message
EOF
}

if [ $# -eq 0 ]; then
  INSTALL_AGY=1
  INSTALL_CLAUDE=1
else
  while [ $# -gt 0 ]; do
    case "$1" in
      --all)
        INSTALL_AGY=1
        INSTALL_CLAUDE=1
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
  CLEANUP_DIR="$(mktemp -d)"
  git clone --depth 1 --quiet "$REPO_URL" "$CLEANUP_DIR/engez"
  SRC_ROOT="$CLEANUP_DIR/engez"
fi

if [ "$INSTALL_AGY" -eq 1 ]; then
  AGY_DEST="${HOME}/.gemini/config/plugins/engez"
  mkdir -p "$AGY_DEST/agents" "$AGY_DEST/skills/engez" "$AGY_DEST/assets"
  cp "$SRC_ROOT/.antigravity-plugin/plugin.json" "$AGY_DEST/plugin.json"
  cp "$SRC_ROOT/agents/engez.md" "$AGY_DEST/agents/engez.md"
  cp "$SRC_ROOT/skills/engez/SKILL.md" "$AGY_DEST/skills/engez/SKILL.md"
  cp "$SRC_ROOT/assets/logo.svg" "$AGY_DEST/assets/logo.svg"
  [ -f "$SRC_ROOT/README.md" ] && cp "$SRC_ROOT/README.md" "$AGY_DEST/README.md"
  [ -f "$SRC_ROOT/LICENSE" ] && cp "$SRC_ROOT/LICENSE" "$AGY_DEST/LICENSE"
  echo "STATUS: ANTIGRAVITY PLUGIN INSTALLED -> $AGY_DEST"
fi

if [ "$INSTALL_CLAUDE" -eq 1 ]; then
  CLAUDE_AGENTS="${HOME}/.claude/agents"
  CLAUDE_SKILL="${HOME}/.claude/skills/engez"
  mkdir -p "$CLAUDE_AGENTS" "$CLAUDE_SKILL"
  cp "$SRC_ROOT/.claude-plugin/agents/engez.md" "$CLAUDE_AGENTS/engez.md"
  cp "$SRC_ROOT/skills/engez/SKILL.md" "$CLAUDE_SKILL/SKILL.md"
  echo "STATUS: CLAUDE CODE AGENT + SKILL INSTALLED -> ${HOME}/.claude"
fi

if [ -n "$COPILOT_WORKSPACE" ]; then
  mkdir -p "$COPILOT_WORKSPACE/.github/agents"
  cp "$SRC_ROOT/.github/agents/engez.agent.md" "$COPILOT_WORKSPACE/.github/agents/engez.agent.md"
  echo "STATUS: GITHUB COPILOT AGENT INSTALLED -> $COPILOT_WORKSPACE/.github/agents/engez.agent.md"
fi

echo "DONE. ENGEZ IS READY. GO SHIP."
