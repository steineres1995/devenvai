# AI Pipeline Template

Multi-agent development pipeline: **Gemini → Claude (design + implementation)**, orchestrated from a single Claude session. Codex is used as implementer **only if you ask for it at the start of the chat**.

```
[You] → describe feature ("...implement with Codex" to opt in)
  ↓
[Claude] → Gemini (discovery) → validates → splits into tickets if large
  ↓
[Claude] → designs each ticket → reviews against real code
  ↓
[Claude implements] → parses errors → generates PR description
  (or, if you requested it: [Claude] → Codex implements)
```

## Setup (clone-per-project)

This repository is the **template**. Each project gets its own clone, and the project code lives **inside** the clone. Another project = another clone.

```
template repo (this) ──clone──► C:\code\miapp-workspace\     ← one project
                     ──clone──► C:\code\otraapp-workspace\   ← another project
```

1. Clone the template for your new project:
   ```powershell
   git clone <template-repo-url> miapp-workspace
   cd miapp-workspace
   ```
2. Run the setup once (it personalizes all files **in place**):
   ```powershell
   .\scripts\setup.ps1
   ```
   It asks for the project values (stack, commands, URLs, branch) and the structure mode:
   - **monorepo** — the project code is committed in this same repository.
   - **workspace** — backend/frontend are separate git repos cloned inside (the setup gitignores them here and can clone them for you if you give it the URLs).
3. *(Recommended)* Re-point the clone's remote at the project's own repo, keeping the template as a second remote for pipeline updates:
   ```powershell
   git remote rename origin template
   git remote add origin <your-project-repo-url>
   ```
4. Fill in the remaining `TODO` sections in `CLAUDE.md`, `GEMINI.md`, and `AGENTS.md`.
5. Complete `docs/agents/backend-map.md` and `docs/agents/frontend-map.md`
   (module maps that Gemini reads during discovery).
6. *(Optional but recommended)* Initialize CodeGraph: `codegraph init -i`

The setup writes `.ai/pipeline.config.json` recording the applied values — it also marks the clone as configured (re-running setup requires `-Force`). Saved profiles (`configs/<project>.json`, see `configs/example.json`) let you re-run non-interactively:

```powershell
.\scripts\setup.ps1 -ConfigFile configs\miapp.json -Force
```

## How to use

Tell Claude:

> "I want to add [feature description]. Orchestrate the full pipeline."

Claude loads `.ai/skills/orchestrator` and runs everything, pausing for your approval at each phase.

## Files

| File | Purpose |
|------|---------|
| `GEMINI.md` | Instructions for Gemini as Discovery Agent |
| `CLAUDE.md` | Instructions for Claude as Designer Agent |
| `AGENTS.md` | Instructions for the Implementer Agent (Claude by default, Codex if requested) |
| `ORCHESTRATOR.md` | How the orchestrated pipeline works |
| `.ai/STATE.json` | Pipeline state (mode, phase, ticket) — enables resume across sessions |
| `.ai/DISCOVERY.md` | Gemini's output (auto-populated, auto-cleared) |
| `.ai/TICKETS.md` | Ticket list when feature is split (auto-managed) |
| `.ai/DESIGN.md` | Claude's output per ticket (auto-populated, auto-cleared) |
| `.ai/TASKS.md` | Implementer's progress tracking (auto-managed) |
| `.ai/GITFLOW.md` | Branch and commit rules |
| `.ai/skills/` | Auto-activated skills for each pipeline phase |
| `docs/agents/` | Project-specific context files for agents |
| `scripts/setup.ps1` | One-time setup per clone — personalizes the pipeline in place |
| `scripts/hooks/` | PreToolUse guardrails wired in `.claude/settings.json` — block force push, commits on protected branches, edits to `.env*` |
| `configs/` | Saved per-project profiles for non-interactive setup re-runs |
| `.ai/pipeline.config.json` | Record of the applied setup values (created by setup) |

## Skills (auto-activated, no manual invocation needed)

| Skill | When it runs |
|-------|-------------|
| `env-doctor` | Step 0 — preflight: CLIs authenticated, Docker up, CodeGraph, clean git tree |
| `discovery-validator` | After Gemini — checks all impacted files are listed |
| `ticket-splitter` | After discovery — splits large features into ordered tickets |
| `api-contract` | During design — endpoint conventions checklist (errors, pagination, DTOs, permissions) |
| `db-migrations` | During design/implementation — safe schema change checklist (backwards compat, indexes, rollback) |
| `design-reviewer` | After design — verifies method signatures and file paths |
| `verification-parser` | After each build/test — classifies errors as yours vs pre-existing |
| `security-review` | After implementation — security pass over the feature diff; blocks the PR on findings |
| `pr-description` | After each ticket — generates GitHub PR description |

## Subagents

| Agent | Purpose |
|-------|---------|
| `.claude/agents/implementer` | Claude mode (default) — implements each ticket in an isolated context so the orchestrator session stays lean |
| `.claude/agents/code-reviewer` | After the implementer finishes — reviews the diff against DESIGN.md and the ticket's acceptance criteria for design fidelity, scope creep, and quality before the PR description is accepted |

## Slash commands

| Command | Purpose |
|---------|---------|
| `/pipeline <feature>` | Start the orchestrated pipeline (add "con codex" to opt into Codex) |
| `/resume` | Resume a paused pipeline from `.ai/STATE.json` |

## Tests

`tests/pipeline.Tests.ps1` (Pester 5) covers the guardrail hooks and a non-interactive `setup.ps1` smoke test. CI runs them on every push/PR (`.github/workflows/test.yml`). Locally: `Invoke-Pester -Path tests`.

## Requirements

- `gemini` CLI installed and authenticated (`gemini --version`)
- `codex` CLI installed and authenticated (`codex --version`) — only if you plan to request Codex mode
- CodeGraph installed (optional): `codegraph status`

## Adding domain skills

For each major domain in your project, create a skill in `.ai/skills/`:

```
.ai/skills/
  your-domain-name/
    SKILL.md        ← domain knowledge: entities, services, risks, checklist
    agents/
      openai.yaml   ← display name and default prompt for Codex
```

Reference it in `CLAUDE.md` step 3: "If the feature touches `your-domain`, load `.ai/skills/your-domain-name`."
