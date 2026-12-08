#!/usr/bin/env bash
# ENGEZ One-Shot Stack, Verify-Command & Git-State Detector (~15-40ms)
# Usage: bash recon-stack.sh [workspace-dir]
set -euo pipefail

TARGET_DIR="${1:-.}"
[ -d "$TARGET_DIR" ] || { echo "ERROR: directory not found: $TARGET_DIR" >&2; exit 2; }
cd "$TARGET_DIR"

IN_GIT=0
GIT_ROOT="$PWD"
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  IN_GIT=1
  GIT_ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
fi

has_lock() {
  [ -f "$1" ] || [ -f "$GIT_ROOT/$1" ]
}

STACKS=()
PMS=()
VERIFY_CMDS=()
TARGETED_TESTS=()

# 1. Node.js / TypeScript / Monorepo detection
if [ -f "package.json" ]; then
  STACKS+=("nodejs")
  [ -f "tsconfig.json" ] && STACKS+=("typescript")
  if has_lock "bun.lockb" || has_lock "bun.lock"; then
    PM="bun"; RUN="bun run"; TEST_CMD="bun run test"; EXEC_BIN="bunx"
  elif has_lock "pnpm-lock.yaml" || has_lock "pnpm-workspace.yaml"; then
    PM="pnpm"; RUN="pnpm run"; TEST_CMD="pnpm test"; EXEC_BIN="pnpm exec"
  elif has_lock "yarn.lock"; then
    PM="yarn"; RUN="yarn"; TEST_CMD="yarn test"; EXEC_BIN="yarn"
  else
    PM="npm"; RUN="npm run"; TEST_CMD="npm test"; EXEC_BIN="npx"
  fi
  PMS+=("$PM")

  # Extract only the JSON object assigned to "scripts": { ... } (handles minified 1-line & multi-line JSON)
  if command -v jq >/dev/null 2>&1; then
    SCRIPTS_BLOCK="$(jq -c '.scripts // {}' package.json 2>/dev/null || echo '{}')"
  else
    SCRIPTS_BLOCK="$(awk '
      { buf = buf "\n" $0 }
      END {
        if (match(buf, /"scripts"[[:space:]]*:[[:space:]]*\{/)) {
          s = substr(buf, RSTART + RLENGTH - 1)
          depth = 0; in_str = 0; esc = 0
          for (i = 1; i <= length(s); i++) {
            c = substr(s, i, 1)
            if (esc) { esc = 0; continue }
            if (c == "\\") { esc = 1; continue }
            if (c == "\"") { in_str = !in_str; continue }
            if (!in_str) {
              if (c == "{") depth++
              else if (c == "}") {
                depth--
                if (depth == 0) { print substr(s, 1, i); break }
              }
            }
          }
        }
      }
    ' package.json 2>/dev/null || true)"
  fi

  has_pkg_script() {
    printf '%s\n' "$SCRIPTS_BLOCK" | grep -Eq "\"$1\"[[:space:]]*:"
  }

  has_pkg_script "lint" && VERIFY_CMDS+=("$RUN lint")
  if has_pkg_script "typecheck"; then
    VERIFY_CMDS+=("$RUN typecheck")
  elif has_pkg_script "check-types"; then
    VERIFY_CMDS+=("$RUN check-types")
  elif [ -f "tsconfig.json" ]; then
    VERIFY_CMDS+=("$EXEC_BIN tsc --noEmit")
  fi
  has_pkg_script "test" && VERIFY_CMDS+=("$TEST_CMD")

  if grep -Eq '"vitest"' package.json 2>/dev/null || printf '%s\n' "$SCRIPTS_BLOCK" | grep -Fq "vitest"; then
    TARGETED_TESTS+=("$EXEC_BIN vitest run <file>")
  elif grep -Eq '"jest"' package.json 2>/dev/null || printf '%s\n' "$SCRIPTS_BLOCK" | grep -Fq "jest"; then
    TARGETED_TESTS+=("$EXEC_BIN jest <file>")
  elif [ "$PM" = "bun" ] && ! has_pkg_script "test"; then
    TARGETED_TESTS+=("bun test <file>")
  elif has_pkg_script "test"; then
    TARGETED_TESTS+=("$TEST_CMD -- <file>")
  fi
elif [ -f "pnpm-workspace.yaml" ]; then
  STACKS+=("nodejs-monorepo")
  PMS+=("pnpm")
  VERIFY_CMDS+=("pnpm -r test")
fi

# 2. Python detection
if [ -f "pyproject.toml" ] || [ -f "pytest.ini" ] || [ -f "requirements.txt" ] || [ -f "setup.py" ]; then
  STACKS+=("python")
  if has_lock "uv.lock" || { [ -f "pyproject.toml" ] && grep -Eq '^[[:space:]]*\[tool\.uv' pyproject.toml 2>/dev/null; }; then
    PY_RUN="uv run"; PMS+=("uv")
  elif has_lock "poetry.lock" || { [ -f "pyproject.toml" ] && grep -Eq '^[[:space:]]*\[tool\.poetry' pyproject.toml 2>/dev/null; }; then
    PY_RUN="poetry run"; PMS+=("poetry")
  elif [ -x ".venv/bin/python" ]; then
    PY_RUN=".venv/bin"; PMS+=("venv")
  else
    PY_RUN=""; PMS+=("pip")
  fi
  prefix_py() {
    if [ "$PY_RUN" = ".venv/bin" ]; then
      echo ".venv/bin/$1"
    elif [ -n "$PY_RUN" ]; then
      echo "$PY_RUN $1"
    else
      echo "$1"
    fi
  }

  if [ -f "ruff.toml" ] || [ -f ".ruff.toml" ] || { [ -f "pyproject.toml" ] && grep -Eq '^[[:space:]]*\[tool\.ruff' pyproject.toml 2>/dev/null; }; then
    VERIFY_CMDS+=("$(prefix_py "ruff check .")")
  fi
  if [ -f "mypy.ini" ] || { [ -f "pyproject.toml" ] && grep -Eq '^[[:space:]]*\[tool\.mypy' pyproject.toml 2>/dev/null; }; then
    VERIFY_CMDS+=("$(prefix_py "mypy .")")
  elif [ -f "pyrightconfig.json" ] || { [ -f "pyproject.toml" ] && grep -Eq '^[[:space:]]*\[tool\.pyright' pyproject.toml 2>/dev/null; }; then
    VERIFY_CMDS+=("$(prefix_py "pyright")")
  fi
  if [ -f "pytest.ini" ] || [ -f "conftest.py" ] \
    || { [ -f "pyproject.toml" ] && grep -Eq '^[[:space:]]*(\[tool\.pytest|"pytest|'\''pytest|pytest[[:space:]>=<])' pyproject.toml 2>/dev/null; } \
    || { [ -f "requirements.txt" ] && grep -Eq '^pytest([[:space:]>=<]|$)' requirements.txt 2>/dev/null; }; then
    VERIFY_CMDS+=("$(prefix_py "pytest")")
    TARGETED_TESTS+=("$(prefix_py "pytest <file>::<test_name> -q")")
  fi
fi

# 3. Rust detection
if [ -f "Cargo.toml" ]; then
  STACKS+=("rust")
  PMS+=("cargo")
  VERIFY_CMDS+=("cargo clippy --all-targets -- -D warnings" "cargo test")
  TARGETED_TESTS+=("cargo test <test_name>")
fi

# 4. Go detection
if [ -f "go.mod" ]; then
  STACKS+=("go")
  PMS+=("go")
  if [ -f ".golangci.yml" ] || [ -f ".golangci.yaml" ]; then
    VERIFY_CMDS+=("golangci-lint run")
  else
    VERIFY_CMDS+=("go vet ./...")
  fi
  VERIFY_CMDS+=("go test ./...")
  TARGETED_TESTS+=("go test ./<pkg> -run <TestName>")
fi

# 5. Makefile / Shell test suite fallback
if [ ${#VERIFY_CMDS[@]} -eq 0 ] && [ -f "Makefile" ] && grep -Eq '^test:' Makefile 2>/dev/null; then
  STACKS+=("make")
  VERIFY_CMDS+=("make test")
elif [ ${#VERIFY_CMDS[@]} -eq 0 ] && [ -f "tests/validate.sh" ]; then
  STACKS+=("bash")
  VERIFY_CMDS+=("bash tests/validate.sh")
  TARGETED_TESTS+=("bash tests/validate.sh")
fi

if [ ${#STACKS[@]} -gt 0 ]; then
  STACK_STR="${STACKS[*]}"
else
  STACK_STR="unknown"
fi

if [ ${#PMS[@]} -gt 0 ]; then
  PM_STR="${PMS[*]}"
else
  PM_STR="none"
fi

if [ ${#TARGETED_TESTS[@]} -gt 0 ]; then
  TARGETED_STR="$(printf '%s ; ' "${TARGETED_TESTS[@]}")"
  TARGETED_STR="${TARGETED_STR% ; }"
else
  TARGETED_STR="none"
fi

if [ ${#VERIFY_CMDS[@]} -gt 0 ]; then
  BATCH_VERIFY="$(printf '%s && ' "${VERIFY_CMDS[@]}")"
  BATCH_VERIFY="${BATCH_VERIFY% && }"
else
  BATCH_VERIFY="none-detected"
fi

echo "STACK: $STACK_STR"
echo "PM: $PM_STR"
echo "TARGETED_TEST: $TARGETED_STR"
echo "BATCH_VERIFY: $BATCH_VERIFY"

if [ "$IN_GIT" -eq 1 ]; then
  echo "GIT_STATUS:"
  git status -sb 2>/dev/null | head -n 20 || true
  echo "RECENT_COMMITS:"
  git log -n 5 --oneline 2>/dev/null || true
else
  echo "GIT_STATUS: not-a-git-repo"
fi
