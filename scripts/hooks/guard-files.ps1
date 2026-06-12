# guard-files.ps1 - PreToolUse hook (Edit|Write)
# Blocks edits to files the pipeline must never touch:
#   - .env* files (secrets)
#   - .ai/DISCOVERY.md from non-Gemini agents is a protocol rule, not enforced
#     here because the orchestrator legitimately clears it at feature close.
# Exit 0 = allow. Exit 2 = block (stderr is fed back to the agent).

$ErrorActionPreference = 'Stop'

try {
    $raw = [Console]::In.ReadToEnd()
    $payload = $raw | ConvertFrom-Json
} catch {
    exit 0
}

$filePath = $payload.tool_input.file_path
if (-not $filePath) { exit 0 }

$leaf = Split-Path -Leaf $filePath

if ($leaf -match '^\.env($|\.)') {
    [Console]::Error.WriteLine("BLOCKED by file guard: editing '$leaf' (secrets/env files) is forbidden by docs/agents/00-operating-rules.md. Ask the human to change it.")
    exit 2
}

exit 0
