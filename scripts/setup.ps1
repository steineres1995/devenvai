# setup.ps1 — AI Pipeline Setup for [PROJECT_NAME]
# Usage: .\scripts\setup.ps1
# Run from the project root. Copies and customizes the AI pipeline template.

param(
    [string]$TargetDir = "."
)

Write-Host ""
Write-Host "AI Pipeline Setup" -ForegroundColor Cyan
Write-Host "================="
Write-Host ""
Write-Host "This script personalizes the AI pipeline files for your project."
Write-Host ""

# ── Gather project info ──────────────────────────────────────────────────────

$projectName    = Read-Host "Project name (e.g. MyApp)"
$backendDir     = Read-Host "Backend directory name (e.g. my-backend)"
$frontendDir    = Read-Host "Frontend directory name (e.g. my-frontend, or leave blank if none)"
$backendStack   = Read-Host "Backend stack (e.g. NestJS + TypeORM, Express + Prisma, FastAPI)"
$frontendStack  = Read-Host "Frontend stack (e.g. Next.js 15 + React Query, Vue 3 + Pinia)"
$backendUrl     = Read-Host "Backend dev URL (e.g. http://localhost:8080)"
$frontendUrl    = Read-Host "Frontend dev URL (e.g. http://localhost:3000)"
$backendBuild   = Read-Host "Backend build command (e.g. pnpm run build)"
$backendTest    = Read-Host "Backend test command (e.g. pnpm test)"
$backendLint    = Read-Host "Backend lint command (e.g. pnpm run lint)"
$frontendBuild  = Read-Host "Frontend build command (leave blank if same as backend)"
$frontendTest   = Read-Host "Frontend test command (leave blank if same)"
$frontendLint   = Read-Host "Frontend lint command (leave blank if same)"
$dbUrl          = Read-Host "Database URL (e.g. postgres://localhost:5432/mydb, or leave blank)"
$mainBranch     = Read-Host "Main integration branch name (e.g. develop, development, main)"

Write-Host ""
Write-Host "Summary:" -ForegroundColor Yellow
Write-Host "  Project:  $projectName"
Write-Host "  Backend:  $backendDir ($backendStack)"
Write-Host "  Frontend: $(if ($frontendDir) { "$frontendDir ($frontendStack)" } else { 'none' })"
Write-Host "  Branch:   $mainBranch"
Write-Host ""

$confirm = Read-Host "Proceed? (y/n)"
if ($confirm -ne 'y') {
    Write-Host "Aborted." -ForegroundColor Red
    exit 1
}

# ── Replacement function ─────────────────────────────────────────────────────

function Replace-In-File {
    param([string]$FilePath)
    if (-not (Test-Path $FilePath)) { return }
    $content = Get-Content $FilePath -Raw -Encoding UTF8
    $content = $content `
        -replace '\[PROJECT_NAME\]',    $projectName `
        -replace '\[backend-dir\]',     $backendDir `
        -replace '\[frontend-dir\]',    $(if ($frontendDir) { $frontendDir } else { 'frontend' }) `
        -replace '\[BACKEND_STACK\]',   $backendStack `
        -replace '\[FRONTEND_STACK\]',  $frontendStack `
        -replace '\[BACKEND_URL\]',     $backendUrl `
        -replace '\[FRONTEND_URL\]',    $frontendUrl `
        -replace '\[BACKEND_BUILD_CMD\]', $backendBuild `
        -replace '\[BACKEND_TEST_CMD\]',  $backendTest `
        -replace '\[BACKEND_LINT_CMD\]',  $backendLint `
        -replace '\[FRONTEND_BUILD_CMD\]',$(if ($frontendBuild) { $frontendBuild } else { $backendBuild }) `
        -replace '\[FRONTEND_TEST_CMD\]', $(if ($frontendTest)  { $frontendTest  } else { $backendTest  }) `
        -replace '\[FRONTEND_LINT_CMD\]', $(if ($frontendLint)  { $frontendLint  } else { $backendLint  }) `
        -replace '\[DB_URL\]',          $(if ($dbUrl) { $dbUrl } else { '[DB_URL]' }) `
        -replace 'origin/develop\b',    "origin/$mainBranch" `
        -replace 'origin/development\b',"origin/$mainBranch"
    Set-Content $FilePath $content -Encoding UTF8
}

# ── Apply replacements to all markdown and yaml files ────────────────────────

$files = Get-ChildItem -Path $TargetDir -Recurse -Include "*.md","*.yaml" |
         Where-Object { $_.FullName -notmatch 'node_modules|\.git|dist|\.next' }

foreach ($file in $files) {
    Replace-In-File $file.FullName
}

Write-Host ""
Write-Host "Done!" -ForegroundColor Green
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Cyan
Write-Host "  1. Fill in the TODO sections in CLAUDE.md (stack conventions)"
Write-Host "  2. Fill in AGENTS.md (build/test/lint commands are pre-filled)"
Write-Host "  3. Fill in GEMINI.md (project overview)"
Write-Host "  4. Fill in docs/agents/00-operating-rules.md (dev setup)"
Write-Host "  5. Create docs/agents/backend-map.md and frontend-map.md"
Write-Host "     (describe your module structure for Gemini to use during discovery)"
Write-Host "  6. If using CodeGraph: run 'codegraph init -i' in the project root"
Write-Host ""
Write-Host "To start the pipeline, tell Claude:"
Write-Host '  "I want to add [feature]. Orchestrate the full pipeline."' -ForegroundColor Yellow
Write-Host ""
