---
name: orchestrator
description: Claude orchestrates the full Gemini → Claude → Codex pipeline from a single session. Load when the user describes a new feature, bugfix, or refactor to implement end-to-end.
---

# Pipeline Orchestrator

Claude es el agente central. Invoca Gemini para Discovery, evalúa complejidad, divide en tickets si hace falta, diseña cada ticket, e invoca Codex para la implementación. Hay checkpoints obligatorios donde el humano aprueba antes de continuar.

```
[Usuario describe feature]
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
    [Claude] → codex → TASKS.md + código
    [Claude] genera PR description
    ⏸ CHECKPOINT: ¿Continuar con el siguiente ticket?
       ↓
[Claude] limpia .ai/ cuando todos los tickets están listos
```

---

## Paso 0 — Verificar precondiciones

Antes de empezar, verificar que `.ai/DISCOVERY.md`, `.ai/DESIGN.md`, `.ai/TASKS.md` y `.ai/TICKETS.md` estén vacíos.
Si no están vacíos, avisar al usuario: hay una feature en curso. Preguntar si quiere abortarla o continuarla.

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

Usar `mcp__Desktop_Commander__start_process` para correr en la raíz del proyecto:

```powershell
gemini --yolo -p "[PROMPT CONSTRUIDO ARRIBA]"
```

Esperar a que el proceso termine. Verificar con `read_process_output` hasta que haya salida o timeout de 3 minutos.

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

## Paso 3 — Implementación con Codex

### Construir el prompt de Codex

```
Eres el Implementer Agent de [PROJECT_NAME]. 
Lee AGENTS.md en la raíz del proyecto para tus instrucciones completas.
Lee .ai/DESIGN.md para el plan de implementación.

Ejecuta todos los pasos del "Plan de implementación" en orden.
Usa .ai/skills/verification-parser después de cada comando de verificación.
Al finalizar, genera la PR description con .ai/skills/pr-description.
NO vacíes los archivos .ai/ — eso lo hace el orquestador.
```

### Invocar Codex

Usar `mcp__Desktop_Commander__start_process` para correr en la raíz del proyecto:

```powershell
codex "[PROMPT CONSTRUIDO ARRIBA]"
```

Codex es interactivo — monitorear con `read_process_output` e `interact_with_process` si requiere confirmaciones.

Si Codex no está disponible, pedirle al usuario que lo corra manualmente.

### Monitorear progreso

Leer `.ai/TASKS.md` periódicamente para ver el estado de cada paso.
Si aparece `[ ] Bloqueado`, reportar al usuario con el error exacto y esperar instrucciones.

---

## Paso 3.5 — Review post-implementación

Cuando Codex termine y `.ai/TASKS.md` muestre todos los pasos completados, **antes** de aceptar la PR description:

1. **Code review de fidelidad:** lanzar el subagente `code-reviewer` (definido en `.claude/agents/code-reviewer.md`). Compara el diff contra `DESIGN.md`: pasos implementados, scope creep, calidad.
2. **Security review:** ejecutar `.ai/skills/security-review` sobre el diff de la feature branch.

**Si alguno da veredicto bloqueante:** presentar los hallazgos al usuario y pedir decisión (corregir con Codex / corregir manualmente / aceptar el riesgo). No avanzar al Paso 4 hasta resolver.

---

## Paso 4 — Cierre de ticket e iteración

Con ambos reviews aprobados:

1. Leer la PR description generada por `pr-description` del output de Codex.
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
**Si pausa:** dejar `TICKETS.md` con el estado actual. El pipeline puede retomarse en otra sesión leyendo `TICKETS.md`.
**Si cancela:** preguntar si limpiar todo o mantener `TICKETS.md` como referencia.

### Cierre final (todos los tickets completados)

Cuando todos los tickets estén `COMPLETADO` en `TICKETS.md`:
- Vaciar `.ai/DISCOVERY.md`, `.ai/DESIGN.md`, `.ai/TASKS.md`, `.ai/TICKETS.md`
- Informar al usuario: *"Pipeline completo. Todos los PRs están listos para review."*

---

## Manejo de errores

| Situación | Acción |
|-----------|--------|
| Gemini no disponible | Pedir al usuario que corra el comando manualmente y avise |
| Codex no disponible | Ídem, o ofrecer quedarse en el pipeline hasta Design solamente |
| Discovery con gaps irresolubles | Escalar al usuario — no proceder al diseño |
| Codex bloqueado en un paso | Presentar el error, pedir decisión: fix manual / rediseñar / abortar |
| Docker rebuild falla | Reportar errores parseados por `verification-parser` |

---

## Notas de herramientas (Cowork)

- `mcp__Desktop_Commander__start_process` — corre procesos en la máquina del usuario
- `mcp__Desktop_Commander__read_process_output` — lee output de procesos en curso
- `mcp__Desktop_Commander__interact_with_process` — envía input a procesos interactivos
- File tools (`Read`, `Write`, `Edit`) — leen/escriben los archivos `.ai/` vía la carpeta montada
- CodeGraph (`codegraph_*`) — para el discovery validator y design reviewer
