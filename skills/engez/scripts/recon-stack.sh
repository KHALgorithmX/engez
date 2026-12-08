#!/usr/bin/env bash
# ENGEZ One-Shot Stack, Verify-Command & Git-State Detector (~15-40ms)
# Usage: bash recon-stack.sh [workspace-dir]
set -euo pipefail

TARGET_DIR="${1:-.}"
[ -d "$TARGET_DIR" ] || { echo "ERROR: directory not found: $TARGET_DIR" >&2; exit 2; }
cd "$TARGET_DIR"

STACKS=()
PMS=()
VERIFY_CMDS=()
TARGETED_TEST="none"

# 1. Node.js / TypeScript detection
if [ -f "package.json" ]; then
  STACKS+=("nodejs")
  [ -f "tsconfig.json" ] && STACKS+=("typescript")
  if [ -f "bun.lockb" ] || [ -f "bun.lock" ]; then
    PM="bun"; RUN="bun run"; TEST_CMD="bun test"
  elif [ -f "pnpm-lock.yaml" ]; then
    PM="pnpm"; RUN="pnpm run"; TEST_CMD="pnpm test"
  elif [ -f "yarn.lock" ]; then
    PM="yarn"; RUN="yarn"; TEST_CMD="yarn test"
  else
    PM="npm"; RUN="npm run"; TEST_CMD="npm test"
  fi
  PMS+=("$PM")

  has_pkg_script() {
    grep -Eq "\"$1\"[[:space:]]*:" package.json 2>/dev/null
  }

  has_pkg_script "lint" && VERIFY_CMDS+=("$RUN lint")
  if has_pkg_script "typecheck"; then
    VERIFY_CMDS+=("$RUN typecheck")
  elif has_pkg_script "check-types"; then
    VERIFY_CMDS+=("$RUN check-types")
  elif [ -f "tsconfig.json" ]; then
    VERIFY_CMDS+=("npx tsc --noEmit")
  fi
  has_pkg_script "test" && VERIFY_CMDS+=("$TEST_CMD")

  if grep -Eq '"vitest"' package.json 2>/dev/null; then
    TARGETED_TEST="$PM exec vitest run <file>"
  elif grep -Eq '"jest"' package.json 2>/dev/null; then
    TARGETED_TEST="$PM exec jest <file>"
  elif [ "$PM" = "bun" ]; then
    TARGETED_TEST="bun test <file>"
  elif has_pkg_script "test"; then
    TARGETED_TEST="$TEST_CMD -- <file>"
  fi
fi

# 2. Python detection
if [ -f "pyproject.toml" ] || [ -f "pytest.ini" ] || [ -f "requirements.txt" ] || [ -f "setup.py" ]; then
  STACKS+=("python")
  if [ -f "uv.lock" ]; then
    PY_RUN="uv run"; PMS+=("uv")
  elif [ -f "poetry.lock" ]; then
    PY_RUN="poetry run"; PMS+=("poetry")
  else
    PY_RUN=""; PMS+=("pip")
  fi
  prefix_py() { [ -n "$PY_RUN" ] && echo "$PY_RUN $1" || echo "$1"; }

  if [ -f "ruff.toml" ] || { [ -f "pyproject.toml" ] && grep -Fq "[tool.ruff" pyproject.toml 2>/dev/null; }; then
    VERIFY_CMDS+=("$(prefix_py "ruff check .")")
  fi
  if [ -f "mypy.ini" ] || { [ -f "pyproject.toml" ] && grep -Fq "[tool.mypy" pyproject.toml 2>/dev/null; }; then
    VERIFY_CMDS+=("$(prefix_py "mypy .")")
  elif [ -f "pyrightconfig.json" ] || { [ -f "pyproject.toml" ] && grep -Fq "[tool.pyright" pyproject.toml 2>/dev/null; }; then
    VERIFY_CMDS+=("$(prefix_py "pyright")")
  fi
  if [ -f "pytest.ini" ] || [ -d "tests" ] || { [ -f "pyproject.toml" ] && grep -Fq "pytest" pyproject.toml 2>/dev/null; }; then
    VERIFY_CMDS+=("$(prefix_py "pytest")")
    [ "$TARGETED_TEST" = "none" ] && TARGETED_TEST="$(prefix_py "pytest <file>::<test_name> -q")"
  fi
fi

# 3. Rust detection
if [ -f "Cargo.toml" ]; then
  STACKS+=("rust")
  PMS+=("cargo")
  VERIFY_CMDS+=("cargo clippy --all-targets -- -D warnings" "cargo test")
  [ "$TARGETED_TEST" = "none" ] && TARGETED_TEST="cargo test <test_name>"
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
  [ "$TARGETED_TEST" = "none" ] && TARGETED_TEST="go test ./<pkg> -run <TestName>"
fi

# 5. Makefile / Shell test suite fallback
if [ ${#VERIFY_CMDS[@]} -eq 0 ] && [ -f "Makefile" ] && grep -Eq '^test:' Makefile 2>/dev/null; then
  STACKS+=("make")
  VERIFY_CMDS+=("make test")
elif [ ${#VERIFY_CMDS[@]} -eq 0 ] && [ -f "tests/validate.sh" ]; then
  STACKS+=("bash")
  VERIFY_CMDS+=("bash tests/validate.sh")
  TARGETED_TEST="bash tests/validate.sh"
fi

STACK_STR="${STACKS[*]:-unknown}"
PM_STR="${PMS[*]:-none}"
if [ ${#VERIFY_CMDS[@]} -gt 0 ]; then
  BATCH_VERIFY="$(printf '%s && ' "${VERIFY_CMDS[@]}")"
  BATCH_VERIFY="${BATCH_VERIFY% && }"
else
  BATCH_VERIFY="none-detected"
fi

echo "STACK: $STACK_STR"
echo "PM: $PM_STR"
echo "TARGETED_TEST: $TARGETED_TEST"
echo "BATCH_VERIFY: $BATCH_VERIFY"

if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "GIT_STATUS:"
  git status -sb 2>/dev/null | head -n 20
  echo "RECENT_COMMITS:"
  git log -n 5 --oneline 2>/dev/null || true
else
  echo "GIT_STATUS: not-a-git-repo"
fi
