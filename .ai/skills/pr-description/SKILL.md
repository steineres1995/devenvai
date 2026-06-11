---
name: pr-description
description: Generate a ready-to-paste GitHub PR description from TASKS.md and git log. Automatically run after all tasks complete and Docker rebuild succeeds, before resetting .ai/ files.
---

# PR Description Generator

Ejecutar cuando todas las tareas en `TASKS.md` estén completadas y el build final sea exitoso. Antes de vaciar los archivos `.ai/`.

## Pasos

1. Leer `.ai/TASKS.md` completo — extraer nombre de la feature, lista de pasos completados, y cualquier nota de errores pre-existentes.

2. Ejecutar en el subproyecto afectado:
   ```bash
   git log --oneline origin/development..HEAD
   ```
   Si el repo es frontend y backend, ejecutar en ambos.

3. Ejecutar:
   ```bash
   git diff --stat origin/development..HEAD
   ```
   Para obtener archivos cambiados.

## Output

Generar la descripción del PR en este formato exacto y **emitirla como texto plano listo para copiar**:

---

```
## ¿Qué hace este PR?

[2-3 oraciones describiendo el cambio desde la perspectiva del usuario final.
No mencionar implementación interna — enfocarse en el comportamiento observable.]

## Cambios técnicos

- `ruta/al/archivo.ts`: [qué cambió y por qué]
- ...

## Plan implementado

| Paso | Qué se hizo | Estado |
|------|-------------|--------|
[tabla extraída de TASKS.md — un paso por fila]

## Verificación

- [ ] Lint en archivos modificados — sin errores nuevos
- [ ] Build — exitoso
- [ ] Tests — pasando
- [ ] Prueba manual en `[FRONTEND_URL]`

## Errores pre-existentes conocidos (no causados por este PR)

[Solo incluir si TASKS.md documenta errores bloqueantes preexistentes.
Si no hay ninguno, omitir esta sección.]
```

---

## Regla crítica

No vaciar `.ai/DISCOVERY.md`, `.ai/DESIGN.md` ni `.ai/TASKS.md` antes de generar la descripción.
El reset de los archivos `.ai/` ocurre DESPUÉS de que la descripción esté generada.
