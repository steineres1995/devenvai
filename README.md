# AI Pipeline Template

Multi-agent development pipeline: **Gemini → Claude → Codex**, orchestrated from a single Claude session.

```
[You] → describe feature
  ↓
[Claude] → Gemini (discovery) → validates → splits into tickets if large
  ↓
[Claude] → designs each ticket → reviews against real code
  ↓
[Claude] → Codex (implements) → parses errors → generates PR description
```

## Setup

This folder is a **reusable template**: it is never modified by the installer. You install it into each project, and each project gets its own personalized copy.

1. From the template folder, run the installer pointing at your project:
   ```powershell
   .\scripts\setup.ps1 -TargetDir C:\code\miapp
   ```
   It asks for the project values (stack, commands, URLs, branch), copies the pipeline files into the target, and applies the personalization **there**.
2. At the end, accept saving the answers as a profile (`configs/<project>.json`). To reinstall or update that project later, no retyping needed:
   ```powershell
   .\scripts\setup.ps1 -TargetDir C:\code\miapp -ConfigFile configs\miapp.json -Force
   ```
   See `configs/example.json` for the profile format — you can also write profiles by hand, one per project/environment.
3. In the **target project**, fill in the remaining `TODO` sections in `CLAUDE.md`, `GEMINI.md`, and `AGENTS.md`.
4. Complete `docs/agents/backend-map.md` and `docs/agents/frontend-map.md` in the target
   (module maps that Gemini reads during discovery).
5. *(Optional but recommended)* Initialize CodeGraph in the target: `codegraph init -i`

Each install writes `.ai/pipeline.config.json` in the target recording which values were applied and when.

## How to use

Tell Claude:

> "I want to add [feature description]. Orchestrate the full pipeline."

Claude loads `.ai/skills/orchestrator` and runs everything, pausing for your approval at each phase.

## Files

| File | Purpose |
|------|---------|
| `GEMINI.md` | Instructions for Gemini as Discovery Agent |
| `CLAUDE.md` | Instructions for Claude as Designer Agent |
| `AGENTS.md` | Instructions for Codex as Implementer Agent |
| `ORCHESTRATOR.md` | How the orchestrated pipeline works |
| `.ai/DISCOVERY.md` | Gemini's output (auto-populated, auto-cleared) |
| `.ai/TICKETS.md` | Ticket list when feature is split (auto-managed) |
| `.ai/DESIGN.md` | Claude's output per ticket (auto-populated, auto-cleared) |
| `.ai/TASKS.md` | Codex's progress tracking (auto-managed) |
| `.ai/GITFLOW.md` | Branch and commit rules |
| `.ai/skills/` | Auto-activated skills for each pipeline phase |
| `docs/agents/` | Project-specific context files for agents |
| `scripts/setup.ps1` | Installer — copies and personalizes the template into a target project |
| `configs/` | Saved per-project profiles for non-interactive reinstalls |

## Skills (auto-activated, no manual invocation needed)

| Skill | When it runs |
|-------|-------------|
| `discovery-validator` | After Gemini — checks all impacted files are listed |
| `ticket-splitter` | After discovery — splits large features into ordered tickets |
| `design-reviewer` | After design — verifies method signatures and file paths |
| `verification-parser` | After each build/test — classifies errors as yours vs pre-existing |
| `pr-description` | After each ticket — generates GitHub PR description |

## Requirements

- `gemini` CLI installed and authenticated (`gemini --version`)
- `codex` CLI installed and authenticated (`codex --version`)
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
