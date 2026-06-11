---
name: discovery-validator
description: Validate completeness of .ai/DISCOVERY.md using CodeGraph impact analysis. Automatically run after reading DISCOVERY.md and before starting any design work.
---

# Discovery Validator

Ejecutar inmediatamente después de leer `.ai/DISCOVERY.md` y **antes** de empezar cualquier diseño.

## Pasos

1. Extraer de la sección "Affected Files" de `DISCOVERY.md` todos los nombres de entidades, servicios y componentes mencionados.

2. Para cada símbolo relevante, ejecutar:
   - `codegraph_impact` — qué otros archivos se ven afectados si cambia
   - `codegraph_callers` — qué llama directamente a ese símbolo

3. Comparar los resultados contra la lista de archivos en `DISCOVERY.md`.

4. Para cada archivo que CodeGraph retorna pero **NO está** en `DISCOVERY.md`, evaluar:
   - ¿Lee o escribe la entidad afectada? → necesita ser listado
   - ¿Es un test que cubre esa entidad? → necesita un paso de verificación
   - ¿Es un archivo de types/dto en el frontend? → necesita actualización si cambia el contrato

## Output

**Si todo está cubierto:**
```
✅ Discovery validation passed. Todos los archivos impactados están documentados.
```

**Si hay gaps:**
```
⚠️ Discovery gaps detectados. Los siguientes archivos son impactados pero no están en DISCOVERY.md:

- `path/to/file.ts` — motivo (llama a X / lee de Y)
- ...

Acción requerida: Seguir el Protocolo de Enmienda. No proceder al diseño hasta que DISCOVERY.md sea actualizado.
```

## Regla crítica

Si se detectan gaps → activar el **Protocolo de Enmienda (Design -> Discovery)** definido en `CLAUDE.md`:
- Escribir sección `[REQUIERE EXTENSIÓN DE DISCOVERY]` al inicio de `DESIGN.md`
- Listar los archivos faltantes y por qué
- **No generar el plan de implementación**
