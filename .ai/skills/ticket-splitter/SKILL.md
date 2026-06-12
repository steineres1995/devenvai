---
name: ticket-splitter
description: Evaluate feature complexity after Discovery and split large features into ordered, independent tickets. Each ticket is small enough for one implementation session. Run automatically when DISCOVERY.md reports high complexity.
---

# Ticket Splitter

Ejecutar después de que `discovery-validator` apruebe el `DISCOVERY.md`, antes de empezar el diseño.

---

## Paso 1 — Evaluar complejidad

Leer `DISCOVERY.md` y puntuar según estas señales:

| Señal | Peso |
|-------|------|
| Más de 8 archivos a modificar | +2 |
| Incluye migración de base de datos | +1 |
| Toca más de 2 dominios distintos (ej: auth + billing + notifications) | +2 |
| Tiene cambios tanto en backend como en frontend no triviales (>3 archivos cada uno) | +1 |
| Implica múltiples comportamientos de usuario independientes | +2 |
| Requiere cambios en permisos/RBAC | +1 |

**Puntaje ≤ 3:** Feature simple. No dividir. Continuar con diseño directamente.
**Puntaje 4-5:** Feature mediana. Evaluar si hay una división natural; solo dividir si los tickets son realmente independientes.
**Puntaje ≥ 6:** Feature grande. Dividir obligatoriamente antes de diseñar.

---

## Paso 2 — Proponer la división

Si la feature necesita división, identificar los **slices naturales** siguiendo estos patrones:

### Patrón A: Backend-first (el más común)
Cuando la feature tiene cambios de esquema + API + UI:

```
Ticket 1 — Schema & Entities
  Alcance: migración, entity, tipos básicos en backend
  Sin cambios de UI

Ticket 2 — API Layer
  Alcance: DTOs, service, controller, tests de backend
  Depende de: Ticket 1

Ticket 3 — Frontend Integration
  Alcance: API client, types, React Query hooks
  Depende de: Ticket 2

Ticket 4 — UI
  Alcance: componentes, páginas, estados de UI
  Depende de: Ticket 3
```

### Patrón B: Por sub-feature independiente
Cuando la feature tiene múltiples comportamientos de usuario que no se bloquean entre sí:

```
Ticket 1 — [Sub-feature A] (full stack: backend + frontend)
Ticket 2 — [Sub-feature B] (full stack, independiente de A)
Ticket 3 — [Sub-feature C] (depende de A)
```

### Patrón C: Dominios separados
Cuando la feature toca módulos muy distintos (ej: auth + billing + notifications):

```
Ticket 1 — Cambios en módulo Auth
Ticket 2 — Cambios en módulo Billing (puede depender de Ticket 1)
Ticket 3 — Cambios en módulo Notifications (independiente)
```

---

## Paso 3 — Escribir .ai/TICKETS.md

```markdown
# Tickets: [Nombre de la feature original]

> Generado desde: .ai/DISCOVERY.md
> Feature original: [descripción del usuario]
> Fecha: YYYY-MM-DD

## Orden de ejecución
[Ticket 1] → [Ticket 2] → [Ticket 3]
[Ticket 4] (paralelo a Ticket 3, sin dependencia)

---

## Ticket 1: [Nombre descriptivo] — [PENDIENTE]

**Alcance:** [qué incluye este ticket, en 1-2 oraciones]
**Depende de:** ninguno / Ticket N
**Archivos backend:** [lista]
**Archivos frontend:** [lista]
**Incluye migración:** sí / no
**Complejidad estimada:** [N pasos de implementación aprox.]

**Criterios de aceptación:**
- [ ] [Comportamiento observable y verificable, ej: "POST /certs devuelve 201 con el cert creado y 403 sin el scope certs:write"]
- [ ] [Otro criterio — cada uno debe poder verificarse con un test, un curl o una acción de UI concreta]
- [ ] Build, tests y lint pasan sin errores nuevos (verification-parser APROBADO)

---

## Ticket 2: [Nombre descriptivo] — [PENDIENTE]

...
```

Los estados posibles son: `PENDIENTE`, `EN CURSO`, `COMPLETADO`, `BLOQUEADO`.

---

## Paso 4 — Output al usuario

Mostrar el resumen de tickets propuestos:

```
## División propuesta ✂️

La feature tiene complejidad [puntaje]/9. Se divide en [N] tickets:

| # | Nombre | Depende de | Archivos aprox. |
|---|--------|-----------|-----------------|
| 1 | Schema & Entities | — | 3 |
| 2 | API Layer | Ticket 1 | 5 |
| 3 | Frontend Integration | Ticket 2 | 4 |

Orden de ejecución: 1 → 2 → 3

---
¿Aprobás esta división? ¿O querés modificar los tickets antes de empezar?
[Sí / Modificar / Cancelar]
```

---

## Reglas de división

- **Cada ticket debe tener criterios de aceptación verificables.** Son el contrato contra el que el `code-reviewer` revisa al final; sin criterios no hay forma objetiva de declarar el ticket completado.
- **Cada ticket debe poder hacer merge a `develop` de forma independiente** sin romper la app.
- **Nunca dividir en medio de una migración.** Si hay migración, va entera en un ticket.
- **El backend va antes que el frontend** cuando hay dependencia de API.
- **Máximo 10 archivos por ticket.** Si un slice natural supera ese límite, subdividir.
- **No mezclar dominios en un ticket** salvo que la dependencia sea inevitable.
