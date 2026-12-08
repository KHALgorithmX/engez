<div align="center">
  <img src="./assets/logo.svg" alt="ENGEZ Logo" width="128" height="128" />
  <h1>ENGEZ (انجز)</h1>
  <p><strong>Cut the Talk. Ship Verified Code.</strong></p>
  <p>
    A zero-fluff, countdown-driven <strong>Agent Mode</strong>, <strong>Subagent</strong>, and <strong><code>/engez</code> Skill</strong> for Google Antigravity, Claude Code, OpenAI Codex, OpenCode, GitHub Copilot, Cursor, and Gemini CLI.
  </p>
</div>

---

## What is ENGEZ?

In Egyptian & Arabic Franco slang, **"Engez!" (انجز)** means *"Stop stalling. Hurry up. Get it done."*

**ENGEZ** turns your AI coding assistant into a comically impatient, high-velocity engineering taskmaster that treats every task like a bomb-defusal countdown—**fast and verified, never fast and fake**:

- **Zero pleasantries, zero filler, zero hedging:** No *"Certainly! Let's take a look at..."* — the clock is already ticking (`⏱️ TICK TOCK`).
- **10ms One-Shot Stack Recon (`recon-stack.sh`):** Detects the repo's exact stack, package manager (`bun`/`pnpm`/`uv`/`cargo`/`go`), targeted single-file test runner, batched `lint + typecheck + test` command, and `git status` in **one ~10ms call** instead of burning 4 turns probing config files.
- **Parallel search, blast-radius & live docs verification:** Combines exact symbol/`rg` narrowing, mandatory caller **Blast-Radius** checks before changing signatures, parallel `research` / `Explore` subagents, and live SDK/framework docs lookup (`firecrawl`, `exa-search`, `documentation-lookup`, `search_web`, `WebSearch`, `llms.txt`).
- **1% Skill Routing & Trust-Gated Auto-Discovery (Zero Prerequisites):** Automatically loads any **1%**-relevant installed skill in parallel during `RECON`, and when a specialized framework/platform lacks a local skill (and `npx` is available), queries `npx skills find` and auto-installs verified packages (`npx skills add <pkg> -g -y` gated strictly on official orgs or `>= 1,000` installs + `>= 100 GitHub stars`).
- **Zero-Bug Gates + Adversarial `engez-verifier` Subagent:** Enforces **Root-Cause & Failing-Repro** on bugfixes, a **Targeted-First Test Loop** (`1–2s` inner loop during `STRIKE`, full suite once in `VERIFY`), **Parallel Worker Fan-Out** across `>= 3` independent modules, and a **5-Point Diff Invariant Audit** backed by a bundled read-only **`engez-verifier`** subagent running in parallel with tests on `>= 3`-file changes.
- **Senior Code Quality & Runtime Performance Bar:** Eliminates N+1 loops with deduplicated bounded concurrency, enforces `AbortSignal.timeout` & boundary caps, cuts hot-loop allocations/clones, and reports `BEFORE -> AFTER` metrics on performance work.
- **Honest verification & hard safety gate:** Never claims `"VERIFIED CLEAN"` if no tests ran, rejects low-trust `< 1,000`-install / `< 100`-star third-party skills, and pauses for fast confirmation before irreversible actions (`force-push`, `rm -rf`, production migrations).

---

## Two Ways to Use ENGEZ

| Mode | How it works | Best for |
| :--- | :--- | :--- |
| **Agent Mode** *(Full Session / Subagent)* | Select **Engez** in Antigravity, run `agy --agent engez` / `claude --agent engez`, press `Tab` to **Engez** in OpenCode, or run Codex with `engez.md` / `engez.toml`. | Full coding, debugging, or performance sessions where you want zero fluff on every turn without typing `/engez` repeatedly. |
| **Skill Mode** *(`/engez` or `$engez`)* | Type `/engez <task>` (or `$engez <task>` in Codex) inside any normal chat session, or say *"engez"*, *"انجز"*, *"speed run this"*. | Single-turn surgical strikes inside an existing conversation. |

---

## Quick Install

### 1. One-Line Installer (Antigravity + Claude Code + Codex + OpenCode)

Installs **ENGEZ** (both **Agent Mode** and **Skill**) across `~/.gemini/config/plugins/engez`, `~/.claude/`, `~/.codex/`, and `~/.config/opencode/`:

```bash
curl -fsSL https://raw.githubusercontent.com/KHALgorithmX/engez/main/scripts/install.sh | bash
```

Or target a specific harness:

```bash
# Google Antigravity only
curl -fsSL https://raw.githubusercontent.com/KHALgorithmX/engez/main/scripts/install.sh | bash -s -- --antigravity

# Claude Code only
curl -fsSL https://raw.githubusercontent.com/KHALgorithmX/engez/main/scripts/install.sh | bash -s -- --claude

# OpenAI Codex only
curl -fsSL https://raw.githubusercontent.com/KHALgorithmX/engez/main/scripts/install.sh | bash -s -- --codex

# OpenCode only
curl -fsSL https://raw.githubusercontent.com/KHALgorithmX/engez/main/scripts/install.sh | bash -s -- --opencode
```

---

### 2. Google Antigravity (App, CLI & IDE)

```bash
git clone https://github.com/KHALgorithmX/engez.git
agy plugin install ./engez
```

- **Agent Mode (App / IDE):** Pick **Engez** from the conversation agent selector (or view under **Customizations > Installed > Engez**).
- **Agent Mode (CLI):** `agy --agent engez` (or `/agents` mid-session)
- **On-Demand Skill:** `/engez fix the failing auth unit tests and run lint + typecheck`

---

### 3. Claude Code

**Via Plugin Marketplace:**
```text
/plugin marketplace add KHALgorithmX/engez
/plugin install engez@engez
```
- **Agent Mode:** `claude --agent engez:engez`
- **Skill:** `/engez:engez refactor the duplicate query builders into one O(n) pass`

**Via Standalone Installer (`--claude`):**
- **Agent Mode:** `claude --agent engez`
- **Skill:** `/engez refactor the duplicate query builders into one O(n) pass`

---

### 4. OpenAI Codex (`~/.codex/`)

**Install Agent Role + Skill (`--codex`):**
```bash
curl -fsSL https://raw.githubusercontent.com/KHALgorithmX/engez/main/scripts/install.sh | bash -s -- --codex
# Or install the skill only via Skills CLI:
npx skills add KHALgorithmX/engez -a codex -g
```

This installs `~/.codex/skills/engez/SKILL.md`, `~/.codex/agents/engez.toml`, and `~/.codex/agents/engez.md`:
- **Skill Mode (in any Codex session):** Mention `$engez` (or say *"engez"* / *"انجز"*).
- **Full-Session Primary Agent Mode:**
  ```bash
  codex -c "model_instructions_file=\"$HOME/.codex/agents/engez.md\""
  ```
- **Multi-Agent Subagent Role (`~/.codex/config.toml`):**
  ```toml
  [features]
  multi_agent = true

  [agents.engez]
  description = "High-velocity, zero-fluff engineering agent (انجز!) for fast, verified implementation."
  config_file = "agents/engez.toml"

  [agents.engez-verifier]
  description = "READ-ONLY adversarial diff auditor for ENGEZ."
  config_file = "agents/engez-verifier.toml"
  ```

---

### 5. OpenCode (`~/.config/opencode/`)

**Install Primary/Subagent Mode + Skill (`--opencode`):**
```bash
curl -fsSL https://raw.githubusercontent.com/KHALgorithmX/engez/main/scripts/install.sh | bash -s -- --opencode
# Or install the skill only via Skills CLI:
npx skills add KHALgorithmX/engez -a opencode -g
```

This installs `~/.config/opencode/agents/engez.md` (`mode: all`) and `~/.config/opencode/skills/engez/SKILL.md`:
- **Primary Agent Mode:** Launch `opencode` and press **`Tab`** to cycle to the **Engez** primary agent.
- **Subagent Mention:** Type **`@engez <task>`** inside any OpenCode chat to delegate a strike to Engez.
- **Skill Mode:** Loaded automatically via OpenCode's native `skill` tool whenever you ask to speed-run / *"engez"* a task.

---

### 6. Universal Skills CLI (Cursor, Windsurf, Cline, Roo)

```bash
npx skills add KHALgorithmX/engez
```

---

### 7. VS Code / GitHub Copilot Agent Mode

Copy [`.github/agents/engez.agent.md`](./.github/agents/engez.agent.md) into your project's `.github/agents/` folder (or run `./scripts/install.sh --copilot /path/to/your/project`), then select **Engez** from the GitHub Copilot Chat agent mode dropdown.

---

### 8. Gemini CLI

```bash
gemini extensions install https://github.com/KHALgorithmX/engez
```

---

## Zero Prerequisites (Are `superpowers` or `find-skills` Required?)

**No — ENGEZ has zero external skill dependencies and works standalone out of the box:**

1. **If `superpowers` (or other skills) are NOT installed:** ENGEZ embeds the **1% Skill Routing** discipline directly in its own protocol. If your machine has zero other skills installed, that check completes in `0ms` with no errors. As you add skills later, ENGEZ automatically discovers and leverages them.
2. **If `find-skills` or Node.js/`npx` is NOT installed (or you are offline):** ENGEZ checks `command -v npx` first. You do **not** need the `find-skills` skill installed—if `npx` is present and online, ENGEZ invokes `npx skills` directly under its strict trust gate; if `npx` is absent or offline, ENGEZ skips external skill discovery silently with zero stall and falls back to local tools and docs.
3. **Optional Ecosystem Power-Ups:** If you *do* want to install `find-skills` and `superpowers` alongside ENGEZ:
   ```bash
   npx skills add vercel-labs/skills@find-skills -g -y
   npx skills add obra/superpowers -g -y
   ```

---

## The 4-Phase Execution Protocol

1. **Phase 1 — `RECON` (10ms `recon-stack.sh`, Blast-Radius, Skill Routing & Live Docs):** Run `recon-stack.sh` to lock stack/test/lint commands in ~10ms, check all callers (`rg "<symbol>"`) before changing exported signatures, trace bug root causes backward before touching code, load **1%**-relevant installed skills, close framework gaps via trust-gated `npx skills find` / `npx skills add -g -y`, and verify unfamiliar APIs against live docs.
2. **Phase 2 — `STRIKE` (Targeted-First Loop & Parallel Fan-Out):** Reproduce bugs with a failing targeted test first, fan out parallel worker subagents when changes span `>= 3` independent modules, clear the **Code Quality & Performance Bar**, and run only the `1–2s` targeted test file/case during edits.
3. **Phase 3 — `VERIFY` (5-Point Invariant Audit + `engez-verifier` + Full Suite):** Audit `git diff` against 5 bug classes (boundaries, cleanup/timeouts, concurrency/idempotency, caller blast radius, security), spawn the read-only **`engez-verifier`** subagent in parallel with the full `BATCH_VERIFY` suite on `>= 3`-file strikes, and trip a 3-pass circuit breaker if blocked.
4. **Phase 4 — `REPORT` (Ultra-compact):** `Changes`, `Scope`, `Perf` (`BEFORE -> AFTER` metrics on optimization tasks), `Checks`, `Flags`, and a dramatic `Verdict` matched to what actually happened.

---

## Repository Structure

```text
engez/
├── .antigravity-plugin/plugin.json   # Antigravity plugin manifest (Schema v1, v2.0.0)
├── .claude-plugin/
│   ├── plugin.json                   # Strict Claude Code plugin manifest
│   ├── marketplace.json              # Claude Code marketplace catalog
│   └── agents/                       # engez.md + read-only engez-verifier.md
├── .codex/agents/                    # engez.toml + read-only engez-verifier.toml
├── .opencode/agents/                 # engez.md (mode: all) + engez-verifier.md (mode: subagent)
├── .github/agents/engez.agent.md     # VS Code / GitHub Copilot Agent Mode
├── agents/                           # Antigravity engez.md + read-only engez-verifier.md
├── skills/engez/
│   ├── SKILL.md                      # Universal /engez ($engez) skill
│   └── scripts/recon-stack.sh        # ~10ms zero-dependency stack & verify detector
├── assets/logo.svg                   # 1:1 high-contrast badge
├── gemini-extension.json             # Gemini CLI extension manifest
├── scripts/install.sh                # Universal Bash installer (--antigravity/--claude/--codex/--opencode)
└── tests/validate.sh                 # Automated manifest, prompt parity, recon & installer test suite
```

## Running Tests

```bash
bash tests/validate.sh
```

## License

[MIT](./LICENSE) © [KHALgorithmX](https://github.com/KHALgorithmX)
