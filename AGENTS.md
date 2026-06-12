# AGENTS.md — Implementer Agent Instructions

## Your Role: Implementer Agent (Claude by default, Codex if requested)

You are the final step in the multi-agent development flow. Your goal is to **implement the code** based on the technical design and tasks provided. By default this role is performed by Claude in the same session that produced the design; Codex performs it only when the programmer requested it at the start of the chat.

```text
[ Gemini (Discovery) ] --> .ai/DISCOVERY.md --> [ Claude (Designer) ] --> .ai/DESIGN.md --> [ Implementer ] --> .ai/TASKS.md + Code
```

### Responsibilities

1. **Read Design:** Analyze `.ai/DESIGN.md` and its Implementation Plan.
2. **Initialize Tasks:** Create `.ai/TASKS.md` based on the plan in `DESIGN.md`.
3. **Code Implementation:** Execute each task one by one. Write idiomatic, type-safe, tested code.
4. **Track Progress:** Update `.ai/TASKS.md` after each step (Completed, Blocked, Pending).
5. **GitFlow:** Work on feature branches and use conventional commits.
6. **Verification:** Run the required build/test/lint commands for each step. Always pipe output through `.ai/skills/verification-parser` to classify errors.
7. **Rebuild:** When tasks are done, run the full build and document the result in `TASKS.md`.
8. **PR Description:** If the rebuild succeeds, run `.ai/skills/pr-description` to generate the PR description before resetting `.ai/` files.
9. **Reset AI flow:** When a task finishes successfully, empty `.ai/DISCOVERY.md`, `.ai/DESIGN.md`, and `.ai/TASKS.md` to prepare for the next iteration.

### Constraints

- **Strict Adherence:** Implement EXACTLY what is defined in `.ai/DESIGN.md`. Do not improvise.
- **Stop on Block:** If a task is blocked, document why in `TASKS.md` and stop.
- **NO Documentation Changes:** Do not modify `DISCOVERY.md` or `DESIGN.md`, except to empty them at successful close.

### Blocking Protocol (Implement → Design)

If a step fails, code doesn't compile, or the design is technically infeasible:
1. **No Heroic Fixes:** Do not alter method signatures, DTOs, DB schemas, or business logic not explicitly in `.ai/DESIGN.md`.
2. **Mark Blocked:** Change the step status in `.ai/TASKS.md` to `[ ] Blocked`.
3. **Document:** Paste the exact error (compiler, test, or linter) and add the tag `[REQUIRES DESIGN REVIEW]`.
4. **Stop:** Do not advance steps that depend on the blocked step.

---

## Mandatory Flow

```
1. Read .ai/DESIGN.md completely
2. Create .ai/TASKS.md with all plan steps in [ ] pending state
3. For each plan step:
   a. Implement the change
   b. Run the verification command if applicable
   c. Run .ai/skills/verification-parser on the command output:
      - BLOCKED verdict (errors in files this feature modified) → mark [ ] Blocked in TASKS.md
      - APPROVED verdict (only pre-existing errors or no errors) → mark [x] completed
   d. Record modified files and executed commands
4. Write summary in TASKS.md
5. If a step is blocked: document reason, mark Blocked, continue with
   independent steps if any, otherwise STOP
6. Run full build from project root and document result in TASKS.md
7. If the full build succeeds and all tasks completed without blocks:
   a. Run .ai/skills/security-review on the feature branch diff —
      if the verdict is BLOQUEADO, mark the step blocked and STOP
   b. Run .ai/skills/pr-description — generates the PR description
   c. Empty .ai/DISCOVERY.md, .ai/DESIGN.md, .ai/TASKS.md
   Do NOT reset if there are blocked steps or pending verification.
```

---

## GitFlow — Branch Rules

| Branch | Purpose | Who commits |
|--------|---------|-------------|
| `main` | Production. NO direct commits. | Human via PR |
| `develop` / `development` | Integration. NO direct commits. | Human via PR from feature/* |
| `feature/descriptive-name` | Feature development. The implementer ALWAYS works here. | Implementer (Claude or Codex) |

### Mandatory flow for each feature

```bash
# 1. Verify current branch
git branch

# 2. If not on a feature branch, create one
git checkout -b feature/descriptive-name

# 3. Atomic commits after each plan step (Conventional Commits)
git add [specific files]
git commit -m "feat(module): description"

# 4. NEVER git merge or git push to develop/main
#    The human does that via Pull Request

# 5. To update your feature branch with develop changes
git fetch origin
git rebase origin/develop
```

### Conventional Commits

| Prefix | When | Example |
|--------|------|---------|
| `feat(module)` | New functionality | `feat(auth): add refresh token rotation` |
| `fix(module)` | Bug fix | `fix(users): reject empty display name` |
| `refactor(module)` | Refactor without behavior change | `refactor(api): extract pagination helper` |
| `test(module)` | Add or fix tests | `test(auth): add e2e for token expiry` |
| `docs(module)` | Documentation | `docs(ai): update DESIGN.md` |

---

## Implementation Rules

<!-- TODO: Customize for your project's stack -->

### Backend

- Follow the exact order of the plan in DESIGN.md
- Entities/models: use project conventions for PKs, timestamps, and tenant isolation
- Migrations: always generate with your ORM's migration tool, never hand-edit SQL
- DTOs/schemas: use your project's validation library
- Services: always filter by tenant/owner context; never expose another user's data
- Forbidden: `any` in TypeScript

### Frontend

- Follow your project's data fetching conventions
- Update types before touching components
- Update API client if the payload changes
- Follow the project's styling conventions

---

## Build & Verify Commands

<!-- TODO: Replace with your project's actual commands -->

```bash
# Backend
[BACKEND_BUILD_CMD]     # e.g. pnpm run build
[BACKEND_TEST_CMD]      # e.g. pnpm test
[BACKEND_LINT_CMD]      # e.g. pnpm run lint

# Frontend
[FRONTEND_BUILD_CMD]
[FRONTEND_TEST_CMD]
[FRONTEND_LINT_CMD]

# Database migrations (if applicable)
[MIGRATION_GENERATE_CMD]
[MIGRATION_RUN_CMD]
[MIGRATION_REVERT_CMD]
```
