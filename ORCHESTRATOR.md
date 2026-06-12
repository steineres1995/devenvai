# ORCHESTRATOR.md — AI Pipeline Orchestrated from Claude

Claude acts as the central agent. It invokes Gemini for discovery, evaluates feature complexity, splits into tickets if necessary, designs each ticket, and **implements it by default**. Codex is only used as implementer if the programmer requests it **at the start of the chat** (e.g. "use Codex for implementation"). Human approval checkpoints exist between each phase.

## Implementer Mode

| Mode | When | Who implements |
|------|------|----------------|
| **Claude (default)** | The programmer did not mention Codex at the start of the chat | Claude designs AND implements (creates `.ai/TASKS.md` and writes code following `AGENTS.md`) |
| **Codex (opt-in)** | The programmer explicitly asks for Codex at the start of the chat | Claude designs, then hands off to `codex` CLI for implementation |

The mode is fixed at the start of the session and applies to all tickets of the feature.

```text
[User] → describes feature (optionally: "implement with Codex")
    ↓
[Claude] → gemini --yolo → .ai/DISCOVERY.md
    ↓
⏸ Checkpoint 1: human approves discovery
    ↓
[Claude] evaluates complexity → ticket-splitter
    ↓
Large feature? → YES → .ai/TICKETS.md
              → NO  → single ticket
    ↓
⏸ Checkpoint 2: human approves tickets (if split)
    ↓
For each ticket:
  [Claude] → designs → .ai/DESIGN.md
  ⏸ Checkpoint: human approves design
  [Claude implements] → .ai/TASKS.md + code   (default)
    — or, if Codex mode → [Claude] → codex → .ai/TASKS.md + code
  [Claude] → PR description
  ⏸ Checkpoint: continue to next ticket?
    ↓
[Claude] cleans .ai/ when all tickets are done
```

## How to Start

Describe the feature to Claude directly:

> "I want to add [description]. Orchestrate the full pipeline."

Claude loads `.ai/skills/orchestrator` and takes control.

## Coordination Files

| File | Written by | Purpose |
|------|-----------|---------|
| `.ai/STATE.json` | Claude (orchestrator) | Pipeline state: active feature, implementer mode, phase, current ticket — enables resume across sessions |
| `.ai/DISCOVERY.md` | Gemini | Feature impact and risks |
| `.ai/TICKETS.md` | Claude (splitter) | Ordered ticket list if feature is large |
| `.ai/DESIGN.md` | Claude | Technical plan for the current ticket |
| `.ai/TASKS.md` | Implementer (Claude by default, Codex if requested) | Implementation step tracking |

## Auto-activated Skills

| Skill | When |
|-------|------|
| `env-doctor` | Step 0 — preflight check of CLIs, Docker, CodeGraph, git state |
| `discovery-validator` | After Discovery — validates coverage |
| `ticket-splitter` | After Checkpoint 1 — evaluates complexity and splits |
| `design-reviewer` | After Design — verifies signatures and paths |
| `verification-parser` | After each implementer verification — classifies errors |
| `pr-description` | After each ticket — generates GitHub PR description |

## Agent Instruction Files

| Agent | File |
|-------|------|
| Gemini | `GEMINI.md` |
| Claude | `CLAUDE.md` |
| Implementer (Claude or Codex) | `AGENTS.md` |

## Requirements

- `gemini` CLI installed and authenticated
- `codex` CLI installed and authenticated — only if you plan to request Codex mode
- Build toolchain available
- CodeGraph initialized (`codegraph status`) — optional but recommended

## Resuming a Paused Pipeline

If `.ai/STATE.json` has `active: true`, Claude can resume:

> "Resume the pipeline — continue with the next pending ticket."

Claude reads `STATE.json` (which records the phase, current ticket, and implementer mode — the mode is NOT re-decided on resume), cross-checks `TICKETS.md`, and continues from where the pipeline paused.

## Guardrail Hooks

`.claude/settings.json` ships with `PreToolUse` hooks that enforce the hard rules deterministically — even if an agent forgets them:

| Hook | Blocks |
|------|--------|
| `scripts/hooks/guard-git.ps1` | Force push; push/merge/commit on `main`/`master`/`develop` (merges belong to the human via PR) |
| `scripts/hooks/guard-files.ps1` | Edits to `.env*` files (secrets) |

A blocked call returns the reason to the agent so it can adjust.

Escape hatch (one-shot): creating the marker file `.ai/guard-allow` lets the next guarded git command through — the guard deletes the marker as it allows it. Agents may create it **only** when the human explicitly ordered that exact operation in the conversation, and must say so. Useful for maintaining the template repo itself, where `master` is the working branch. (`.ai/guard-allow` is gitignored.)
