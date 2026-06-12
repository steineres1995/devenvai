# Pester v5 tests for the pipeline template:
#   - guard-git.ps1 / guard-files.ps1 PreToolUse hooks
#   - setup.ps1 smoke test (non-interactive, profile-driven)
# Run locally:  Invoke-Pester -Path tests -Output Detailed

BeforeAll {
    $RepoRoot  = Split-Path -Parent $PSScriptRoot
    $GuardGit  = Join-Path $RepoRoot 'scripts\hooks\guard-git.ps1'
    $GuardFile = Join-Path $RepoRoot 'scripts\hooks\guard-files.ps1'

    function Invoke-Guard {
        param([string]$Script, [string]$Json)
        $out = $Json | powershell.exe -NoProfile -ExecutionPolicy Bypass -File $Script 2>&1
        [pscustomobject]@{ ExitCode = $LASTEXITCODE; Output = ($out | Out-String).Trim() }
    }

    function New-TempGitRepo {
        param([string]$Branch)
        $dir = Join-Path $env:TEMP ("guard-test-" + [guid]::NewGuid().ToString('N').Substring(0, 8))
        New-Item -ItemType Directory -Path $dir | Out-Null
        git -C $dir init -q -b $Branch 2>$null
        Set-Content (Join-Path $dir 'x.txt') 'x'
        git -C $dir add . 2>$null
        git -C $dir -c user.email=t@t -c user.name=t commit -q -m init 2>$null
        $dir
    }

    function GitCmdJson {
        param([string]$Command, [string]$Cwd)
        (@{ tool_input = @{ command = $Command }; cwd = $Cwd } | ConvertTo-Json -Compress)
    }
}

Describe 'guard-git hook' {
    BeforeAll {
        $masterRepo  = New-TempGitRepo -Branch 'master'
        $featureRepo = New-TempGitRepo -Branch 'feature/test'
    }
    AfterAll {
        Remove-Item $masterRepo, $featureRepo -Recurse -Force -Confirm:$false -ErrorAction SilentlyContinue
    }

    It 'blocks push to a protected branch' {
        (Invoke-Guard $GuardGit (GitCmdJson 'git push origin main' $featureRepo)).ExitCode | Should -Be 2
    }
    It 'blocks force push even to a feature branch' {
        (Invoke-Guard $GuardGit (GitCmdJson 'git push --force origin feature/x' $featureRepo)).ExitCode | Should -Be 2
    }
    It 'blocks git merge' {
        (Invoke-Guard $GuardGit (GitCmdJson 'git merge feature/x' $featureRepo)).ExitCode | Should -Be 2
    }
    It 'allows git merge --abort' {
        (Invoke-Guard $GuardGit (GitCmdJson 'git merge --abort' $featureRepo)).ExitCode | Should -Be 0
    }
    It 'allows read-only merge plumbing like git merge-base' {
        (Invoke-Guard $GuardGit (GitCmdJson 'git merge-base --is-ancestor a b' $featureRepo)).ExitCode | Should -Be 0
    }
    It 'allows push to a feature branch' {
        (Invoke-Guard $GuardGit (GitCmdJson 'git push origin feature/certs-api' $featureRepo)).ExitCode | Should -Be 0
    }
    It 'blocks commit while standing on a protected branch' {
        (Invoke-Guard $GuardGit (GitCmdJson 'git commit -m feat' $masterRepo)).ExitCode | Should -Be 2
    }
    It 'allows commit on a feature branch' {
        (Invoke-Guard $GuardGit (GitCmdJson 'git commit -m feat' $featureRepo)).ExitCode | Should -Be 0
    }
    It 'ignores non-git commands' {
        (Invoke-Guard $GuardGit (GitCmdJson 'ls -la' $featureRepo)).ExitCode | Should -Be 0
    }
    It 'never blocks on unparseable input' {
        (Invoke-Guard $GuardGit 'not json at all').ExitCode | Should -Be 0
    }
    It 'honors the GITFLOW_GUARD_ALLOW escape hatch' {
        $env:GITFLOW_GUARD_ALLOW = '1'
        try {
            (Invoke-Guard $GuardGit (GitCmdJson 'git push origin main' $featureRepo)).ExitCode | Should -Be 0
        } finally {
            Remove-Item Env:GITFLOW_GUARD_ALLOW -ErrorAction SilentlyContinue
        }
    }
    It 'honors the one-shot .ai/guard-allow marker and consumes it' {
        $marker = Join-Path $RepoRoot '.ai\guard-allow'
        Set-Content $marker 'authorized by human'
        try {
            (Invoke-Guard $GuardGit (GitCmdJson 'git push origin main' $featureRepo)).ExitCode | Should -Be 0
            $marker | Should -Not -Exist
            # next call without marker is blocked again
            (Invoke-Guard $GuardGit (GitCmdJson 'git push origin main' $featureRepo)).ExitCode | Should -Be 2
        } finally {
            Remove-Item $marker -Force -Confirm:$false -ErrorAction SilentlyContinue
        }
    }
    It 'reports the reason on stderr when blocking' {
        (Invoke-Guard $GuardGit (GitCmdJson 'git push origin main' $featureRepo)).Output | Should -Match 'GitFlow guard'
    }
}

Describe 'guard-files hook' {
    It 'blocks edits to .env' {
        $json = (@{ tool_input = @{ file_path = 'C:\proj\.env' } } | ConvertTo-Json -Compress)
        (Invoke-Guard $GuardFile $json).ExitCode | Should -Be 2
    }
    It 'blocks edits to .env.local' {
        $json = (@{ tool_input = @{ file_path = 'C:\proj\.env.local' } } | ConvertTo-Json -Compress)
        (Invoke-Guard $GuardFile $json).ExitCode | Should -Be 2
    }
    It 'allows files that merely contain env in the name' {
        $json = (@{ tool_input = @{ file_path = 'C:\proj\src\environment.ts' } } | ConvertTo-Json -Compress)
        (Invoke-Guard $GuardFile $json).ExitCode | Should -Be 0
    }
    It 'allows regular source files' {
        $json = (@{ tool_input = @{ file_path = 'C:\proj\src\app.service.ts' } } | ConvertTo-Json -Compress)
        (Invoke-Guard $GuardFile $json).ExitCode | Should -Be 0
    }
}

Describe 'setup.ps1 smoke test' {
    BeforeAll {
        $tmp = Join-Path $env:TEMP ("setup-test-" + [guid]::NewGuid().ToString('N').Substring(0, 8))
        # Copy the template (sans .git and project dirs) to a temp workspace
        robocopy $RepoRoot $tmp /E /XD .git node_modules dist build tests /NFL /NDL /NJH /NJS /NP | Out-Null
        # Run setup non-interactively with the example profile
        & (Join-Path $tmp 'scripts\setup.ps1') -ConfigFile (Join-Path $tmp 'configs\example.json') -Force | Out-Null
    }
    AfterAll {
        Remove-Item $tmp -Recurse -Force -Confirm:$false -ErrorAction SilentlyContinue
    }

    It 'writes the pipeline.config.json marker' {
        Join-Path $tmp '.ai\pipeline.config.json' | Should -Exist
    }
    It 'records the project name in the marker' {
        (Get-Content (Join-Path $tmp '.ai\pipeline.config.json') -Raw | ConvertFrom-Json).projectName | Should -Be 'MyApp'
    }
    It 'replaces [PROJECT_NAME] in the agent docs' {
        $rules = Get-Content (Join-Path $tmp 'docs\agents\00-operating-rules.md') -Raw
        $rules | Should -Not -Match '\[PROJECT_NAME\]'
        $rules | Should -Match 'MyApp'
    }
    It 'replaces build commands in AGENTS.md' {
        $agents = Get-Content (Join-Path $tmp 'AGENTS.md') -Raw
        $agents | Should -Not -Match '\[BACKEND_BUILD_CMD\]'
        $agents | Should -Match 'pnpm run build'
    }
    It 'gitignores project dirs in workspace mode' {
        $gi = Get-Content (Join-Path $tmp '.gitignore') -Raw
        $gi | Should -Match 'myapp-backend/'
        $gi | Should -Match 'myapp-frontend/'
    }
    It 'refuses to run twice without -Force' {
        & (Join-Path $tmp 'scripts\setup.ps1') -ConfigFile (Join-Path $tmp 'configs\example.json') 2>$null | Out-Null
        $LASTEXITCODE | Should -Be 1
    }
}
