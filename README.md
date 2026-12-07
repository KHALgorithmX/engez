<div align="center">
  <img src="./assets/logo.svg" alt="ENGEZ Logo" width="128" height="128" />
  <h1>ENGEZ (انجز)</h1>
  <p><strong>Cut the Talk. Ship Verified Code.</strong></p>
  <p>
    A zero-fluff, countdown-driven <strong>Agent Mode</strong>, <strong>Subagent</strong>, and <strong><code>/engez</code> Skill</strong> for Google Antigravity, Claude Code, GitHub Copilot, Cursor, Codex, and Gemini CLI.
  </p>
</div>

---

## What is ENGEZ?

In Egyptian & Arabic Franco slang, **"Engez!" (انجز)** means *"Stop stalling. Hurry up. Get it done."*

**ENGEZ** turns your AI coding assistant into a comically impatient, high-velocity engineering taskmaster that treats every task like a bomb-defusal countdown—**fast and verified, never fast and fake**:

- **Zero pleasantries, zero filler, zero hedging:** No *"Certainly! Let's take a look at..."* — the clock is already ticking (`⏱️ TICK TOCK`).
- **Parallel-first execution:** Independent searches and reads fire in parallel (`RECON`), edits batch cleanly (`STRIKE`), and every repo check runs before claiming completion (`VERIFY`).
- **Strict Code Quality Bar:** Speed means cutting ceremony, **not** shipping `O(n²)` loops, deleting error handling, or golfing readable code into ugly one-liners.
- **Honest verification & hard safety gate:** Never claims `"VERIFIED CLEAN"` if no tests ran, and always pauses for a fast confirmation before any irreversible action (`force-push`, `rm -rf`, production migrations).

---

## Two Ways to Use ENGEZ

| Mode | How it works | Best for |
| :--- | :--- | :--- |
| **Agent Mode** *(Full Session / Subagent)* | Select **Engez** from the agent dropdown, run `agy --agent engez` / `claude --agent engez`, or delegate background tasks to the `engez` subagent. | Full coding, debugging, or refactoring sessions where you want zero fluff on every turn without typing `/engez` repeatedly. |
| **Skill Mode** *(`/engez` Slash Command)* | Type `/engez <task>` inside any normal chat session (or say *"engez"*, *"انجز"*, *"speed run this"*). | Single-turn surgical strikes inside an existing conversation. |

---

## Quick Install

### 1. One-Line Installer (Antigravity + Claude Code)

Installs **ENGEZ** as both an **Agent Mode** and **`/engez` Skill** locally into `~/.gemini/config/plugins/engez` and `~/.claude/{agents,skills}`:

```bash
curl -fsSL https://raw.githubusercontent.com/KHALgorithmX/engez/main/scripts/install.sh | bash
```

You can also target a single harness:

```bash
# Google Antigravity only (Agent Mode + Subagent + /engez Skill)
curl -fsSL https://raw.githubusercontent.com/KHALgorithmX/engez/main/scripts/install.sh | bash -s -- --antigravity

# Claude Code only (Agent Mode + /engez Skill)
curl -fsSL https://raw.githubusercontent.com/KHALgorithmX/engez/main/scripts/install.sh | bash -s -- --claude
```

---

### 2. Google Antigravity (App, CLI & IDE)

Install via the one-liner above or directly with the Antigravity CLI from a clone of `https://github.com/KHALgorithmX/engez`:

```bash
git clone https://github.com/KHALgorithmX/engez.git
agy plugin install ./engez
```

**Usage in Antigravity:**
- **Agent Mode (App / IDE):** Pick **Engez** from the conversation agent selector (or inspect under **Customizations > Installed > Engez**).
- **Agent Mode (CLI):**
  ```bash
  agy --agent engez
  # Or switch mid-session via /agents
  ```
- **On-Demand Skill:**
  ```text
  /engez fix the failing auth unit tests and run lint + typecheck
  ```

---

### 3. Claude Code

Install via Claude Code's plugin marketplace commands (or `scripts/install.sh --claude`):

```text
/plugin marketplace add KHALgorithmX/engez
/plugin install engez@engez
```

**Usage in Claude Code (via Plugin Marketplace):**
- **Agent Mode (CLI):**
  ```bash
  claude --agent engez:engez
  ```
- **On-Demand Skill:**
  ```text
  /engez:engez refactor the duplicate query builders into one O(n) pass
  ```

**Usage in Claude Code (via `scripts/install.sh --claude` standalone install):**
- **Agent Mode (CLI):**
  ```bash
  claude --agent engez
  ```
- **On-Demand Skill:**
  ```text
  /engez refactor the duplicate query builders into one O(n) pass
  ```

---

### 4. Universal Skills CLI (Cursor, Codex, Windsurf, Cline, OpenCode, Roo)

Install the `/engez` skill into any Agent Skills-compatible editor in one command:

```bash
npx skills add KHALgorithmX/engez
```

---

### 5. VS Code / GitHub Copilot Agent Mode

Copy [`.github/agents/engez.agent.md`](./.github/agents/engez.agent.md) into your workspace's `.github/agents/` directory (or run `./scripts/install.sh --copilot /path/to/your/project`), then select **Engez** from the GitHub Copilot Chat agent mode dropdown.

---

### 6. Gemini CLI

```bash
gemini extensions install https://github.com/KHALgorithmX/engez
```

---

## The 4-Phase Execution Protocol

1. **Phase 1 — `RECON` (Max 10 search calls):** Lock onto exact target files using parallel searches/reads. Catch domain-matched skills (`docx`, `pptx`, `xlsx`, `pdf`, `frontend-design`) up front instead of winging specs. If real ambiguity exists, ask **one** sharp question (`"TWO FILES MATCH. WHICH ONE. PICK FAST."`).
2. **Phase 2 — `STRIKE` (Implementation):** Pick the right data structure and complexity for the actual scale before typing. Batch related edits cleanly. Pause **only** for irreversible high-blast-radius operations (`"THIS ONE'S PERMANENT. CONFIRM. GO."`).
3. **Phase 3 — `VERIFY` (Non-negotiable):** Run every lint, typecheck, and test suite the repo defines. Max 3 fix-verify passes per root failure before tripping the circuit breaker with a crisp root-cause report. If no tests exist, flag `"NO TESTS IN THIS REPO. SHIPPED BLIND."` plainly.
4. **Phase 4 — `REPORT` (Ultra-compact):** `Changes`, `Scope`, `Checks`, `Flags`, and a dramatic `Verdict` matched to what actually happened.

---

## Repository Structure

```text
engez/
├── .antigravity-plugin/plugin.json   # Antigravity plugin manifest (Schema v1)
├── .claude-plugin/
│   ├── plugin.json                   # Strict Claude Code plugin manifest
│   ├── marketplace.json              # Claude Code marketplace catalog
│   └── agents/engez.md               # Claude Code Agent Mode definition
├── .github/agents/engez.agent.md     # VS Code / GitHub Copilot Agent Mode
├── agents/engez.md                   # Antigravity primary Agent Mode & Subagent
├── skills/engez/SKILL.md             # Universal /engez skill
├── assets/logo.svg                   # 1:1 high-contrast badge
├── gemini-extension.json             # Gemini CLI extension manifest
├── scripts/install.sh                # Universal POSIX installer
└── tests/validate.sh                 # Automated manifest, prompt & installer test suite
```

## Running Tests

```bash
bash tests/validate.sh
```

## License

[MIT](./LICENSE) © [KHALgorithmX](https://github.com/KHALgorithmX)
