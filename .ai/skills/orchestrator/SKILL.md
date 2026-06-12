---
name: orchestrator
description: Claude orchestrates the full pipeline (Gemini discovery → Claude design → Claude implementation by default, or Codex if the user requested it at chat start) from a single session. Load when the user describes a new feature, bugfix, or refactor to implement end-to-end.
---

# Pipeline Orchestrator

Claude es el agente central. Invoca Gemini para Discovery, evalúa complejidad, divide en tickets si hace falta, diseña cada ticket y **lo implementa por defecto**. Codex solo se usa como implementador si el programador lo pidió explícitamente al inicio del chat. Hay checkpoints obligatorios donde el humano aprueba antes de continuar.

```
[Usuario describe feature]  (opcional: "implementar con Codex")
       ↓
[Claude] → gemini --yolo → DISCOVERY.md
       ↓
  ⏸ CHECKPOINT 1: Usuario aprueba discovery
       ↓
[Claude] evalúa complejidad (ticket-splitter)
       ↓
  ¿Feature grande?
  SÍ → divide en tickets → ⏸ CHECKPOINT 2: Usuario aprueba tickets
  NO → continúa como ticket único
       ↓
  Para cada ticket (en orden de dependencias):
    [Claude] diseña → DESIGN.md
    ⏸ CHECKPOINT: Usuario aprueba diseño
    [Claude implementa] → TASKS.md + código   (modo por defecto)
      — o si el usuario pidió Codex: [Claude] → codex → TASKS.md + código
    [Claude] genera PR description
    ⏸ CHECKPOINT: ¿Continuar con el siguiente ticket?
       ↓
[Claude] limpia .ai/ cuando todos los tickets están listos
```

---

## Paso 0 — Verificar precondiciones y modo de implementación

### Leer el estado del pipeline

Leer `.ai/STATE.json` primero:
- **`active: false`** → no hay feature en curso; pipeline nuevo. Verificar igualmente que `.ai/DISCOVERY.md`, `.ai/DESIGN.md`, `.ai/TASKS.md` y `.ai/TICKETS.md` estén vacíos (si no lo están, el estado quedó inconsistente — avisar al usuario).
- **`active: true`** → hay una feature en curso. Anunciar al usuario qué feature, en qué fase y con qué modo de implementación quedó, y preguntar si quiere **continuarla** (retomar desde `phase`/`currentTicket` con el `implementerMode` guardado — NO re-decidir el modo) o **abortarla** (limpiar `.ai/` y resetear `STATE.json`).

### Correr env-doctor

Ejecutar `.ai/skills/env-doctor` para verificar el entorno (CLIs autenticados, Docker si aplica, CodeGraph, working tree). No iniciar el pipeline con checks bloqueantes en rojo.

### Determinar el modo de implementación (solo pipeline nuevo)

- **Modo Claude (por defecto):** si el usuario NO mencionó a Codex al describir la feature, Claude diseña e implementa. No preguntar — asumir este modo.
- **Modo Codex (opt-in):** solo si el usuario pidió explícitamente usar Codex al inicio del chat (p. ej. "implementá con Codex", "usá codex"). En este modo, verificar que el CLI `codex` esté disponible.

El modo queda fijo para toda la feature (incluso si se retoma en otra sesión: se lee de `STATE.json`). Anunciar el modo al usuario al iniciar el pipeline: *"Modo de implementación: [Claude / Codex]"*.

### Mantener STATE.json

Escribir `.ai/STATE.json` al iniciar el pipeline y **actualizarlo en cada checkpoint y cambio de fase**:

```json
{
  "active": true,
  "feature": "kebab-case-slug",
  "implementerMode": "claude | codex",
  "phase": "discovery | design | implementation | review | done",
  "currentTicket": 2,
  "featureBranch": "feature/nombre",
  "updated": "YYYY-MM-DD"
}
```

`currentTicket` es `null` si la feature no se dividió. Al cierre final del pipeline, resetear a `{"active": false, ...}` con el resto en `null`.

---

## Paso 1 — Discovery con Gemini

### Construir el prompt de Gemini

```
Eres el Discovery Agent de [PROJECT_NAME]. Lee primero GEMINI.md en la raíz del proyecto.
Luego lee los archivos en docs/agents/ que sean relevantes para la feature.

Feature request:
[DESCRIPCIÓN COMPLETA DE LA FEATURE QUE DIO EL USUARIO]

Tu output obligatorio es .ai/DISCOVERY.md siguiendo el template definido en GEMINI.md.
No diseñes la solución. No escribas código. Solo mapea el impacto.
```

### Invocar Gemini

⚠️ **Quirks conocidos del CLI de Gemini (aprendidos en corridas reales):**
- Prompts multilínea como argumento de `-p` **fallan** con "Cannot use both a positional prompt and --prompt". Pasar el prompt completo por **stdin** y usar un `-p` corto (o ninguno).
- En carpetas que Gemini no conoce, agrega `--skip-trust` o el CLI se queda esperando confirmación de trust.
- Si necesita leer otro repo (modo workspace), usar `--include-directories <ruta>`.

Escribir el prompt a un archivo temporal y pasarlo por stdin. Usar `mcp__Desktop_Commander__start_process` (o el shell disponible) para correr en la raíz del proyecto:

```powershell
Set-Content -Path .ai\gemini-prompt.txt -Value @'
[PROMPT CONSTRUIDO ARRIBA]
'@ -Encoding utf8
Get-Content .ai\gemini-prompt.txt -Raw | gemini --yolo --skip-trust
```

Esperar a que el proceso termine. Verificar con `read_process_output` hasta que haya salida o timeout de 3 minutos. Borrar `.ai\gemini-prompt.txt` al terminar.

Si Gemini no está disponible como comando, pedirle al usuario que lo ejecute manualmente en su terminal y que avise cuando termine.

### Verificar output

Leer `.ai/DISCOVERY.md`. Si está vacío o no tiene sección "Affected Files", Gemini falló. Reportar y pedir al usuario que lo corra manualmente.

### Ejecutar discovery-validator

Correr el validador de `.ai/skills/discovery-validator/SKILL.md` con CodeGraph.
Si hay gaps, seguir el Protocolo de Enmienda: actualizar el prompt de Gemini con los archivos faltantes y correr nuevamente.

---

## ⏸ CHECKPOINT 1 — Aprobación del Discovery

Presentar al usuario un resumen estructurado:

```
## Discovery completado ✅

**Feature:** [nombre]
**Archivos impactados:** [N backend / M frontend]

**Principales cambios identificados:**
- [archivo]: [motivo]
- ...

**Riesgos detectados:**
- [riesgo 1]
- ...

**Preguntas para el diseño:**
- [pregunta de Gemini]
- ...

---
¿Aprobás este discovery para proceder al diseño?
[Sí / No, necesita cambios / Cancelar]
```

**Si el usuario pide cambios:** editar `.ai/DISCOVERY.md` directamente o re-correr Gemini con instrucciones adicionales.
**Si cancela:** limpiar `.ai/DISCOVERY.md` y terminar.
**Si aprueba:** continuar al Paso 1.5.

---

## Paso 1.5 — Evaluar complejidad y dividir en tickets

Ejecutar `.ai/skills/ticket-splitter/SKILL.md` sobre el `DISCOVERY.md` aprobado.

**Si el puntaje es ≤ 3 (feature simple):**
- No hay división. Continuar directamente al Paso 2 con la feature completa como un único ticket.
- Informar al usuario: *"Feature de complejidad baja — se implementa en un solo ticket."*

**Si el puntaje es ≥ 4 (feature mediana o grande):**
- Generar la propuesta de tickets y escribir `.ai/TICKETS.md`.
- Mostrar al usuario el resumen de la división.

### ⏸ CHECKPOINT 2 — Aprobación de tickets (solo si hay división)

```
## División en tickets propuesta ✂️

La feature tiene complejidad [puntaje]/9 y se divide en [N] tickets:

| # | Nombre | Depende de | Archivos aprox. |
|---|--------|-----------|-----------------|
| 1 | [nombre] | — | [N] |
| 2 | [nombre] | Ticket 1 | [N] |
...

Orden de ejecución: 1 → 2 → 3

Cada ticket genera su propio PR independiente.

---
¿Aprobás esta división?
[Sí / Modificar tickets / Implementar como un solo ticket / Cancelar]
```

**Si el usuario aprueba:** proceder con el Paso 2 para el Ticket 1.
**Si pide modificaciones:** ajustar `.ai/TICKETS.md` y mostrar de nuevo.
**Si prefiere un solo ticket:** continuar sin división, ignorar `TICKETS.md`.

---

## Paso 2 — Design por Claude (por ticket)

Si hay tickets, indicar cuál se está diseñando: *"Diseñando Ticket [N] de [Total]: [nombre]"*.

Claude actúa como Designer Agent. El alcance del diseño es **solo el ticket actual** — no incluir archivos ni pasos de otros tickets.

Seguir el flujo completo definido en `CLAUDE.md`:

1. Leer `.ai/DISCOVERY.md` (y el alcance del ticket actual si hay `TICKETS.md`)
2. Cargar la domain skill correspondiente de `.ai/skills/` según el módulo afectado.
   Además, según el tipo de cambio:
   - Toca endpoints → cargar `.ai/skills/api-contract`
   - Cambia el esquema de base de datos → cargar `.ai/skills/db-migrations`
3. Diseñar entidades, DTOs, servicios, RBAC, eventos — **scope limitado al ticket**
4. Escribir `.ai/DESIGN.md` con el formato exacto del template
5. Ejecutar `design-reviewer` para verificar firmas y rutas
6. Corregir `DESIGN.md` si el reviewer encuentra issues

---

## ⏸ CHECKPOINT 3 — Aprobación del Diseño (por ticket)

Presentar al usuario:

```
## Diseño completado ✅ — Ticket [N/Total]: [nombre]

**Feature:** [nombre]
**Decisiones de diseño clave:**
- [decisión 1]
- [decisión 2]

**Plan de implementación ([N] pasos):**
| Paso | Qué hacer | Archivos |
|------|-----------|----------|
[tabla del DESIGN.md]

**Notas para el implementador:**
- [advertencias críticas]

**Design review:** [✅ pasó / ⚠️ correcciones aplicadas]

---
¿Aprobás este diseño para proceder a la implementación?
[Sí / No, necesita cambios / Cancelar]
```

**Si el usuario pide cambios:** editar `.ai/DESIGN.md` con las correcciones y re-correr `design-reviewer`.
**Si cancela:** mantener `DESIGN.md` para referencia, preguntar si limpiar `.ai/`.
**Si aprueba:** continuar al Paso 3.

---

## Paso 3 — Implementación

El implementador depende del modo determinado en el Paso 0.

### Modo Claude (por defecto)

**Preferir el subagente `implementer`** (definido en `.claude/agents/implementer.md`): lanzarlo con el ticket actual y dejar que implemente en contexto aislado — así el orquestador no quema contexto en features de varios tickets. El subagente devuelve un resumen autocontenido; verificar contra `.ai/TASKS.md`.

Si el subagente no está disponible o la feature es un único ticket chico, implementar inline: Claude pasa a actuar como Implementer Agent siguiendo `AGENTS.md` al pie de la letra:

1. Leer `.ai/DESIGN.md` completo.
2. Crear `.ai/TASKS.md` con todos los pasos del plan en estado `[ ]` pendiente.
3. Verificar/crear la feature branch según las reglas de GitFlow de `AGENTS.md`.
4. Implementar cada paso en orden, con commits atómicos (Conventional Commits).
5. Después de cada comando de verificación, correr `.ai/skills/verification-parser`:
   - Veredicto BLOCKED → marcar `[ ] Bloqueado` en `TASKS.md`, aplicar el Blocking Protocol de `AGENTS.md` y reportar al usuario.
   - Veredicto APPROVED → marcar `[x]` completado.
6. Al terminar todos los pasos, correr el build completo y documentar el resultado en `TASKS.md`.

Reglas que se mantienen del modo diseño: implementar EXACTAMENTE lo definido en `DESIGN.md` — sin improvisar, sin "heroic fixes". Si algo es infeasible, marcar bloqueado y volver al diseño (tag `[REQUIRES DESIGN REVIEW]`).

Al terminar, continuar directo al Paso 3.5.

### Modo Codex (solo si el usuario lo pidió al inicio del chat)

#### Construir el prompt de Codex

```
Eres el Implementer Agent de [PROJECT_NAME]. 
Lee AGENTS.md en la raíz del proyecto para tus instrucciones completas.
Lee .ai/DESIGN.md para el plan de implementación.

Ejecuta todos los pasos del "Plan de implementación" en orden.
Usa .ai/skills/verification-parser después de cada comando de verificación.
Al finalizar, genera la PR description con .ai/skills/pr-description.
NO vacíes los archivos .ai/ — eso lo hace el orquestador.
```

#### Invocar Codex

⚠️ **Quirks conocidos del CLI de Codex (aprendidos en corridas reales):**
- Usar `codex exec` (modo headless) con el prompt por **stdin** — el modo interactivo no sirve para orquestación.
- El sandbox por defecto **bloquea red y Docker**. Si el plan incluye `pnpm install`, migraciones contra una base en Docker, o cualquier acceso a red, hace falta `--dangerously-bypass-approvals-and-sandbox`. Acotar el riesgo limitando en el prompt qué archivos puede tocar.

Usar `mcp__Desktop_Commander__start_process` (o el shell disponible) para correr en la raíz del proyecto:

```powershell
Set-Content -Path .ai\codex-prompt.txt -Value @'
[PROMPT CONSTRUIDO ARRIBA]
'@ -Encoding utf8
Get-Content .ai\codex-prompt.txt -Raw | codex exec --dangerously-bypass-approvals-and-sandbox
```

(Omitir `--dangerously-bypass-approvals-and-sandbox` si el plan no necesita red ni Docker.) Borrar `.ai\codex-prompt.txt` al terminar.

Si Codex no está disponible, ofrecer al usuario cambiar al modo Claude (por defecto) o correrlo manualmente.

#### Monitorear progreso

Leer `.ai/TASKS.md` periódicamente para ver el estado de cada paso.
Si aparece `[ ] Bloqueado`, reportar al usuario con el error exacto y esperar instrucciones.

---

## Paso 3.5 — Review post-implementación

Cuando el implementador termine y `.ai/TASKS.md` muestre todos los pasos completados, **antes** de aceptar la PR description:

1. **Code review de fidelidad:** lanzar el subagente `code-reviewer` (definido en `.claude/agents/code-reviewer.md`). Compara el diff contra `DESIGN.md`: pasos implementados, scope creep, calidad. Este review es obligatorio en ambos modos — en modo Claude sirve como segundo par de ojos sobre el propio código.
2. **Security review:** ejecutar `.ai/skills/security-review` sobre el diff de la feature branch.

**Si alguno da veredicto bloqueante:** presentar los hallazgos al usuario y pedir decisión (corregir con el implementador / corregir manualmente / aceptar el riesgo). No avanzar al Paso 4 hasta resolver.

---

## Paso 4 — Cierre de ticket e iteración

Con ambos reviews aprobados:

1. Leer la PR description generada por `pr-description` (en modo Claude la genera Claude; en modo Codex viene del output de Codex).
2. Presentarla al usuario lista para copiar.
3. Actualizar `.ai/TICKETS.md`: marcar el ticket actual como `COMPLETADO`.
4. Vaciar `.ai/DESIGN.md` y `.ai/TASKS.md` para el próximo ticket.

### ⏸ CHECKPOINT 4 — ¿Continuar con el siguiente ticket?

```
## Ticket [N] completado ✅

PR description generada arriba ↑

Tickets restantes:
- Ticket [N+1]: [nombre] — PENDIENTE
- Ticket [N+2]: [nombre] — PENDIENTE (depende de N+1)

---
¿Continuamos con el Ticket [N+1]?
[Sí / Pausar por ahora / Cancelar resto]
```

**Si el usuario confirma:** volver al Paso 2 con el siguiente ticket.
**Si pausa:** dejar `TICKETS.md` con el estado actual y actualizar `STATE.json` (`phase`, `currentTicket`). El pipeline puede retomarse en otra sesión: el Paso 0 lee `STATE.json` y recupera fase, ticket y modo de implementación.
**Si cancela:** preguntar si limpiar todo o mantener `TICKETS.md` como referencia.

### Cierre final (todos los tickets completados)

Cuando todos los tickets estén `COMPLETADO` en `TICKETS.md`:
- Vaciar `.ai/DISCOVERY.md`, `.ai/DESIGN.md`, `.ai/TASKS.md`, `.ai/TICKETS.md`
- Resetear `.ai/STATE.json` a `{"active": false}` con el resto de campos en `null`
- Informar al usuario: *"Pipeline completo. Todos los PRs están listos para review."*

---

## Manejo de errores

| Situación | Acción |
|-----------|--------|
| Gemini no disponible | Pedir al usuario que corra el comando manualmente y avise |
| Codex no disponible (modo Codex) | Ofrecer cambiar al modo Claude, o que el usuario lo corra manualmente |
| Discovery con gaps irresolubles | Escalar al usuario — no proceder al diseño |
| Implementador bloqueado en un paso | Presentar el error, pedir decisión: fix manual / rediseñar / abortar |
| Docker rebuild falla | Reportar errores parseados por `verification-parser` |

---

## Notas de herramientas (Cowork)

- `mcp__Desktop_Commander__start_process` — corre procesos en la máquina del usuario
- `mcp__Desktop_Commander__read_process_output` — lee output de procesos en curso
- `mcp__Desktop_Commander__interact_with_process` — envía input a procesos interactivos
- File tools (`Read`, `Write`, `Edit`) — leen/escriben los archivos `.ai/` vía la carpeta montada
- CodeGraph (`codegraph_*`) — para el discovery validator y design reviewer
