#requires -Version 5.1
<#
.SYNOPSIS
Preview or install the WD skills without changing unrelated skills.
.EXAMPLE
.\scripts\sync-skills.ps1 -Target Codex
.EXAMPLE
.\scripts\sync-skills.ps1 -Target Claude -Skill wd-project -Apply
.EXAMPLE
.\scripts\sync-skills.ps1 -Destination 'D:\MyAgent\skills' -BackupRoot 'D:\WD-backups' -Apply
.NOTES
Preview is the default, including when -Pull is supplied. -Pull -Apply runs
git pull --ff-only only in a clean repository with an origin remote.
Backups must be outside the repository and destination, on the destination's
volume. Existing folders are moved, never recursively deleted. Failed staging
and recovery folders are retained. Do not run concurrent installers/writers.
Installing wd-project also archives an existing wd-research in the same
recoverable operation. Preview never writes or retires an installed skill.
#>
[CmdletBinding()]
param(
    [ValidateSet('Codex', 'Claude', 'KimiCode', 'Agents')]
    [string]$Target = 'Codex',
    [string]$Destination,
    [ValidateSet('wd-funding', 'wd-ppt', 'wd-project', 'wd-writing', 'wd-prompt', 'wd-patent', 'wd-handoff')]
    [string[]]$Skill = @('wd-funding', 'wd-ppt', 'wd-project', 'wd-writing', 'wd-prompt', 'wd-patent', 'wd-handoff'),
    [switch]$Apply,
    [switch]$Pull,
    [string]$BackupRoot
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-SafeAbsolutePath {
    param([Parameter(Mandatory = $true)][string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path) -or -not [IO.Path]::IsPathRooted($Path)) {
        throw "Use an absolute filesystem path: '$Path'."
    }
    if ($Path -match '^\\\\[?.]\\' -or $Path -match '^[A-Za-z]:[^\\/]' -or $Path -match '^\\[^\\]') {
        throw "Device paths and drive-relative paths are not supported: '$Path'."
    }
    $parts = $Path -split '[\\/]'
    foreach ($part in $parts) {
        if ($part -eq '.' -or $part -eq '..' -or $part -match '[. ]$' -or $part -match '~[0-9]' -or $part -match '[*?]') {
            throw "Path traversal, ambiguous names, short-name aliases, and wildcards are not allowed: '$Path'."
        }
        if ($part.Contains(':') -and $part -notmatch '^[A-Za-z]:$') {
            throw "Alternate data streams are not allowed: '$Path'."
        }
    }
    $full = [IO.Path]::GetFullPath($Path)
    $root = [IO.Path]::GetPathRoot($full)
    if ($full.Length -gt $root.Length) { $full = $full.TrimEnd('\', '/') }
    return $full
}

function Get-ExistingItem {
    param([string]$Path)
    try { return Get-Item -LiteralPath $Path -Force -ErrorAction Stop }
    catch [System.Management.Automation.ItemNotFoundException] { return $null }
}

function Assert-NoReparsePath {
    param([string]$Path)
    $full = Get-SafeAbsolutePath $Path
    $current = $full
    while ($current) {
        $item = Get-ExistingItem $current
        if ($null -ne $item) {
            if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
                throw "Symbolic links and junctions are not allowed: '$current'."
            }
            if ($current -ne $full -and -not $item.PSIsContainer) {
                throw "An ancestor is not a directory: '$current'."
            }
        }
        $parent = [IO.Directory]::GetParent($current)
        if ($null -eq $parent) { break }
        $current = $parent.FullName
    }
}

function Test-Within {
    param([string]$Path, [string]$Root)
    return $Path.Equals($Root, [StringComparison]::OrdinalIgnoreCase) -or
        $Path.StartsWith($Root.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)
}

function Assert-Separate {
    param([string]$First, [string]$Second)
    if ((Test-Within $First $Second) -or (Test-Within $Second $First)) {
        throw "Paths must not be identical or nested: '$First' and '$Second'."
    }
}

function Assert-Child {
    param([string]$Path, [string]$Root)
    $full = Get-SafeAbsolutePath $Path
    if ($full.Equals($Root, [StringComparison]::OrdinalIgnoreCase) -or -not (Test-Within $full $Root)) {
        throw "Operation must stay strictly below its root: '$full', root '$Root'."
    }
    Assert-NoReparsePath $Root
    Assert-NoReparsePath $full
}

function Assert-DirectoryOrMissing {
    param([string]$Path)
    Assert-NoReparsePath $Path
    $item = Get-ExistingItem $Path
    if ($null -ne $item -and -not $item.PSIsContainer) {
        throw "Expected a directory, found a file: '$Path'."
    }
}

function Get-TreeManifest {
    param([string]$Path)
    Assert-DirectoryOrMissing $Path
    if ($null -eq (Get-ExistingItem $Path)) { return $null }
    $entries = New-Object 'System.Collections.Generic.List[string]'
    $pending = New-Object 'System.Collections.Generic.Stack[string]'
    $pending.Push($Path)
    $fileCount = 0
    while ($pending.Count -gt 0) {
        $directory = $pending.Pop()
        Assert-NoReparsePath $directory
        foreach ($item in @(Get-ChildItem -LiteralPath $directory -Force -ErrorAction Stop)) {
            Assert-Child $item.FullName $Path
            $relative = $item.FullName.Substring($Path.Length + 1).Replace('\', '/').ToLowerInvariant()
            if ($item.PSIsContainer) {
                $entries.Add('D|' + $relative)
                $pending.Push($item.FullName)
            } else {
                $hash = (Get-FileHash -LiteralPath $item.FullName -Algorithm SHA256).Hash
                $entries.Add('F|' + $relative + '|' + $hash)
                $fileCount++
            }
        }
    }
    $sorted = [string[]]$entries.ToArray()
    [Array]::Sort($sorted, [StringComparer]::Ordinal)
    return [pscustomobject]@{ Signature = ($sorted -join "`n"); FileCount = $fileCount }
}

function Test-SameManifest {
    param($First, $Second)
    if ($null -eq $First -or $null -eq $Second) { return ($null -eq $First -and $null -eq $Second) }
    return $First.Signature -ceq $Second.Signature
}

function New-CheckedDirectory {
    param([string]$Path)
    Assert-DirectoryOrMissing $Path
    if ($null -eq (Get-ExistingItem $Path)) {
        [IO.Directory]::CreateDirectory($Path) | Out-Null
    }
    Assert-DirectoryOrMissing $Path
}

function Invoke-RepositoryGit {
    param([string[]]$Arguments)
    # Git writes progress to stderr on success. Capture it without converting
    # progress into a terminating PowerShell 5.1 NativeCommandError.
    $ErrorActionPreference = 'Continue'
    $output = @(& git --no-optional-locks -C $repoRoot @Arguments 2>&1)
    $exitCode = $LASTEXITCODE
    return [pscustomobject]@{ ExitCode = $exitCode; Output = $output }
}

$repoRoot = Get-SafeAbsolutePath (Split-Path -Parent $PSScriptRoot)
$sourceRoot = Get-SafeAbsolutePath (Join-Path $repoRoot 'skills')
Assert-NoReparsePath $repoRoot
Assert-DirectoryOrMissing $sourceRoot
$profileRoot = [Environment]::GetFolderPath('UserProfile')
if ([string]::IsNullOrWhiteSpace($profileRoot)) { throw 'Cannot locate the user profile directory.' }
if ([string]::IsNullOrWhiteSpace($Destination)) {
    switch ($Target) {
        'Codex' {
            $clientRoot = if ([string]::IsNullOrWhiteSpace($env:CODEX_HOME)) { Join-Path $profileRoot '.codex' } else { $env:CODEX_HOME }
        }
        'Claude' { $clientRoot = Join-Path $profileRoot '.claude' }
        'KimiCode' {
            $clientRoot = if ([string]::IsNullOrWhiteSpace($env:KIMI_CODE_HOME)) { Join-Path $profileRoot '.kimi-code' } else { $env:KIMI_CODE_HOME }
        }
        'Agents' { $clientRoot = Join-Path $profileRoot '.agents' }
    }
    $Destination = Join-Path $clientRoot 'skills'
}
if ([string]::IsNullOrWhiteSpace($BackupRoot)) { $BackupRoot = Join-Path $profileRoot '.wd-skills-backups' }
$destinationRoot = Get-SafeAbsolutePath $Destination
$backupBase = Get-SafeAbsolutePath $BackupRoot
if ($destinationRoot -eq [IO.Path]::GetPathRoot($destinationRoot) -or $backupBase -eq [IO.Path]::GetPathRoot($backupBase)) {
    throw 'A filesystem root cannot be a skills or backup directory.'
}
Assert-DirectoryOrMissing $destinationRoot
Assert-DirectoryOrMissing $backupBase
Assert-Separate $repoRoot $destinationRoot
Assert-Separate $repoRoot $backupBase
Assert-Separate $destinationRoot $backupBase
if (-not [IO.Path]::GetPathRoot($destinationRoot).Equals([IO.Path]::GetPathRoot($backupBase), [StringComparison]::OrdinalIgnoreCase)) {
    throw "BackupRoot must be on the destination volume for safe directory moves. Choose an external backup directory on '$([IO.Path]::GetPathRoot($destinationRoot))'."
}

if ($Pull) {
    $null = Get-Command git -ErrorAction Stop
    $topLevel = Invoke-RepositoryGit @('rev-parse', '--show-toplevel')
    if ($topLevel.ExitCode -ne 0 -or $topLevel.Output.Count -ne 1) { throw 'Pull requires a Git repository.' }
    if (-not (Get-SafeAbsolutePath ([string]$topLevel.Output[0])).Equals($repoRoot, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Pull requires this script to be inside its own repository root.'
    }
    $status = Invoke-RepositoryGit @('status', '--porcelain', '--untracked-files=all')
    if ($status.ExitCode -ne 0 -or $status.Output.Count -gt 0) { throw 'Pull requires a completely clean repository, including untracked files.' }
    $origin = Invoke-RepositoryGit @('remote', 'get-url', 'origin')
    if ($origin.ExitCode -ne 0 -or $origin.Output.Count -eq 0) { throw 'Pull requires an origin remote.' }
    if ($Apply) {
        $pullResult = Invoke-RepositoryGit @('pull', '--ff-only')
        if ($pullResult.ExitCode -ne 0) { throw 'git pull --ff-only failed. No skills have been deployed; inspect the repository before retrying.' }
        Assert-NoReparsePath $repoRoot
        Assert-DirectoryOrMissing $sourceRoot
    } else {
        Write-Verbose 'Preview only: git pull --ff-only will run when -Apply is supplied. This plan uses the current local files.'
    }
}

$selected = @($Skill | Sort-Object -Unique)
if ($selected.Count -eq 0) { throw 'Select at least one skill.' }
$plans = @()
foreach ($name in $selected) {
    $source = Get-SafeAbsolutePath (Join-Path $sourceRoot $name)
    $destinationPath = Get-SafeAbsolutePath (Join-Path $destinationRoot $name)
    Assert-Child $source $sourceRoot
    Assert-Child $destinationPath $destinationRoot
    $sourceManifest = Get-TreeManifest $source
    $skillFile = Join-Path $source 'SKILL.md'
    if ($null -eq $sourceManifest -or -not (Test-Path -LiteralPath $skillFile -PathType Leaf)) {
        throw "Source skill is missing SKILL.md: '$source'."
    }
    $oldManifest = Get-TreeManifest $destinationPath
    $action = if ($null -eq $oldManifest) { 'Create' } elseif (Test-SameManifest $sourceManifest $oldManifest) { 'Unchanged' } else { 'Replace' }
    $legacyDestination = $null
    $legacyManifest = $null
    if ($name -eq 'wd-project') {
        $legacyDestination = Get-SafeAbsolutePath (Join-Path $destinationRoot 'wd-research')
        Assert-Child $legacyDestination $destinationRoot
        $legacyManifest = Get-TreeManifest $legacyDestination
    }
    $plans += [pscustomobject]@{
        Name = $name; Source = $source; Destination = $destinationPath
        SourceManifest = $sourceManifest; OldManifest = $oldManifest; Action = $action
        LegacyDestination = $legacyDestination; LegacyManifest = $legacyManifest
    }
}

foreach ($plan in $plans) {
    $backupPath = $null
    $retiredBackupPath = $null
    $hasLegacy = $null -ne $plan.LegacyManifest
    $needsApply = $plan.Action -ne 'Unchanged' -or $hasLegacy
    if ($Apply -and $needsApply) {
        New-CheckedDirectory $backupBase
        New-CheckedDirectory $destinationRoot
        $operation = Get-SafeAbsolutePath (Join-Path $backupBase ((Get-Date).ToUniversalTime().ToString('yyyyMMddTHHmmssfffZ') + '-' + $plan.Name + '-' + [Guid]::NewGuid().ToString('N')))
        Assert-Child $operation $backupBase
        if ($null -ne (Get-ExistingItem $operation)) { throw "Operation directory already exists: '$operation'." }
        New-CheckedDirectory $operation
        $staged = Join-Path $operation 'new'
        $previous = Join-Path $operation 'previous'
        $retired = Join-Path $operation 'retired-wd-research'
        $oldMoved = $false
        $newMoved = $false
        $legacyMoved = $false
        try {
            if (-not (Test-SameManifest (Get-TreeManifest $plan.Source) $plan.SourceManifest)) { throw 'Source changed after planning.' }
            if ($plan.Action -ne 'Unchanged') {
                Copy-Item -LiteralPath $plan.Source -Destination $staged -Recurse -Force -ErrorAction Stop
                if (-not (Test-SameManifest (Get-TreeManifest $staged) $plan.SourceManifest)) { throw 'Staged copy does not match the source.' }
            }
            Assert-Child $plan.Destination $destinationRoot
            Assert-Child $staged $backupBase
            Assert-Child $previous $backupBase
            if (-not (Test-SameManifest (Get-TreeManifest $plan.Destination) $plan.OldManifest)) { throw 'Destination changed after planning.' }
            if ($plan.Action -eq 'Replace') {
                Move-Item -LiteralPath $plan.Destination -Destination $previous -ErrorAction Stop
                $oldMoved = $true
                $backupPath = $previous
            }
            Assert-Child $plan.Destination $destinationRoot
            if ($plan.Action -ne 'Unchanged') {
                Move-Item -LiteralPath $staged -Destination $plan.Destination -ErrorAction Stop
                $newMoved = $true
            }
            if (-not (Test-SameManifest (Get-TreeManifest $plan.Destination) $plan.SourceManifest)) { throw 'Installed copy failed verification.' }
            if ($hasLegacy) {
                Assert-Child $plan.LegacyDestination $destinationRoot
                Assert-Child $retired $backupBase
                if (-not (Test-SameManifest (Get-TreeManifest $plan.LegacyDestination) $plan.LegacyManifest)) { throw 'Legacy research changed after planning.' }
                Move-Item -LiteralPath $plan.LegacyDestination -Destination $retired -ErrorAction Stop
                $legacyMoved = $true
                if (-not (Test-SameManifest (Get-TreeManifest $retired) $plan.LegacyManifest) -or $null -ne (Get-ExistingItem $plan.LegacyDestination)) { throw 'Retired research failed verification.' }
                $retiredBackupPath = $retired
            }
            if (-not $oldMoved -and -not $legacyMoved) {
                # This directory is now empty. Never remove directories recursively.
                Assert-Child $operation $backupBase
                Remove-Item -LiteralPath $operation -ErrorAction Stop
            }
        } catch {
            $failure = $_.Exception.Message
            try {
                if ($legacyMoved) {
                    Assert-Child $plan.LegacyDestination $destinationRoot
                    Assert-Child $retired $backupBase
                    if ($null -ne (Get-ExistingItem $plan.LegacyDestination)) { throw 'Legacy destination is occupied; manual recovery is required.' }
                    Move-Item -LiteralPath $retired -Destination $plan.LegacyDestination -ErrorAction Stop
                }
                if ($newMoved) {
                    Assert-Child $plan.Destination $destinationRoot
                    $failed = Join-Path $operation 'failed-install'
                    Assert-Child $failed $backupBase
                    Move-Item -LiteralPath $plan.Destination -Destination $failed -ErrorAction Stop
                }
                if ($oldMoved) {
                    Assert-Child $plan.Destination $destinationRoot
                    Assert-Child $previous $backupBase
                    if ($null -ne (Get-ExistingItem $plan.Destination)) { throw 'Destination is occupied; manual recovery is required.' }
                    Move-Item -LiteralPath $previous -Destination $plan.Destination -ErrorAction Stop
                }
            } catch {
                throw "Installation failed: $failure Recovery also failed: $($_.Exception.Message) All retained files are at '$operation' and '$($plan.Destination)'."
            }
            throw "Installation failed: $failure Existing data was retained or restored. Inspect '$operation' before retrying."
        }
    }
    [pscustomobject]@{
        Target = $Target
        Skill = $plan.Name
        Action = $plan.Action
        Mode = $(if ($Apply) { 'Apply' } else { 'Preview' })
        Applied = [bool]($Apply -and $needsApply)
        Source = $plan.Source
        Destination = $plan.Destination
        BackupPath = $backupPath
        FileCount = $plan.SourceManifest.FileCount
        DependencyAdded = $false
        LegacyAction = $(if ($hasLegacy) { 'Archive' } else { 'None' })
        RetiredSkill = $(if ($hasLegacy) { 'wd-research' } else { $null })
        RetiredBackupPath = $retiredBackupPath
        PullRequested = [bool]$Pull
        PullExecuted = [bool]($Pull -and $Apply)
    }
}
