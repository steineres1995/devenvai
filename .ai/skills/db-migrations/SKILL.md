---
name: db-migrations
description: Safe database migration checklist (backwards compatibility, indexes, rollback, data backfill). Load during Design and Implementation whenever the ticket changes the database schema.
---

# DB Migrations

Cargar en el Paso 2 (Design) y durante la implementación cuando el ticket cambia el esquema de base de datos. El objetivo es que ninguna migración rompa datos existentes ni deje la app en estado inconsistente entre deploy y migración.

## Reglas duras

1. **Nunca editar una migración ya aplicada.** Si una migración mergeada tiene un error, se corrige con una migración nueva.
2. **Siempre generar con la herramienta del ORM** ([MIGRATION_GENERATE_CMD]) — nunca SQL a mano, salvo data-fixes explícitos.
3. **Una migración por ticket.** No dividir un cambio de esquema entre tickets (regla ya impuesta por `ticket-splitter`).
4. **Toda migración debe tener reversa** (`down`) funcional, o documentar explícitamente por qué no es reversible.

## Checklist de diseño

Para cada cambio de esquema propuesto en `DESIGN.md`:

- **Compatibilidad hacia atrás:** ¿el código viejo sigue funcionando con el esquema nuevo durante el deploy? Columnas nuevas → nullable o con default. Renombrar/borrar columnas → patrón expand-contract (agregar primero, migrar código, borrar en un ticket posterior).
- **Datos existentes:** si la columna nueva es NOT NULL, ¿qué valor reciben las filas existentes? Definir el backfill en la misma migración o justificar por qué no.
- **Índices:** toda columna nueva que se use en WHERE, JOIN u ORDER BY necesita índice. Toda FK nueva necesita índice.
- **Constraints:** unicidad, checks y FKs declarados a nivel de base, no solo en validación de aplicación.
- **Tamaño de tabla:** si la tabla es grande, ¿la migración bloquea? (ALTER con default en algunas bases reescribe la tabla). Flaggear como riesgo en el diseño.
- **Coherencia con migraciones previas:** verificar que la columna no exista ya con otro tipo (paso 4 del `design-reviewer`).

## Checklist de implementación (para el implementador)

1. Generar la migración con [MIGRATION_GENERATE_CMD] después de modificar la entity.
2. Revisar el SQL generado antes de commitear — el generador a veces incluye cambios no relacionados.
3. Correr [MIGRATION_RUN_CMD] en el entorno local y verificar que la app levanta.
4. Probar la reversa: [MIGRATION_REVERT_CMD] y volver a aplicar.
5. Commit de la migración junto con el cambio de entity, en el mismo commit del paso.

## Output

Agregar al `DESIGN.md` una sección "Migration Safety" con el resultado del checklist y los riesgos flaggeados (tabla grande, backfill costoso, irreversibilidad).
