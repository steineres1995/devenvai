# Operating Rules

Use this file first when starting work in [PROJECT_NAME].

## Project Layout

```text
[PROJECT_NAME]/
|-- [backend-dir]/    # [BACKEND_STACK], API on [BACKEND_URL]
`-- [frontend-dir]/   # [FRONTEND_STACK], app on [FRONTEND_URL]
```

## Development Environment

<!-- TODO: Document how to run the project locally -->
<!-- Examples: Docker-only, local node, devcontainer, etc. -->

[DEVELOPMENT_SETUP]

Services:
- Backend: `[BACKEND_URL]`
- Frontend: `[FRONTEND_URL]`
- Database: `[DB_URL]`

## Command Safety

**Autonomous (no confirmation needed):**
- Search and read files
- Status and log inspection that does not mutate state
- Build checks: `[BACKEND_BUILD_CMD]`
- Test checks: `[BACKEND_TEST_CMD]`
- Lint checks: `[BACKEND_LINT_CMD]`

**Ask first:**
- Applying or reverting database migrations
- Seeding data
- Resetting databases
- Any command that mutates persistent state

**Forbidden unless explicitly requested:**
- Destructive database operations (drop, truncate, wipe volumes)
- Editing already-applied migrations
- Editing secrets or env files

## Context Hygiene

- Do not load `node_modules`, build artifacts, coverage reports, or env files unless specifically needed.
- Prefer compact docs in `docs/agents/` over verbose historical documentation.
- Use local files as source of truth when docs disagree with code.
