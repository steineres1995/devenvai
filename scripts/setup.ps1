# setup.ps1 — AI Pipeline Installer
# Installs and personalizes the AI pipeline template into a target project.
# The template itself is NEVER modified — it stays reusable for multiple projects.
#
# Usage:
#   .\scripts\setup.ps1
#       Interactive: asks for target dir and all project values.
#
#   .\scripts\setup.ps1 -TargetDir C:\code\miapp
#       Interactive answers, explicit target.
#
#   .\scripts\setup.ps1 -TargetDir C:\code\miapp -ConfigFile configs\miapp.json
#       Non-interactive: reads all answers from a saved profile.
#
#   .\scripts\setup.ps1 -TargetDir C:\code\miapp -ConfigFile configs\miapp.json -Force
#       Also overwrites existing pipeline files in the target without asking.

param(
    [string]$TargetDir,
    [string]$ConfigFile,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
$TemplateRoot = Split-Path -Parent $PSScriptRoot

function Get-Or {
    param($Value, $Default)
    if ($Value) { $Value } else { $Default }
}

Write-Host ""
Write-Host "AI Pipeline Installer" -ForegroundColor Cyan
Write-Host "====================="
Write-Host "Template: $TemplateRoot"
Write-Host ""

# ── Target directory ─────────────────────────────────────────────────────────

if (-not $TargetDir) {
    $TargetDir = Read-Host "Target project root (absolute path, e.g. C:\code\miapp)"
}
if (-not (Test-Path $TargetDir)) {
    if ($Force) {
        New-Item -ItemType Directory -Force -Path $TargetDir | Out-Null
    } else {
        $create = Read-Host "Target '$TargetDir' does not exist. Create it? (y/n)"
        if ($create -ne 'y') { Write-Host "Aborted." -ForegroundColor Red; exit 1 }
        New-Item -ItemType Directory -Force -Path $TargetDir | Out-Null
    }
}
$TargetDir = (Resolve-Path $TargetDir).Path

if ($TargetDir.TrimEnd('\') -ieq $TemplateRoot.TrimEnd('\')) {
    Write-Host "The target cannot be the template folder itself." -ForegroundColor Red
    Write-Host "Point -TargetDir at the project where you want to install the pipeline."
    exit 1
}

# ── Gather project info (from config profile or interactively) ───────────────

if ($ConfigFile) {
    $cfgPath = (Resolve-Path $ConfigFile).Path
    Write-Host "Loading profile: $cfgPath"
    $cfg = Get-Content $cfgPath -Raw -Encoding UTF8 | ConvertFrom-Json

    $projectName   = $cfg.projectName
    $backendDir    = $cfg.backendDir
    $frontendDir   = $cfg.frontendDir
    $backendStack  = $cfg.backendStack
    $frontendStack = $cfg.frontendStack
    $backendUrl    = $cfg.backendUrl
    $frontendUrl   = $cfg.frontendUrl
    $dbUrl         = $cfg.dbUrl
    $backendBuild  = $cfg.backendBuild
    $backendTest   = $cfg.backendTest
    $backendLint   = $cfg.backendLint
    $frontendBuild = $cfg.frontendBuild
    $frontendTest  = $cfg.frontendTest
    $frontendLint  = $cfg.frontendLint
    $mainBranch    = $cfg.mainBranch

    if (-not $projectName -or -not $mainBranch) {
        Write-Host "Profile is missing required fields (projectName, mainBranch)." -ForegroundColor Red
        exit 1
    }
} else {
    $projectName    = Read-Host "Project name (e.g. MyApp)"
    $backendDir     = Read-Host "Backend directory name (e.g. my-backend)"
    $frontendDir    = Read-Host "Frontend directory name (e.g. my-frontend, or leave blank if none)"
    $backendStack   = Read-Host "Backend stack (e.g. NestJS + TypeORM, Express + Prisma, FastAPI)"
    $frontendStack  = Read-Host "Frontend stack (e.g. Next.js 15 + React Query, Vue 3 + Pinia)"
    $backendUrl     = Read-Host "Backend dev URL (e.g. http://localhost:8080)"
    $frontendUrl    = Read-Host "Frontend dev URL (e.g. http://localhost:3000)"
    $dbUrl          = Read-Host "Database URL (e.g. postgres://localhost:5432/mydb, or leave blank)"
    $backendBuild   = Read-Host "Backend build command (e.g. pnpm run build)"
    $backendTest    = Read-Host "Backend test command (e.g. pnpm test)"
    $backendLint    = Read-Host "Backend lint command (e.g. pnpm run lint)"
    $frontendBuild  = Read-Host "Frontend build command (leave blank if same as backend)"
    $frontendTest   = Read-Host "Frontend test command (leave blank if same)"
    $frontendLint   = Read-Host "Frontend lint command (leave blank if same)"
    $mainBranch     = Read-Host "Main integration branch name (e.g. develop, development, main)"
}

Write-Host ""
Write-Host "Summary:" -ForegroundColor Yellow
Write-Host "  Project:  $projectName"
Write-Host "  Target:   $TargetDir"
Write-Host "  Backend:  $backendDir ($backendStack)"
Write-Host "  Frontend: $(if ($frontendDir) { "$frontendDir ($frontendStack)" } else { 'none' })"
Write-Host "  Branch:   $mainBranch"
Write-Host ""

if (-not $Force) {
    $confirm = Read-Host "Proceed? (y/n)"
    if ($confirm -ne 'y') {
        Write-Host "Aborted." -ForegroundColor Red
        exit 1
    }
}

# ── Copy template files into the target ──────────────────────────────────────

$itemsToCopy = @('.ai', 'docs', 'AGENTS.md', 'CLAUDE.md', 'GEMINI.md', 'ORCHESTRATOR.md')

# Collision check: warn if pipeline files already exist in the target
$existing = @()
foreach ($item in $itemsToCopy) {
    if (Test-Path (Join-Path $TargetDir $item)) { $existing += $item }
}
if ($existing.Count -gt 0 -and -not $Force) {
    Write-Host "These paths already exist in the target — template files inside them will be overwritten:" -ForegroundColor Yellow
    $existing | ForEach-Object { Write-Host "  $_" }
    $ok = Read-Host "Continue? (y/n)"
    if ($ok -ne 'y') { Write-Host "Aborted." -ForegroundColor Red; exit 1 }
}

# File-by-file copy (avoids Copy-Item directory nesting when destination exists)
$copiedFiles = @()
foreach ($item in $itemsToCopy) {
    $src = Join-Path $TemplateRoot $item
    if (-not (Test-Path $src)) { continue }
    if (Test-Path $src -PathType Container) {
        Get-ChildItem $src -Recurse -File | ForEach-Object {
            $rel      = $_.FullName.Substring($src.Length).TrimStart('\')
            $destFile = Join-Path (Join-Path $TargetDir $item) $rel
            $destDir  = Split-Path -Parent $destFile
            if (-not (Test-Path $destDir)) { New-Item -ItemType Directory -Force -Path $destDir | Out-Null }
            Copy-Item $_.FullName $destFile -Force
            $script:copiedFiles += $destFile
        }
    } else {
        $destFile = Join-Path $TargetDir $item
        Copy-Item $src $destFile -Force
        $copiedFiles += $destFile
    }
}

# ── Apply replacements (in the TARGET only — template stays pristine) ────────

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

$copiedFiles | Where-Object { $_ -match '\.(md|yaml)$' } | ForEach-Object { Replace-In-File $_ }

# ── Record the install in the target ─────────────────────────────────────────

$installRecord = [ordered]@{
    projectName   = $projectName
    backendDir    = $backendDir
    frontendDir   = $frontendDir
    backendStack  = $backendStack
    frontendStack = $frontendStack
    backendUrl    = $backendUrl
    frontendUrl   = $frontendUrl
    dbUrl         = $dbUrl
    backendBuild  = $backendBuild
    backendTest   = $backendTest
    backendLint   = $backendLint
    frontendBuild = $frontendBuild
    frontendTest  = $frontendTest
    frontendLint  = $frontendLint
    mainBranch    = $mainBranch
    installedAt   = (Get-Date -Format 'yyyy-MM-dd HH:mm')
    templateRoot  = $TemplateRoot
}
$installRecord | ConvertTo-Json | Set-Content (Join-Path $TargetDir '.ai\pipeline.config.json') -Encoding UTF8

# ── Offer to save the profile for reuse ──────────────────────────────────────

if (-not $ConfigFile) {
    $slug = ($projectName.ToLower() -replace '[^a-z0-9]+', '-').Trim('-')
    if (-not $slug) { $slug = 'project' }
    $save = Read-Host "Save these answers as a reusable profile (configs\$slug.json)? (y/n)"
    if ($save -eq 'y') {
        $configsDir = Join-Path $TemplateRoot 'configs'
        if (-not (Test-Path $configsDir)) { New-Item -ItemType Directory -Force -Path $configsDir | Out-Null }
        $profilePath = Join-Path $configsDir "$slug.json"
        $installRecord.Remove('installedAt')
        $installRecord.Remove('templateRoot')
        $installRecord | ConvertTo-Json | Set-Content $profilePath -Encoding UTF8
        Write-Host "Profile saved: $profilePath" -ForegroundColor Green
        Write-Host "Reinstall/update later with:"
        Write-Host "  .\scripts\setup.ps1 -TargetDir `"$TargetDir`" -ConfigFile `"configs\$slug.json`" -Force" -ForegroundColor Yellow
    }
}

# ── Done ─────────────────────────────────────────────────────────────────────

Write-Host ""
Write-Host "Done! Pipeline installed in: $TargetDir" -ForegroundColor Green
Write-Host ""
Write-Host "Next steps (in the target project):" -ForegroundColor Cyan
Write-Host "  1. Fill in the TODO sections in CLAUDE.md (stack conventions)"
Write-Host "  2. Fill in AGENTS.md implementation rules"
Write-Host "  3. Fill in GEMINI.md (project overview)"
Write-Host "  4. Fill in docs/agents/00-operating-rules.md (dev setup)"
Write-Host "  5. Complete docs/agents/backend-map.md and frontend-map.md"
Write-Host "     (describe your module structure for Gemini to use during discovery)"
Write-Host "  6. If using CodeGraph: run 'codegraph init -i' in the project root"
Write-Host ""
Write-Host "To start the pipeline, tell Claude:"
Write-Host '  "I want to add [feature]. Orchestrate the full pipeline."' -ForegroundColor Yellow
Write-Host ""
