# ORCHESTRATOR.md — AI Pipeline Orchestrated from Claude

Claude acts as the central agent. It invokes Gemini and Codex as subprocesses. It evaluates feature complexity and splits into tickets if necessary. Human approval checkpoints exist between each phase.

```text
[User] → describes feature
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
  [Claude] → codex → .ai/TASKS.md + code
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
| `.ai/DISCOVERY.md` | Gemini | Feature impact and risks |
| `.ai/TICKETS.md` | Claude (splitter) | Ordered ticket list if feature is large |
| `.ai/DESIGN.md` | Claude | Technical plan for the current ticket |
| `.ai/TASKS.md` | Codex | Implementation step tracking |

## Auto-activated Skills

| Skill | When |
|-------|------|
| `discovery-validator` | After Discovery — validates coverage |
| `ticket-splitter` | After Checkpoint 1 — evaluates complexity and splits |
| `design-reviewer` | After Design — verifies signatures and paths |
| `verification-parser` | After each Codex verification — classifies errors |
| `pr-description` | After each ticket — generates GitHub PR description |

## Agent Instruction Files

| Agent | File |
|-------|------|
| Gemini | `GEMINI.md` |
| Claude | `CLAUDE.md` |
| Codex  | `AGENTS.md` |

## Requirements

- `gemini` CLI installed and authenticated
- `codex` CLI installed and authenticated  
- Build toolchain available
- CodeGraph initialized (`codegraph status`) — optional but recommended

## Resuming a Paused Pipeline

If `.ai/TICKETS.md` exists with `PENDING` tickets, Claude can resume:

> "Resume the pipeline — continue with the next pending ticket."

Claude reads `TICKETS.md`, finds the first `PENDING` ticket, and starts from Step 2 (Design).
