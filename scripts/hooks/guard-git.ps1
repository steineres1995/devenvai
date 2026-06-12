# guard-git.ps1 - PreToolUse hook (Bash|PowerShell)
# Enforces the GitFlow rules from .ai/GITFLOW.md deterministically:
#   - no push/merge/commit on protected branches (main/master/develop)
#   - no force push, ever
# Exit 0 = allow. Exit 2 = block (stderr is fed back to the agent).
#
# Escape hatch (one-shot): creating the marker file .ai/guard-allow lets the
# NEXT guarded command through; the guard deletes the marker as it allows it.
# (An inline env var cannot work: the hook runs in a separate process BEFORE
# the command.) Rule for agents: create the marker ONLY when the human
# explicitly ordered the exact operation in this conversation (e.g. "merge
# and push to master"), and say so in the response. Routine pipeline work
# never uses it. GITFLOW_GUARD_ALLOW=1 in the hook's own environment also
# disables the guard (used by the test suite).

$ErrorActionPreference = 'Stop'

if ($env:GITFLOW_GUARD_ALLOW -eq '1') { exit 0 }

$markerPath = Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) '.ai\guard-allow'
if (Test-Path $markerPath) {
    Remove-Item $markerPath -Force -Confirm:$false
    exit 0
}

try {
    $raw = [Console]::In.ReadToEnd()
    $payload = $raw | ConvertFrom-Json
} catch {
    exit 0  # unparseable input: never break the pipeline from the guard itself
}

$command = $payload.tool_input.command
if (-not $command) { exit 0 }
if ($command -notmatch '(^|[\s;&|(])git\s') { exit 0 }

function Block($reason) {
    [Console]::Error.WriteLine("BLOCKED by GitFlow guard: $reason (see .ai/GITFLOW.md). The human performs merges and pushes to integration branches via PR.")
    exit 2
}

$protected = 'main|master|develop|development'

# 1. Force push: never allowed
if ($command -match 'git\s+push\b[^;&|]*(\s--force\b|\s-f\b|\s--force-with-lease\b)') {
    Block "force push is not allowed"
}

# 2. Push that names a protected branch
if ($command -match "git\s+push\b[^;&|]*\b($protected)\b") {
    Block "pushing to a protected branch"
}

# 3. Merge: the implementer rebases, only the human merges (via PR).
#    --abort / --continue are allowed to recover from a bad state.
if ($command -match 'git\s+merge(\s|$)' -and $command -notmatch 'git\s+merge\s+--(abort|continue|quit)') {
    Block "git merge is reserved for the human (use rebase to update a feature branch)"
}

# 4. Commit while standing on a protected branch
if ($command -match 'git\s+commit\b') {
    $cwd = $payload.cwd
    if (-not $cwd) { $cwd = (Get-Location).Path }
    $branch = (& git -C $cwd branch --show-current 2>$null)
    if ($branch -and $branch -match "^($protected)$") {
        Block "committing directly on '$branch' - create a feature/* branch first"
    }
}

exit 0
