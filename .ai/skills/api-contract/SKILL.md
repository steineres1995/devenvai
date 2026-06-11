---
name: api-contract
description: API design conventions checklist (errors, pagination, DTOs, validation, versioning). Load during the Design phase whenever the ticket adds or modifies endpoints.
---

# API Contract

Cargar en el Paso 2 (Design) cuando el ticket agrega o modifica endpoints. El objetivo es que todos los endpoints del proyecto sigan el mismo contrato, sin que cada diseño invente su propio estilo.

## Convenciones del proyecto

<!-- TODO: Completar al instanciar la plantilla. Borrar las opciones que no apliquen. -->

- **Formato de error estándar:** [estructura JSON de error, ej. `{ statusCode, message, error }`]
- **Paginación:** [offset/limit, cursor, o page/perPage — y nombres exactos de los query params]
- **Naming de rutas:** [plural kebab-case, ej. `/work-orders/:id`]
- **Versionado:** [prefijo `/v1`, header, o ninguno]
- **Autenticación:** [bearer JWT, cookie de sesión, API key]

## Checklist de diseño de endpoint

Para cada endpoint nuevo o modificado en `DESIGN.md`, verificar:

1. **Verbo y ruta correctos** — GET no muta, POST crea, PATCH actualiza parcial, PUT reemplaza, DELETE elimina. La ruta usa sustantivos, no verbos.
2. **DTO de request con validación** — cada campo tiene reglas de validación explícitas (tipo, requerido/opcional, rangos, formatos). Nunca aceptar objetos sin esquema.
3. **DTO de response definido** — no exponer la entidad cruda del ORM. Campos sensibles (hashes, tokens, datos de otros usuarios) excluidos explícitamente.
4. **Códigos de estado correctos** — 201 al crear, 204 sin body, 400 validación, 401 sin auth, 403 sin permiso, 404 no existe, 409 conflicto.
5. **Errores con el formato estándar** — sin mensajes crudos de excepción ni stack traces hacia el cliente.
6. **Paginación en toda lista** — ningún endpoint de listado sin límite. Definir orden por defecto.
7. **Idempotencia** — PATCH/PUT/DELETE repetidos no deben corromper estado.
8. **Permisos declarados** — qué rol/scope puede llamar al endpoint (se cruza con la tabla Permissions del DESIGN.md).
9. **Contrato sincronizado con frontend** — si el response cambia, el plan incluye actualizar types y API client del frontend.

## Output

Agregar al `DESIGN.md`, en la sección "API / DTO Changes", una nota por endpoint:

```
Contrato verificado: [verbo ruta] — validación ✅ / paginación ✅ / permisos ✅ / errores estándar ✅
```

Si alguna convención del proyecto no está definida arriba (TODO sin completar), agregar la decisión tomada como pregunta en "Notes for the Implementer".
