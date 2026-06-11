# Frontend Module Map

> Read by Gemini during Discovery. Keep this compact and up to date.
> Describe where things live so the Discovery Agent can map feature impact quickly.

<!-- TODO: Fill in after running scripts/setup.ps1. Example structure: -->

## Structure

- **API clients:** `[frontend-dir]/src/api/` — [how clients are organized]
- **Types:** `[frontend-dir]/src/types/` — [how types mirror backend DTOs]
- **Pages/Routes:** `[frontend-dir]/src/app/` — [routing convention]
- **Components:** `[frontend-dir]/src/components/` — [organization: by domain, by type, etc.]
- **Data fetching:** `[frontend-dir]/src/hooks/` — [React Query / SWR / other convention]
- **State:** [global state solution, if any]

## Feature areas

<!-- One entry per major user-facing area, mapping it to its routes/components -->

## [feature-area]

- **Routes:** [paths]
- **Main components:** [list]
- **API endpoints consumed:** [list]
