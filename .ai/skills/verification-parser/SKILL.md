---
name: verification-parser
description: Parse verification command output (lint/build/test) and classify errors as pre-existing vs caused by the current feature. Automatically run after each verification step in the implementation flow.
---

# Verification Parser

Ejecutar después de cada comando de verificación (`lint`, `build`, `test`). El objetivo es distinguir errores que existían antes del PR de errores introducidos por la implementación actual.

## Entrada

El output completo del comando de verificación ejecutado. Ejemplo:
```
[FRONTEND_LINT_CMD]
[BACKEND_BUILD_CMD]
[BACKEND_TEST_CMD]
```

## Pasos

### 1. Capturar la lista de archivos modificados por la feature actual

```bash
git diff --name-only HEAD~1..HEAD
# O si hay múltiples commits (ajustar la rama base si .ai/GITFLOW.md define otra):
git diff --name-only origin/develop..HEAD
```

### 2. Clasificar cada error del output

Para cada error en el output de verificación:

**Error causado por la feature actual** si:
- El archivo donde ocurre el error está en la lista de archivos modificados
- El error hace referencia a un símbolo, tipo, o import que fue modificado en esta feature

**Error pre-existente** si:
- El archivo donde ocurre el error NO está en la lista de archivos modificados
- El error existía en commits anteriores a esta feature

### 3. Generar el reporte de clasificación

```
## Resultado de verificación: [COMANDO]

### ❌ Errores causados por esta feature (BLOQUEANTE)
- `src/archivo-modificado.ts:42` — [mensaje de error]
  → Requiere corrección antes de continuar.

### ⚠️ Errores pre-existentes (NO BLOQUEANTE para este PR)
- `src/otro-archivo.tsx:218` — [mensaje de error]
  → Existía antes de esta feature. No es responsabilidad de este PR.

### ✅ Checks pasando
- [lista de checks sin errores]

## Veredicto
[BLOQUEADO — hay errores causados por la feature] 
o
[APROBADO — solo errores pre-existentes o sin errores]
```

## Comportamiento según veredicto

**BLOQUEADO:** Activar el Protocolo de Bloqueo definido en `AGENTS.md`:
- Marcar el paso en `TASKS.md` como `[ ] Bloqueado`
- Documentar el error exacto con etiqueta `[REQUIERE REVISIÓN DE DISEÑO]`
- No avanzar con pasos dependientes

**APROBADO:** Continuar con el siguiente paso del plan. Documentar errores pre-existentes en la sección "Errores pre-existentes conocidos" de `TASKS.md` para que aparezcan en la descripción del PR.

## Regla crítica

Nunca marcar un paso como bloqueado por errores en archivos que la feature no tocó.
El foco es exclusivamente en el delta introducido por los commits actuales.
