# setup.ps1 - AI Pipeline Setup (clone-per-project)
#
# Model: this repository is the template. For each new project you CLONE it,
# run this script once, and the project code lives INSIDE the clone
# (as subdirectories). For another project, clone the template again.
#
# The script personalizes all pipeline files in place and records the
# applied values in .ai/pipeline.config.json (which also marks the clone
# as "already set up").
#
# Usage:
#   .\scripts\setup.ps1
#       Interactive: asks for all project values.
#
#   .\scripts\setup.ps1 -ConfigFile configs\miapp.json
#       Non-interactive: reads answers from a saved profile.
#
#   .\scripts\setup.ps1 -ConfigFile configs\miapp.json -Force
#       Re-runs setup even if this clone was already personalized.

param(
    [string]$ConfigFile,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
$RepoRoot = Split-Path -Parent $PSScriptRoot

Write-Host ""
Write-Host "AI Pipeline Setup (clone-per-project)" -ForegroundColor Cyan
Write-Host "====================================="
Write-Host "Repo: $RepoRoot"
Write-Host ""

# --- Guard: already personalized? -------------------------------------------

$marker = Join-Path $RepoRoot '.ai\pipeline.config.json'
if ((Test-Path $marker) -and -not $Force) {
    Write-Host "This clone is already set up (.ai\pipeline.config.json exists)." -ForegroundColor Yellow
    Write-Host "For a new project, clone the template repository again."
    Write-Host "To re-run setup on this clone anyway, use -Force."
    exit 1
}

# --- Gather project info (from profile or interactively) ---------------------

if ($ConfigFile) {
    $cfgPath = (Resolve-Path $ConfigFile).Path
    Write-Host "Loading profile: $cfgPath"
    $cfg = Get-Content $cfgPath -Raw -Encoding UTF8 | ConvertFrom-Json

    $projectName     = $cfg.projectName
    $repoMode        = $cfg.repoMode
    $backendDir      = $cfg.backendDir
    $frontendDir     = $cfg.frontendDir
    $backendRepoUrl  = $cfg.backendRepoUrl
    $frontendRepoUrl = $cfg.frontendRepoUrl
    $backendStack    = $cfg.backendStack
    $frontendStack   = $cfg.frontendStack
    $backendUrl      = $cfg.backendUrl
    $frontendUrl     = $cfg.frontendUrl
    $dbUrl           = $cfg.dbUrl
    $backendBuild    = $cfg.backendBuild
    $backendTest     = $cfg.backendTest
    $backendLint     = $cfg.backendLint
    $frontendBuild   = $cfg.frontendBuild
    $frontendTest    = $cfg.frontendTest
    $frontendLint    = $cfg.frontendLint
    $mainBranch      = $cfg.mainBranch

    if (-not $projectName -or -not $mainBranch) {
        Write-Host "Profile is missing required fields (projectName, mainBranch)." -ForegroundColor Red
        exit 1
    }
    if (-not $repoMode) { $repoMode = 'monorepo' }
} else {
    $projectName = Read-Host "Project name (e.g. MyApp)"

    Write-Host ""
    Write-Host "Project structure:" -ForegroundColor Cyan
    Write-Host "  1) monorepo  - the project code is committed in THIS repository"
    Write-Host "  2) workspace - backend/frontend are separate git repos cloned inside (gitignored here)"
    $modeChoice = Read-Host "Choose (1/2)"
    if ($modeChoice -eq '2') { $repoMode = 'workspace' } else { $repoMode = 'monorepo' }

    $backendDir     = Read-Host "Backend directory name (e.g. my-backend)"
    $frontendDir    = Read-Host "Frontend directory name (e.g. my-frontend, or leave blank if none)"

    $backendRepoUrl  = ''
    $frontendRepoUrl = ''
    if ($repoMode -eq 'workspace') {
        $backendRepoUrl = Read-Host "Backend repo URL to clone into $backendDir (leave blank to skip)"
        if ($frontendDir) {
            $frontendRepoUrl = Read-Host "Frontend repo URL to clone into $frontendDir (leave blank to skip)"
        }
    }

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
Write-Host "  Project:   $projectName"
Write-Host "  Mode:      $repoMode"
Write-Host "  Backend:   $backendDir ($backendStack)"
Write-Host "  Frontend:  $(if ($frontendDir) { "$frontendDir ($frontendStack)" } else { 'none' })"
Write-Host "  Branch:    $mainBranch"
Write-Host ""

if (-not $Force) {
    $confirm = Read-Host "Proceed? (y/n)"
    if ($confirm -ne 'y') {
        Write-Host "Aborted." -ForegroundColor Red
        exit 1
    }
}

# --- Apply replacements in place ---------------------------------------------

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

# Never touch .git, dependencies, build artifacts, or the project code dirs
$excludeDirs = @('\.git', 'node_modules', 'dist', 'build', '\.next', 'coverage')
if ($backendDir)  { $excludeDirs += [regex]::Escape($backendDir) }
if ($frontendDir) { $excludeDirs += [regex]::Escape($frontendDir) }
$excludePattern = '\\(' + ($excludeDirs -join '|') + ')\\'

$files = Get-ChildItem -Path $RepoRoot -Recurse -Include "*.md","*.yaml" |
         Where-Object { $_.FullName -notmatch $excludePattern }

foreach ($file in $files) {
    Replace-In-File $file.FullName
}

# --- Workspace mode: gitignore project dirs and optionally clone them --------

if ($repoMode -eq 'workspace') {
    $giPath = Join-Path $RepoRoot '.gitignore'
    $giContent = ''
    if (Test-Path $giPath) { $giContent = Get-Content $giPath -Raw -Encoding UTF8 }
    $giAppend = @()
    foreach ($dir in @($backendDir, $frontendDir)) {
        if ($dir -and ($giContent -notmatch [regex]::Escape("$dir/"))) { $giAppend += "$dir/" }
    }
    if ($giAppend.Count -gt 0) {
        $block = "`r`n# Project repos cloned inside this workspace (their own git history)`r`n" + ($giAppend -join "`r`n") + "`r`n"
        Add-Content $giPath $block -Encoding UTF8
        Write-Host "Added to .gitignore: $($giAppend -join ', ')"
    }

    foreach ($pair in @(@($backendRepoUrl, $backendDir), @($frontendRepoUrl, $frontendDir))) {
        $url = $pair[0]; $dir = $pair[1]
        if ($url -and $dir) {
            $dest = Join-Path $RepoRoot $dir
            if (Test-Path $dest) {
                Write-Host "Skipping clone: $dir already exists." -ForegroundColor Yellow
            } else {
                Write-Host "Cloning $url -> $dir ..."
                git clone $url $dest
            }
        }
    }
}

# --- Record the setup ---------------------------------------------------------

$record = [ordered]@{
    projectName     = $projectName
    repoMode        = $repoMode
    backendDir      = $backendDir
    frontendDir     = $frontendDir
    backendRepoUrl  = $backendRepoUrl
    frontendRepoUrl = $frontendRepoUrl
    backendStack    = $backendStack
    frontendStack   = $frontendStack
    backendUrl      = $backendUrl
    frontendUrl     = $frontendUrl
    dbUrl           = $dbUrl
    backendBuild    = $backendBuild
    backendTest     = $backendTest
    backendLint     = $backendLint
    frontendBuild   = $frontendBuild
    frontendTest    = $frontendTest
    frontendLint    = $frontendLint
    mainBranch      = $mainBranch
    setupAt         = (Get-Date -Format 'yyyy-MM-dd HH:mm')
}
$record | ConvertTo-Json | Set-Content $marker -Encoding UTF8

# --- Offer to save a reusable profile -----------------------------------------

if (-not $ConfigFile) {
    $slug = ($projectName.ToLower() -replace '[^a-z0-9]+', '-').Trim('-')
    if (-not $slug) { $slug = 'project' }
    $save = Read-Host "Save these answers as a profile (configs\$slug.json) for future clones? (y/n)"
    if ($save -eq 'y') {
        $configsDir = Join-Path $RepoRoot 'configs'
        if (-not (Test-Path $configsDir)) { New-Item -ItemType Directory -Force -Path $configsDir | Out-Null }
        $record.Remove('setupAt')
        $record | ConvertTo-Json | Set-Content (Join-Path $configsDir "$slug.json") -Encoding UTF8
        Write-Host "Profile saved: configs\$slug.json" -ForegroundColor Green
    }
}

# --- Done ----------------------------------------------------------------------

Write-Host ""
Write-Host "Done! This clone is now the '$projectName' workspace." -ForegroundColor Green
Write-Host ""
Write-Host "Recommended: point this clone's git remote at the project's own repo" -ForegroundColor Cyan
Write-Host "(keep the template as a second remote to pull pipeline updates):"
Write-Host "  git remote rename origin template"
Write-Host "  git remote add origin <your-project-repo-url>"
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Cyan
Write-Host "  1. Fill in the TODO sections in CLAUDE.md (stack conventions)"
Write-Host "  2. Fill in AGENTS.md implementation rules"
Write-Host "  3. Fill in GEMINI.md (project overview)"
Write-Host "  4. Fill in docs/agents/00-operating-rules.md (dev setup)"
Write-Host "  5. Complete docs/agents/backend-map.md and frontend-map.md"
Write-Host "  6. If using CodeGraph: run 'codegraph init -i' here"
Write-Host ""
Write-Host "To start the pipeline, tell Claude:"
Write-Host '  "I want to add [feature]. Orchestrate the full pipeline."' -ForegroundColor Yellow
Write-Host ""
