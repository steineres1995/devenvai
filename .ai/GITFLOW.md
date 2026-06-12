# GitFlow — Referencia rapida para [PROJECT_NAME]

---

## Diagrama del flujo

```
main       ──────────────────────────────────────────────────► produccion
              ▲                                      ▲
              │ merge via release/*                  │ merge via hotfix/*
              │                                      │
develop    ───┼──────────────────────────────────────┼───────► integracion
              ▲           ▲              ▲
              │ PR humano │ PR humano    │ PR humano
              │           │             │
feature/   ───┘     feature/      feature/
mi-feature-         mi-feature-   otra-feature
backend             frontend
  │                   │
  │ Implementador     │ Implementador
  │ commitea          │ commitea
  ▼                   ▼
  commits atomicos    commits atomicos
  Conventional        Conventional
  Commits             Commits
```

**Regla de orden para sub-features con dependencia:**
`feature/mi-feature-backend` → merge a develop → `feature/mi-feature-frontend` → merge a develop.
El frontend no debe mergearse antes que el backend del que depende.

---

## Reglas de oro

1. **El implementador (Claude o Codex) solo commitea en `feature/*`.**
   Nunca en `main`, nunca en `develop`.

2. **El humano hace el PR de `feature/*` → `develop`.**
   El implementador no ejecuta `git merge` ni `git push` a ramas de integracion.

3. **El humano hace el PR de `develop` → `main` via `release/*`.**
   La rama `release/vX.Y.Z` es el punto de congelamiento antes de produccion.

4. **Nunca commitear directo a `main` ni `develop`.**
   Aunque sea un cambio de una linea. Sin excepcion.

5. **Usar rebase, no merge, para actualizar una feature con cambios de develop.**
   ```bash
   git fetch origin
   git rebase origin/develop
   ```
   Mantiene la historia lineal y facilita el review del PR.

---

## Conventional Commits — resumen

| Prefijo | Cuando usarlo | Ejemplo |
|---------|--------------|---------|
| `feat(modulo)` | Nueva funcionalidad | `feat(auth): add refresh token rotation` |
| `fix(modulo)` | Correccion de bug | `fix(users): reject empty display name` |
| `refactor(modulo)` | Refactor sin cambio de comportamiento | `refactor(api): extract pagination helper` |
| `test(modulo)` | Agregar o corregir tests | `test(auth): add e2e for token expiry` |
| `docs(modulo)` | Documentacion | `docs(ai): update DESIGN.md with traceability decision` |

**Regla:** un commit = un paso del plan. No agrupar el paso 1 y el paso 2 en el mismo commit.
Si un paso requiere varios archivos, van todos en el mismo commit del paso.

---

## Comandos git de referencia para el implementador

```bash
# Ver en que rama estas
git branch

# Crear rama feature nueva
git checkout -b feature/nombre-descriptivo

# Ver cambios antes de commitear
git status
git diff

# Commit atomico con mensaje Conventional
git add [backend-dir]/src/users/entities/user.entity.ts
git commit -m "feat(users): add displayName column to User entity"

# Actualizar feature con cambios de develop (preferir sobre merge)
git fetch origin
git rebase origin/develop

# Ver historial de commits de la rama actual
git log --oneline origin/develop..HEAD
```
