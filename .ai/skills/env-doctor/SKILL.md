---
name: env-doctor
description: Preflight check of the development environment before starting the pipeline. Verifies CLIs, Docker, CodeGraph, and git state. Run automatically as part of Step 0 of the orchestrator, before invoking Gemini.
---

# Env Doctor

Ejecutar en el Paso 0 del orquestador, **antes** de invocar Gemini. El objetivo es fallar rápido y con diagnóstico claro, en vez de fallar a mitad del pipeline (los tropiezos reales que motivan este skill: Docker Desktop apagado, trust de Gemini sin configurar, CLIs sin autenticar).

## Checks

Correr cada check y clasificarlo como ✅ OK, ⚠️ WARN (se puede continuar) o ❌ BLOCK (no iniciar el pipeline).

### 1. Gemini CLI — siempre

```powershell
gemini --version
```
- No existe el comando → ❌ BLOCK (o el usuario lo corre manualmente — preguntar).
- Existe → ✅. La autenticación real se confirma recién al invocarlo; si la primera invocación falla por auth, reportar y pedir `gemini` interactivo una vez para loguearse.

### 2. Codex CLI — solo en modo Codex

```powershell
codex --version
```
- Modo Claude → ✅ skip (no verificar).
- Modo Codex y no existe → ❌ BLOCK: ofrecer cambiar a modo Claude o que el usuario lo instale.

### 3. Docker — solo si el proyecto lo usa

Si `[DEVELOPMENT_SETUP]` en `docs/agents/00-operating-rules.md` menciona Docker:

```powershell
docker info --format '{{.ServerVersion}}'
```
- Sin respuesta → ⚠️ WARN en discovery/design, ❌ BLOCK antes de la fase de implementación. Pedir al usuario que levante Docker Desktop (el engine puede tardar ~1-2 min en estar listo después de abrirlo).

### 4. CodeGraph — opcional

```powershell
codegraph status
```
- No disponible o no inicializado → ⚠️ WARN: `discovery-validator` y `design-reviewer` caen al fallback por inspección de archivos (Grep/Glob/Read). Sugerir `codegraph init -i` pero no bloquear.

### 5. Estado de git

```powershell
git status --porcelain
git branch --show-current
```
- Working tree sucio → ⚠️ WARN: avisar qué archivos están modificados; no mezclar cambios ajenos a la feature en los commits del pipeline.
- Parado en `main`/`master`/`develop` → ✅ esperado (la feature branch se crea en la fase de implementación).

### 6. Setup del clon

- `.ai/pipeline.config.json` no existe → ❌ BLOCK: este clon no corrió `scripts/setup.ps1`. Correrlo primero.
- Quedan placeholders `[BACKEND_BUILD_CMD]`-style en `AGENTS.md` → ⚠️ WARN: la fase de verificación no va a saber qué comandos correr.

## Output

```
## Env Doctor — preflight

| Check | Estado | Detalle |
|-------|--------|---------|
| Gemini CLI | ✅ | v0.x.y |
| Codex CLI | ✅ skip | modo Claude |
| Docker | ⚠️ | engine apagado — necesario antes de implementar |
| CodeGraph | ✅ | inicializado |
| Git | ✅ | working tree limpio, rama develop |
| Setup | ✅ | pipeline.config.json presente |

Veredicto: [LISTO / LISTO CON ADVERTENCIAS / BLOQUEADO — resolver X antes de iniciar]
```

## Regla crítica

Nunca iniciar la fase de implementación con un ❌ BLOCK activo. Los ⚠️ WARN se reportan al usuario y se continúa si él lo confirma.
