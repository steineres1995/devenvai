---
name: security-review
description: Pre-PR security checklist (input validation, RBAC enforcement, secrets, injection, data exposure). Run after implementation completes and before pr-description, on the diff of the current feature branch.
---

# Security Review

Ejecutar después de que la implementación termina y **antes** de `pr-description`. El alcance es el diff de la feature branch (`git diff origin/develop..HEAD`), no todo el codebase.

## Checklist

Recorrer cada archivo del diff y verificar:

### 1. Autorización
- Todo endpoint nuevo tiene guard/middleware de auth — ninguna ruta queda pública por accidente.
- El permiso aplicado coincide con la tabla "Permissions" del `DESIGN.md`.
- Queries y services filtran por tenant/owner del contexto — nunca devolver ni modificar datos de otro usuario por ID directo sin verificar pertenencia (IDOR).

### 2. Validación de input
- Todo input externo (body, query params, path params, headers) pasa por DTO con validación antes de usarse.
- IDs y enums validados contra valores esperados, no interpolados crudos.
- Límites de tamaño en strings, arrays y archivos subidos.

### 3. Inyección
- Queries a base de datos vía ORM o parámetros preparados — nunca concatenar input en SQL crudo.
- Input de usuario nunca interpolado en comandos de shell, rutas de archivo o HTML sin escape.

### 4. Exposición de datos
- Los DTOs de response no incluyen hashes, tokens, secretos ni campos internos.
- Mensajes de error hacia el cliente no filtran stack traces, rutas internas ni detalles de la base.
- Logs nuevos no registran credenciales, tokens ni datos personales sensibles.

### 5. Secretos y configuración
- Ningún secreto, API key o password hardcodeado en el diff.
- Valores sensibles leídos de variables de entorno o secret manager.
- Archivos `.env` no agregados al repo.

### 6. Frontend
- Datos de usuario renderizados sin `dangerouslySetInnerHTML` (o equivalente) salvo sanitización explícita.
- Tokens guardados según la convención del proyecto — no inventar almacenamiento nuevo de credenciales.
- Ninguna URL de API ni secreto hardcodeado en el bundle.

## Output

```
## Security review: [feature]

### ❌ Hallazgos bloqueantes
- `archivo:línea` — [problema] → [fix concreto]

### ⚠️ Observaciones (no bloqueantes)
- `archivo:línea` — [mejora sugerida]

### ✅ Verificado sin hallazgos
- [categorías del checklist que pasaron]

## Veredicto
[BLOQUEADO — corregir antes del PR] o [APROBADO]
```

## Regla crítica

Si hay hallazgos bloqueantes, **no generar la PR description**. Marcar el paso correspondiente en `TASKS.md` como `[ ] Bloqueado` con la etiqueta `[SECURITY]` y reportar al usuario. Solo el usuario decide si un hallazgo de seguridad se acepta como riesgo conocido.
