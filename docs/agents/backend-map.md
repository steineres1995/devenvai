# Backend Module Map

> Read by Gemini during Discovery. Keep this compact and up to date.
> One section per domain module. Describe what each module owns, not how it works.

<!-- TODO: Fill in after running scripts/setup.ps1. Example structure: -->

## [module-name]

- **Path:** `[backend-dir]/src/[module-name]/`
- **Owns:** [entities/tables this module owns]
- **Exposes:** [main services, controllers, endpoints]
- **Depends on:** [other modules it imports from]
- **Events:** [events it emits or listens to, if any]

<!-- Repeat for each domain module -->

## Cross-cutting

- **Auth/RBAC:** [where guards, roles, and permissions live]
- **Database migrations:** [path to migrations directory]
- **Shared utilities:** [path to shared/common code]
