---
name: design-reviewer
description: Review DESIGN.md against actual codebase signatures using CodeGraph before handing off to the implementer. Automatically run after writing DESIGN.md, before stopping.
---

# Design Reviewer

Ejecutar después de escribir `DESIGN.md` y **antes** de pasar a la implementación (o de hacer STOP en modo Codex). El objetivo es detectar inconsistencias entre el diseño y el código real para que el implementador no se bloquee durante la implementación.

## Pasos

### 1. Verificar firmas de métodos y propiedades

Para cada método, función o propiedad referenciada en los bloques de código de `DESIGN.md`:
- Ejecutar `codegraph_node` con el nombre del símbolo
- Comparar la firma actual con lo que propone el diseño
- Flaggear si el nombre, los parámetros, o el tipo de retorno difieren

### 2. Verificar rutas de archivos

Para cada ruta de archivo listada en el "Plan de implementación":
- Si el archivo existe → ok
- Si el archivo no existe → verificar que esté marcado como "nuevo archivo" en el diseño
- Si no está marcado como nuevo y no existe → error

### 3. Verificar tipos e interfaces TypeScript

Para cada tipo o interfaz que el diseño usa en código TypeScript:
- Ejecutar `codegraph_search` para confirmar que existe y dónde está definido
- Verificar que el import que el diseño propone apunta al lugar correcto

### 4. Verificar columnas de entidades contra migraciones

Para cada columna nueva propuesta en una entidad:
- Ejecutar `codegraph_search` sobre el nombre de la columna en el directorio `database/migrations/`
- Si ya existe una migración que agrega esa columna con un tipo diferente → error crítico

## Output

**Si el diseño está correcto:**
```
✅ Design review passed. Firmas, rutas y tipos verificados contra el código real.
Listo para pasar a implementación.
```

**Si hay correcciones necesarias:**
```
⚠️ Design corrections needed antes de pasar a implementación:

- Paso 3: `FormBuilder.tsx` — el método propuesto `discardDraft()` en el código real se llama
  `handleDraftClear()` (fuente: codegraph_node)
- Paso 7: `src/components/ui/Banner.tsx` — el archivo no existe. Usar `Alert` de
  `src/components/ui/alert.tsx` o marcarlo como nuevo archivo en el plan.
- Paso 11: Columna `displayName` ya existe en migración `AddDisplayNameToUser`
  con tipo `varchar(255)`, pero el diseño propone `text` — alinear tipo.
```

Corregir `DESIGN.md` antes del output final.

## Regla crítica

No hacer STOP si hay correcciones. Primero corregir `DESIGN.md`, luego emitir output final.
Si una corrección requiere información que no está en el código (decisión de diseño), agregarla como pregunta en la sección "Notas para el implementador".
