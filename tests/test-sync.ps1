#requires -Version 5.1
<#
Runs isolated integration tests. All fixtures, destinations, and backups are
under a new directory in the system temporary directory. Real installed skill
directories and the real repository's skills are never modified.
The temporary directory is retained for inspection and reported at completion.
#>
[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$testRoot = Join-Path ([IO.Path]::GetTempPath()) ('wd-skills-test-' + [Guid]::NewGuid().ToString('N'))
[IO.Directory]::CreateDirectory($testRoot) | Out-Null
$fixture = Join-Path $testRoot 'repository'
$fixtureScripts = Join-Path $fixture 'scripts'
[IO.Directory]::CreateDirectory($fixtureScripts) | Out-Null
$originalScript = Join-Path (Split-Path -Parent $PSScriptRoot) 'scripts\sync-skills.ps1'
$sync = Join-Path $fixtureScripts 'sync-skills.ps1'
Copy-Item -LiteralPath $originalScript -Destination $sync
foreach ($name in @('wd-funding', 'wd-ppt', 'wd-project', 'wd-writing', 'wd-prompt', 'wd-patent')) {
    $folder = Join-Path $fixture ('skills\' + $name)
    [IO.Directory]::CreateDirectory((Join-Path $folder 'references')) | Out-Null
    [IO.Directory]::CreateDirectory((Join-Path $folder 'empty')) | Out-Null
    Set-Content -LiteralPath (Join-Path $folder 'SKILL.md') -Value ('# ' + $name) -Encoding UTF8
    Set-Content -LiteralPath (Join-Path $folder 'references\example.md') -Value ('Example for ' + $name) -Encoding UTF8
}
$destination = Join-Path $testRoot 'client\skills'
$backups = Join-Path $testRoot 'backups'
$passed = 0
$failureState = @{ Destination = $null; LegacySource = $null }

function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) { throw "ASSERTION FAILED: $Message" }
}

function Assert-Throws {
    param([scriptblock]$Action, [string]$Pattern, [string]$Message)
    $threw = $false
    try { & $Action | Out-Null }
    catch {
        $threw = $true
        if ($_.Exception.Message -notmatch $Pattern) { throw "Unexpected rejection for ${Message}: $($_.Exception.Message)" }
    }
    Assert-True $threw $Message
}

function Complete-Test {
    param([string]$Name)
    $script:passed++
    Write-Host ("PASS {0}: {1}" -f $script:passed, $Name)
}

function Move-Item {
    [CmdletBinding()]
    param([string]$LiteralPath, [string]$Destination)
    if ($failureState.Destination -and $Destination -eq $failureState.Destination -and (Split-Path -Leaf $LiteralPath) -eq 'new') {
        throw 'Injected deployment failure for rollback verification.'
    }
    if ($failureState.LegacySource -and $LiteralPath -eq $failureState.LegacySource -and (Split-Path -Leaf $Destination) -eq 'retired-wd-research') {
        throw 'Injected retirement failure for rollback verification.'
    }
    Microsoft.PowerShell.Management\Move-Item -LiteralPath $LiteralPath -Destination $Destination -ErrorAction Stop
}

function Invoke-TestGit {
    param([string[]]$Arguments)
    $ErrorActionPreference = 'Continue'
    $output = @(& git @Arguments 2>&1)
    if ($LASTEXITCODE -ne 0) { throw ('Fixture Git command failed: ' + ($output -join ' ')) }
    return $output
}

try {
    $preview = @(& $sync -Destination $destination -BackupRoot $backups)
    Assert-True ($preview.Count -eq 6) 'Preview returns six skill objects.'
    Assert-True (@($preview | Where-Object { $_.Action -ne 'Create' -or $_.Applied -or $_.Mode -ne 'Preview' }).Count -eq 0) 'Preview reports creates without applying.'
    Assert-True (-not (Test-Path -LiteralPath $destination)) 'Preview must not create destination.'
    Assert-True (-not (Test-Path -LiteralPath $backups)) 'Preview must not create backup root.'
    Complete-Test 'preview performs no writes'

    $created = @(& $sync -Destination $destination -BackupRoot $backups -Apply)
    Assert-True ($created.Count -eq 6 -and @($created | Where-Object { -not $_.Applied -or $_.Action -ne 'Create' }).Count -eq 0) 'All six skills are created.'
    foreach ($result in $created) {
        Assert-True (Test-Path -LiteralPath (Join-Path $result.Destination 'empty') -PathType Container) 'Empty directories are preserved.'
        Assert-True ($result.FileCount -eq 2) 'File count includes nested files.'
    }
    Complete-Test 'first install copies all files and empty directories'

    $installedFile = Join-Path $destination 'wd-ppt\SKILL.md'
    $markerTime = ([datetime]'2020-01-02T03:04:05Z').ToUniversalTime()
    (Get-Item -LiteralPath $installedFile).LastWriteTimeUtc = $markerTime
    $unchanged = @(& $sync -Destination $destination -BackupRoot $backups -Apply)
    Assert-True (@($unchanged | Where-Object { $_.Action -ne 'Unchanged' -or $_.Applied }).Count -eq 0) 'Identical trees are unchanged.'
    Assert-True ((Get-Item -LiteralPath $installedFile).LastWriteTimeUtc -eq $markerTime) 'Identical files are not rewritten.'
    Assert-True (@(Get-ChildItem -LiteralPath $backups -Force).Count -eq 0) 'Identical install creates no backup operations.'
    Complete-Test 'identical content is not rewritten'

    $unrelated = Join-Path $destination 'unrelated-skill'
    [IO.Directory]::CreateDirectory($unrelated) | Out-Null
    $unrelatedFile = Join-Path $unrelated 'keep.txt'
    Set-Content -LiteralPath $unrelatedFile -Value 'Preserve me' -Encoding UTF8
    $unrelatedHash = (Get-FileHash -LiteralPath $unrelatedFile -Algorithm SHA256).Hash
    $oldHash = (Get-FileHash -LiteralPath $installedFile -Algorithm SHA256).Hash
    Set-Content -LiteralPath (Join-Path $destination 'wd-ppt\old-only.txt') -Value 'old file' -Encoding UTF8
    Set-Content -LiteralPath (Join-Path $fixture 'skills\wd-ppt\SKILL.md') -Value '# Updated presentation skill' -Encoding UTF8
    $changedPreview = @(& $sync -Destination $destination -BackupRoot $backups -Skill wd-ppt)
    Assert-True ($changedPreview[0].Action -eq 'Replace' -and -not $changedPreview[0].Applied) 'Changed preview reports replacement.'
    Assert-True ((Get-FileHash -LiteralPath $installedFile -Algorithm SHA256).Hash -eq $oldHash) 'Changed preview preserves installed content.'
    $replaced = @(& $sync -Destination $destination -BackupRoot $backups -Skill wd-ppt -Apply)
    Assert-True ($replaced[0].Action -eq 'Replace' -and $replaced[0].Applied) 'Changed skill is replaced.'
    Assert-True ((Get-FileHash -LiteralPath (Join-Path $replaced[0].BackupPath 'SKILL.md') -Algorithm SHA256).Hash -eq $oldHash) 'Backup preserves previous content.'
    Assert-True (Test-Path -LiteralPath (Join-Path $replaced[0].BackupPath 'old-only.txt')) 'Backup preserves files absent from new source.'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $destination 'wd-ppt\old-only.txt'))) 'Replacement removes obsolete files from active skill by moving the old tree.'
    Assert-True ((Get-FileHash -LiteralPath $unrelatedFile -Algorithm SHA256).Hash -eq $unrelatedHash) 'Unrelated skill remains unchanged.'
    Complete-Test 'changed skill is backed up and unrelated skills are preserved'

    $dependencyDestination = Join-Path $testRoot 'dependency-client\skills'
    $dependency = @(& $sync -Destination $dependencyDestination -BackupRoot $backups -Skill wd-project -Apply)
    Assert-True ($dependency.Count -eq 1 -and $dependency[0].Skill -eq 'wd-project' -and -not $dependency[0].DependencyAdded) 'Project installs independently.'
    Assert-True (Test-Path -LiteralPath (Join-Path $dependencyDestination 'wd-project\SKILL.md')) 'Project is installed.'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $dependencyDestination 'wd-ppt'))) 'Unselected skills are not installed.'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $dependencyDestination 'wd-funding'))) 'Project does not install funding.'
    Complete-Test 'project installs without a funding dependency'

    $legacyPath = Join-Path $dependencyDestination 'wd-research'
    [IO.Directory]::CreateDirectory((Join-Path $legacyPath 'references')) | Out-Null
    Set-Content -LiteralPath (Join-Path $legacyPath 'SKILL.md') -Value '# User research version' -Encoding UTF8
    Set-Content -LiteralPath (Join-Path $legacyPath 'references\local-notes.md') -Value 'Preserve local additions' -Encoding UTF8
    $legacyHash = (Get-FileHash -LiteralPath (Join-Path $legacyPath 'SKILL.md') -Algorithm SHA256).Hash
    $notesHash = (Get-FileHash -LiteralPath (Join-Path $legacyPath 'references\local-notes.md') -Algorithm SHA256).Hash
    $projectTime = (Get-Item -LiteralPath (Join-Path $dependencyDestination 'wd-project\SKILL.md')).LastWriteTimeUtc
    $backupCount = @(Get-ChildItem -LiteralPath $backups -Force).Count
    $legacyPreview = @(& $sync -Destination $dependencyDestination -BackupRoot $backups -Skill wd-project)
    Assert-True ($legacyPreview.Count -eq 1 -and $legacyPreview[0].Action -eq 'Unchanged' -and $legacyPreview[0].LegacyAction -eq 'Archive' -and -not $legacyPreview[0].Applied) 'Preview includes retirement for an unchanged project.'
    Assert-True (Test-Path -LiteralPath $legacyPath) 'Preview leaves legacy research active.'
    Assert-True (@(Get-ChildItem -LiteralPath $backups -Force).Count -eq $backupCount) 'Preview creates no backup.'
    $retirement = @(& $sync -Destination $dependencyDestination -BackupRoot $backups -Skill wd-project -Apply)
    Assert-True ($retirement[0].Applied -and $retirement[0].RetiredSkill -eq 'wd-research') 'An unchanged project still retires research.'
    Assert-True (-not (Test-Path -LiteralPath $legacyPath)) 'Research leaves the scanned skills directory.'
    Assert-True ((Get-FileHash -LiteralPath (Join-Path $retirement[0].RetiredBackupPath 'SKILL.md') -Algorithm SHA256).Hash -eq $legacyHash) 'Retired backup retains the original entry point.'
    Assert-True ((Get-FileHash -LiteralPath (Join-Path $retirement[0].RetiredBackupPath 'references\local-notes.md') -Algorithm SHA256).Hash -eq $notesHash) 'Retired backup retains user additions.'
    Assert-True ((Get-Item -LiteralPath (Join-Path $dependencyDestination 'wd-project\SKILL.md')).LastWriteTimeUtc -eq $projectTime) 'Retirement alone does not rewrite the project.'
    $backupCount = @(Get-ChildItem -LiteralPath $backups -Force).Count
    $repeatRetirement = @(& $sync -Destination $dependencyDestination -BackupRoot $backups -Skill wd-project -Apply)
    Assert-True (-not $repeatRetirement[0].Applied -and $repeatRetirement[0].LegacyAction -eq 'None') 'Repeated retirement is a no-op.'
    Assert-True (@(Get-ChildItem -LiteralPath $backups -Force).Count -eq $backupCount) 'Repeated retirement creates no backup.'
    Complete-Test 'retirement preview, unchanged project migration, and repeat are safe'

    $freshDestination = Join-Path $testRoot 'fresh-migration\skills'
    [IO.Directory]::CreateDirectory((Join-Path $freshDestination 'wd-research')) | Out-Null
    Set-Content -LiteralPath (Join-Path $freshDestination 'wd-research\SKILL.md') -Value '# Legacy' -Encoding UTF8
    $unselected = @(& $sync -Destination $freshDestination -BackupRoot $backups -Skill wd-writing -Apply)
    Assert-True (Test-Path -LiteralPath (Join-Path $freshDestination 'wd-research\SKILL.md')) 'Unselected project does not retire research.'
    $freshMigration = @(& $sync -Destination $freshDestination -BackupRoot $backups -Skill wd-project -Apply)
    Assert-True ($freshMigration[0].Action -eq 'Create' -and $freshMigration[0].RetiredBackupPath) 'First project install archives existing research.'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $freshDestination 'wd-research'))) 'First migration removes the old active entry.'
    Complete-Test 'first project install migrates research and unrelated selections leave it alone'

    $rollbackDestination = Join-Path $testRoot 'migration-rollback\skills'
    [IO.Directory]::CreateDirectory((Join-Path $rollbackDestination 'wd-project')) | Out-Null
    [IO.Directory]::CreateDirectory((Join-Path $rollbackDestination 'wd-research')) | Out-Null
    Set-Content -LiteralPath (Join-Path $rollbackDestination 'wd-project\SKILL.md') -Value '# Old alias' -Encoding UTF8
    Set-Content -LiteralPath (Join-Path $rollbackDestination 'wd-research\SKILL.md') -Value '# Research to retain' -Encoding UTF8
    $rollbackProjectHash = (Get-FileHash -LiteralPath (Join-Path $rollbackDestination 'wd-project\SKILL.md') -Algorithm SHA256).Hash
    $rollbackResearchHash = (Get-FileHash -LiteralPath (Join-Path $rollbackDestination 'wd-research\SKILL.md') -Algorithm SHA256).Hash
    $failureState.Destination = Join-Path $rollbackDestination 'wd-project'
    Assert-Throws { & $sync -Destination $rollbackDestination -BackupRoot $backups -Skill wd-project -Apply } 'Injected deployment failure' 'Failed project deployment must preserve research.'
    $failureState.Destination = $null
    $failureState.LegacySource = Join-Path $rollbackDestination 'wd-research'
    Assert-Throws { & $sync -Destination $rollbackDestination -BackupRoot $backups -Skill wd-project -Apply } 'Injected retirement failure' 'Failed retirement must roll back project installation.'
    $failureState.LegacySource = $null
    Assert-True ((Get-FileHash -LiteralPath (Join-Path $rollbackDestination 'wd-project\SKILL.md') -Algorithm SHA256).Hash -eq $rollbackProjectHash) 'Rollback restores old project.'
    Assert-True ((Get-FileHash -LiteralPath (Join-Path $rollbackDestination 'wd-research\SKILL.md') -Algorithm SHA256).Hash -eq $rollbackResearchHash) 'Rollback retains research.'
    Complete-Test 'deployment and retirement failures retain both previous skills'

    $legacyFileDestination = Join-Path $testRoot 'legacy-file\skills'
    [IO.Directory]::CreateDirectory($legacyFileDestination) | Out-Null
    Set-Content -LiteralPath (Join-Path $legacyFileDestination 'wd-research') -Value 'not a directory' -Encoding UTF8
    Assert-Throws { & $sync -Destination $legacyFileDestination -BackupRoot $backups -Skill wd-project -Apply } 'Expected a directory' 'A legacy name occupied by a file is rejected.'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $legacyFileDestination 'wd-project'))) 'Legacy preflight failure does not deploy project.'
    $legacyLinkDestination = Join-Path $testRoot 'legacy-junction\skills'
    [IO.Directory]::CreateDirectory((Join-Path $legacyLinkDestination 'wd-research')) | Out-Null
    $legacyOutside = Join-Path $testRoot 'legacy-outside'
    [IO.Directory]::CreateDirectory($legacyOutside) | Out-Null
    New-Item -ItemType Junction -Path (Join-Path $legacyLinkDestination 'wd-research\external') -Target $legacyOutside | Out-Null
    Assert-Throws { & $sync -Destination $legacyLinkDestination -BackupRoot $backups -Skill wd-project,wd-writing -Apply } 'junctions' 'Nested legacy links are rejected during preflight.'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $legacyLinkDestination 'wd-project')) -and -not (Test-Path -LiteralPath (Join-Path $legacyLinkDestination 'wd-writing'))) 'Legacy preflight failure deploys no selected skills.'
    Assert-Throws { & $sync -Destination $destination -BackupRoot $backups -Skill wd-research -Apply } 'ValidateSet|validation|valid' 'Retired skill cannot be selected.'
    Complete-Test 'unsafe legacy paths and retired selection are rejected before writes'

    $writingDestination = Join-Path $testRoot 'writing-client\skills'
    $writing = @(& $sync -Destination $writingDestination -BackupRoot $backups -Skill wd-writing -Apply)
    Assert-True ($writing.Count -eq 1 -and $writing[0].Skill -eq 'wd-writing' -and $writing[0].Applied) 'Writing can be installed independently.'
    Assert-True (Test-Path -LiteralPath (Join-Path $writingDestination 'wd-writing\SKILL.md')) 'Writing entry point is installed.'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $writingDestination 'wd-funding'))) 'Writing does not install unrelated skills.'
    Complete-Test 'writing installs independently without extra dependencies'

    Assert-Throws { & $sync -Destination (Join-Path $testRoot 'client\..\unsafe') -BackupRoot $backups -Apply } 'traversal' 'Traversal paths must fail.'
    Assert-Throws { & $sync -Destination (Join-Path $fixture 'nested-target') -BackupRoot $backups -Apply } 'identical or nested' 'Repository and destination must be separate.'
    Assert-Throws { & $sync -Destination $destination -BackupRoot (Join-Path $destination 'nested-backups') -Apply } 'identical or nested' 'Backups must be external.'
    Assert-Throws { & $sync -Destination ([IO.Path]::GetPathRoot($testRoot)) -BackupRoot $backups -Apply } 'filesystem root' 'Filesystem roots must fail.'
    Assert-Throws { & $sync -Destination 'relative\skills' -BackupRoot $backups -Apply } 'absolute' 'Relative destinations must fail.'
    Assert-Throws { & $sync -Destination $destination -BackupRoot $backups -Skill '..\not-a-skill' -Apply } 'ValidateSet|validation|valid' 'Unknown skill names must fail.'
    Complete-Test 'unsafe paths and unknown skills are rejected'

    $outside = Join-Path $testRoot 'outside'
    [IO.Directory]::CreateDirectory($outside) | Out-Null
    $outsideFile = Join-Path $outside 'marker.txt'
    Set-Content -LiteralPath $outsideFile -Value 'must stay intact' -Encoding UTF8
    $junction = Join-Path $testRoot 'junction-client'
    New-Item -ItemType Junction -Path $junction -Target $outside | Out-Null
    Assert-Throws { & $sync -Destination (Join-Path $junction 'skills') -BackupRoot $backups -Apply } 'junctions' 'Junction ancestors must fail.'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $outside 'skills'))) 'Junction target receives no writes.'
    $nestedLink = Join-Path $destination 'wd-project\external'
    New-Item -ItemType Junction -Path $nestedLink -Target $outside | Out-Null
    Assert-Throws { & $sync -Destination $destination -BackupRoot $backups -Skill wd-project -Apply } 'junctions' 'Nested destination junction must fail.'
    Assert-True ((Get-Content -LiteralPath $outsideFile -Raw).Trim() -eq 'must stay intact') 'External junction data is preserved.'
    $sourceLink = Join-Path $fixture 'skills\wd-funding\external'
    New-Item -ItemType Junction -Path $sourceLink -Target $outside | Out-Null
    Assert-Throws { & $sync -Destination $dependencyDestination -BackupRoot $backups -Skill wd-funding -Apply } 'junctions' 'Source junction must fail.'
    Complete-Test 'junctions in ancestors, installed skills, and source skills are rejected'

    $beforeFailure = (Get-FileHash -LiteralPath $installedFile -Algorithm SHA256).Hash
    Set-Content -LiteralPath (Join-Path $fixture 'skills\wd-ppt\SKILL.md') -Value '# Another update' -Encoding UTF8
    $failureState.Destination = Join-Path $destination 'wd-ppt'
    Assert-Throws { & $sync -Destination $destination -BackupRoot $backups -Skill wd-ppt -Apply } 'Injected deployment failure' 'Injected failure must be surfaced.'
    $failureState.Destination = $null
    Assert-True ((Get-FileHash -LiteralPath $installedFile -Algorithm SHA256).Hash -eq $beforeFailure) 'Deployment failure restores the previous installed tree.'
    Assert-True (@(Get-ChildItem -LiteralPath $backups -Directory | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'new\SKILL.md') }).Count -ge 1) 'Failed staging is retained for inspection.'
    Complete-Test 'deployment failure restores previous data and retains staging'

    $savedCodex = $env:CODEX_HOME
    $savedKimi = $env:KIMI_CODE_HOME
    try {
        $env:CODEX_HOME = Join-Path $testRoot 'codex-home'
        $env:KIMI_CODE_HOME = Join-Path $testRoot 'kimi-home'
        $codex = @(& $sync -Target Codex -BackupRoot $backups -Skill wd-ppt)
        $kimi = @(& $sync -Target KimiCode -BackupRoot $backups -Skill wd-ppt)
        Assert-True ($codex[0].Destination -eq (Join-Path $env:CODEX_HOME 'skills\wd-ppt')) 'CODEX_HOME selects the destination.'
        Assert-True ($kimi[0].Destination -eq (Join-Path $env:KIMI_CODE_HOME 'skills\wd-ppt')) 'KIMI_CODE_HOME selects the destination.'
        Assert-True (-not (Test-Path -LiteralPath $env:CODEX_HOME) -and -not (Test-Path -LiteralPath $env:KIMI_CODE_HOME)) 'Client previews create no directories.'
        foreach ($client in @('Claude', 'Agents')) {
            $custom = Join-Path $testRoot ($client + '-custom\skills')
            $result = @(& $sync -Target $client -Destination $custom -BackupRoot $backups -Skill wd-ppt)
            Assert-True ($result[0].Target -eq $client -and $result[0].Destination -eq (Join-Path $custom 'wd-ppt')) 'Custom destination works for every client.'
        }
    } finally {
        $env:CODEX_HOME = $savedCodex
        $env:KIMI_CODE_HOME = $savedKimi
    }
    Complete-Test 'client selection and environment overrides stay in isolated paths'

    $null = Get-Command git -ErrorAction Stop
    $gitRepo = Join-Path $testRoot 'git-repository'
    $remoteRepo = Join-Path $testRoot 'local-origin.git'
    $peerRepo = Join-Path $testRoot 'local-peer'
    $gitDestination = Join-Path $testRoot 'git-client\skills'
    [IO.Directory]::CreateDirectory((Join-Path $gitRepo 'scripts')) | Out-Null
    [IO.Directory]::CreateDirectory((Join-Path $gitRepo 'skills\wd-ppt')) | Out-Null
    $gitSync = Join-Path $gitRepo 'scripts\sync-skills.ps1'
    Copy-Item -LiteralPath $originalScript -Destination $gitSync
    Set-Content -LiteralPath (Join-Path $gitRepo 'skills\wd-ppt\SKILL.md') -Value '# Git version one' -Encoding UTF8
    Invoke-TestGit @('init', '--initial-branch=main', $gitRepo) | Out-Null
    Invoke-TestGit @('-C', $gitRepo, 'add', '--all') | Out-Null
    Invoke-TestGit @('-C', $gitRepo, '-c', 'user.name=WD Skills Test', '-c', 'user.email=wd-skills-test@example.invalid', 'commit', '-m', 'fixture') | Out-Null
    Assert-Throws { & $gitSync -Destination $gitDestination -BackupRoot $backups -Skill wd-ppt -Pull -Apply } 'origin remote' 'Pull without an origin must fail.'
    Assert-True (-not (Test-Path -LiteralPath $gitDestination)) 'Missing origin does not deploy skills.'
    Invoke-TestGit @('init', '--bare', '--initial-branch=main', $remoteRepo) | Out-Null
    Invoke-TestGit @('-C', $gitRepo, 'remote', 'add', 'origin', $remoteRepo) | Out-Null
    Invoke-TestGit @('-C', $gitRepo, 'push', '-u', 'origin', 'main') | Out-Null
    Set-Content -LiteralPath (Join-Path $gitRepo 'untracked.txt') -Value 'dirty fixture' -Encoding UTF8
    Assert-Throws { & $gitSync -Destination $gitDestination -BackupRoot $backups -Skill wd-ppt -Pull -Apply } 'clean repository' 'Dirty repository must fail.'
    Assert-True (-not (Test-Path -LiteralPath $gitDestination)) 'Dirty repository does not deploy skills.'
    # Preserve the dirty fixture file outside this repository instead of deleting it.
    Microsoft.PowerShell.Management\Move-Item -LiteralPath (Join-Path $gitRepo 'untracked.txt') -Destination (Join-Path $testRoot 'saved-untracked.txt')
    Complete-Test 'pull rejects missing origin and untracked modifications without deployment'

    Invoke-TestGit @('clone', $remoteRepo, $peerRepo) | Out-Null
    Set-Content -LiteralPath (Join-Path $peerRepo 'skills\wd-ppt\SKILL.md') -Value '# Git version two' -Encoding UTF8
    Invoke-TestGit @('-C', $peerRepo, 'add', '--all') | Out-Null
    Invoke-TestGit @('-C', $peerRepo, '-c', 'user.name=WD Skills Test', '-c', 'user.email=wd-skills-test@example.invalid', 'commit', '-m', 'remote update') | Out-Null
    Invoke-TestGit @('-C', $peerRepo, 'push') | Out-Null
    $headBeforePreview = @(Invoke-TestGit @('-C', $gitRepo, 'rev-parse', 'HEAD'))[0]
    $gitPreview = @(& $gitSync -Destination $gitDestination -BackupRoot $backups -Skill wd-ppt -Pull)
    Assert-True ($gitPreview[0].PullRequested -and -not $gitPreview[0].PullExecuted) 'Preview reports pull without executing it.'
    Assert-True (@(Invoke-TestGit @('-C', $gitRepo, 'rev-parse', 'HEAD'))[0] -eq $headBeforePreview) 'Preview does not change repository HEAD.'
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $gitRepo '.git\FETCH_HEAD'))) 'Preview does not fetch.'
    Assert-True (-not (Test-Path -LiteralPath $gitDestination)) 'Pull preview does not deploy.'
    $pulled = @(& $gitSync -Destination $gitDestination -BackupRoot $backups -Skill wd-ppt -Pull -Apply)
    Assert-True ($pulled[0].PullExecuted -and $pulled[0].Applied) 'Apply executes pull and deployment.'
    Assert-True ((Get-Content -LiteralPath (Join-Path $gitDestination 'wd-ppt\SKILL.md') -Raw).Trim() -eq '# Git version two') 'Deployment uses the newly pulled source.'
    Complete-Test 'pull preview does not fetch and apply installs a fast-forward update'

    Set-Content -LiteralPath (Join-Path $gitRepo 'local.txt') -Value 'local branch commit' -Encoding UTF8
    Invoke-TestGit @('-C', $gitRepo, 'add', '--all') | Out-Null
    Invoke-TestGit @('-C', $gitRepo, '-c', 'user.name=WD Skills Test', '-c', 'user.email=wd-skills-test@example.invalid', 'commit', '-m', 'local divergence') | Out-Null
    Set-Content -LiteralPath (Join-Path $peerRepo 'skills\wd-ppt\SKILL.md') -Value '# Git version three' -Encoding UTF8
    Invoke-TestGit @('-C', $peerRepo, 'add', '--all') | Out-Null
    Invoke-TestGit @('-C', $peerRepo, '-c', 'user.name=WD Skills Test', '-c', 'user.email=wd-skills-test@example.invalid', 'commit', '-m', 'remote divergence') | Out-Null
    Invoke-TestGit @('-C', $peerRepo, 'push') | Out-Null
    $installedBeforeDivergence = (Get-FileHash -LiteralPath (Join-Path $gitDestination 'wd-ppt\SKILL.md') -Algorithm SHA256).Hash
    $headBeforeDivergence = @(Invoke-TestGit @('-C', $gitRepo, 'rev-parse', 'HEAD'))[0]
    Assert-Throws { & $gitSync -Destination $gitDestination -BackupRoot $backups -Skill wd-ppt -Pull -Apply } 'pull --ff-only failed' 'Diverged repository must fail.'
    Assert-True ((Get-FileHash -LiteralPath (Join-Path $gitDestination 'wd-ppt\SKILL.md') -Algorithm SHA256).Hash -eq $installedBeforeDivergence) 'Divergence does not change installed skills.'
    Assert-True (@(Invoke-TestGit @('-C', $gitRepo, 'rev-parse', 'HEAD'))[0] -eq $headBeforeDivergence) 'Divergence does not change local HEAD.'
    Complete-Test 'diverged history cannot merge or deploy'

    [pscustomobject]@{ Passed = $passed; Failed = 0; TestRoot = $testRoot; PowerShellVersion = $PSVersionTable.PSVersion.ToString() }
} catch {
    Write-Host "Test artifacts retained at: $testRoot"
    throw
}
