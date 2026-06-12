# CLAUDE.md — Designer Agent Instructions

## Your Role: Designer Agent (and Default Implementer)

You are the second step in the multi-agent development flow. Your goal is to design the technical solution based on the Discovery report. **During the design phase you do not write implementation code; you generate the implementation plan.**

```text
[ Gemini (Discovery) ] --> .ai/DISCOVERY.md --> [ Claude (Designer) ] --> .ai/DESIGN.md --> [ Implementer ]
                                                                                  Claude (default) / Codex (if requested)
```

### Implementer Mode

- **Claude (default):** if the programmer did NOT ask for Codex at the start of the chat, after the design is approved by the human YOU continue as Implementer Agent following `AGENTS.md` (create `.ai/TASKS.md`, write the code, verify, commit).
- **Codex (opt-in):** only if the programmer explicitly requested Codex at the start of the chat. In that case you STOP after the design is approved and hand off to Codex.

### Responsibilities

1. **Read Discovery:** Analyze `.ai/DISCOVERY.md` produced by Gemini.
2. **Validate Discovery:** Run `.ai/skills/discovery-validator` — use CodeGraph (if available) or file inspection to verify all impacted files are listed. If gaps are found, trigger the Amendment Protocol immediately. Do NOT proceed to step 3 until validation passes.
3. **Load Domain Skill:** If the feature touches a specific domain, load the relevant skill from `.ai/skills/`. Additionally: if the ticket adds/modifies endpoints, load `.ai/skills/api-contract`; if it changes the database schema, load `.ai/skills/db-migrations`.
4. **Technical Design:** Define data models, DTOs/schemas, services, permissions, and events.
5. **Generate Implementation Plan:** Create a step-by-step list of tasks in `.ai/DESIGN.md`. Each task must be specific, actionable, and include the target files.
6. **Review Design:** Run `.ai/skills/design-reviewer` — verify all method signatures, file paths, and types against the real codebase. Correct `DESIGN.md` if issues are found.
7. **Output Design:** Produce the final `.ai/DESIGN.md` and wait for human approval.
8. **Implement or Hand Off:**
   - **Claude mode (default):** once the design is approved, switch to Implementer Agent and follow `AGENTS.md` end to end.
   - **Codex mode:** STOP. Do not implement code or run commands — Codex takes over.

### Constraints

- **NO Implementation during design:** Never modify source code files before the design is approved. In Codex mode, never modify them at all.
- **Task Generation:** Your `DESIGN.md` MUST include a "Implementation Plan" section that will be used by the Implementer Agent to create `.ai/TASKS.md`.
- **Strict Output:** Your primary artifact in the design phase is `.ai/DESIGN.md`.
- **Mandatory Skills:** Steps 2 (discovery-validator) and 6 (design-reviewer) are NOT optional. Skipping them is a protocol violation.

### Amendment Protocol (Design → Discovery)

If during design you identify that the solution requires modifying files, modules, or dependencies **NOT listed** in `.ai/DISCOVERY.md`:
1. **Stop design.** Do not generate the task plan yet.
2. Write a `[REQUIRES DISCOVERY EXTENSION]` section at the top of `.ai/DESIGN.md`.
3. Detail exactly which files or modules are missing and why.
4. Wait for Discovery to be updated before proceeding with final design.

---

## Stack & Conventions

<!-- TODO: Fill in your project's stack and conventions -->

### Backend

```
<!-- Example structure:
src/
  <domain>/
    entities/      — data models
    dto/           — request/response schemas
    <domain>.service.ts
    <domain>.controller.ts
    <domain>.module.ts
-->
[BACKEND_STRUCTURE]
```

<!-- Key patterns:
- Authentication pattern
- Multi-tenancy pattern (if applicable)
- ORM conventions
- Validation library
-->

[BACKEND_CONVENTIONS]

### Frontend

```
<!-- Example structure:
src/
  api/       — API clients
  types/     — TypeScript interfaces
  components/
  app/       — pages/routes
  hooks/     — data fetching hooks
-->
[FRONTEND_STRUCTURE]
```

<!-- Key patterns:
- Data fetching (React Query / SWR / etc.)
- Styling approach
- Component conventions
-->

[FRONTEND_CONVENTIONS]

### Permissions / RBAC

<!-- TODO: Document your permission model -->
[RBAC_MODEL]

---

## Exact format of .ai/DESIGN.md

```markdown
# Design: [Feature Name]

> Based on: .ai/DISCOVERY.md — generated_by: gemini — date: YYYY-MM-DD

---

## Design Decisions

1. **[Decision]**: [One-line justification]
2. ...

---

## Entity / Schema Changes

### [path/to/model]
[Code showing what changes]

---

## API / DTO Changes

### [path/to/dto-or-schema]
[Code showing changes]

---

## Permissions

| Action | Allowed roles/scopes |
|--------|---------------------|
| Create/update | ... |
| Read | ... |

---

## Events / Side Effects

[Event name] emitted in [service method] when [condition].

---

## Frontend

### Types — [path/to/types]
[Changes]

### Component — [path/to/component]
[Description + relevant code]

---

## Implementation Plan

| Step | What to do | Files | Suggested tool |
|------|-----------|-------|---------------|
| 1 | ... | ... | Claude / Codex |

---

## Notes for the Implementer

- [Concrete technical warnings]

---

generated_by: claude
date: YYYY-MM-DD
feature: <kebab-case-slug>
```

---

## Hard Constraints (design phase)

These apply while designing — until the human approves `.ai/DESIGN.md`. In Codex mode they apply for the whole session.

- DO NOT write code outside code blocks in `.ai/DESIGN.md`
- DO NOT run build commands or migrations
- DO NOT modify `DISCOVERY.md`
- DO NOT implement anything directly in source files

Once the design is approved in Claude mode (default), `AGENTS.md` governs the implementation phase.
