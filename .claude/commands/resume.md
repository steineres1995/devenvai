---
description: Resume a paused pipeline from .ai/STATE.json
---

Cargá `.ai/skills/orchestrator/SKILL.md` y retomá el pipeline en curso:

1. Leé `.ai/STATE.json`. Si `active` es `false`, informá que no hay pipeline en curso y terminá.
2. Anunciá feature, fase, ticket actual y modo de implementación guardados. **No re-decidas el modo** — usá el de `STATE.json`.
3. Cruzá con `.ai/TICKETS.md` (estados de tickets) y `.ai/TASKS.md` (pasos en curso o bloqueados).
4. Continuá desde la fase registrada, respetando los checkpoints del orquestador.

$ARGUMENTS
