<#
.SYNOPSIS
Makes the skills in this repository available inside a project repository, locally only.

.DESCRIPTION
For every skill in this repository's skills/ folder, the script creates a junction in the
project's .claude/skills/ and .agents/skills/ folders, where AI assistants look for project
skills. It adds those junctions to the project's .git/info/exclude, so they never show up in
git status and are never committed. It installs local post-merge and post-rewrite hooks in the
project, so every git pull of the project also pulls this repository and links new skills.

Nothing is committed to the project. Run it again at any time; it only adds what is missing
and removes links to skills that no longer exist.

.PARAMETER Project
Path to the project repository, for example D:\work\game-toolkit.

.PARAMETER Uninstall
Removes the junctions, the exclude lines and the hook lines this script added.

.PARAMETER Quiet
Prints nothing unless something goes wrong. Used by the hooks.

.EXAMPLE
powershell -ExecutionPolicy Bypass -File .\tools\link-skills.ps1 -Project D:\work\game-toolkit
#>
param(
    [Parameter(Mandatory = $true)][string]$Project,
    [switch]$Uninstall,
    [switch]$Quiet
)

$ErrorActionPreference = 'Stop'

$Marker = '# 4growth-skills'
$SkillFolders = @('.claude/skills', '.agents/skills')
$HookNames = @('post-merge', 'post-rewrite')

$SkillsRepo = Split-Path -Parent $PSScriptRoot
$SkillsSource = Join-Path $SkillsRepo 'skills'

function Write-Info([string]$Text) {
    if (-not $Quiet) {
        Write-Host $Text
    }
}

function Get-GitPath([string]$Name) {
    $relative = git -C $ProjectPath rev-parse --git-path $Name
    if ([System.IO.Path]::IsPathRooted($relative)) {
        return $relative
    }
    return Join-Path $ProjectPath $relative
}

function Test-Junction([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) {
        return $false
    }
    $item = Get-Item -LiteralPath $Path -Force
    return [bool]($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint)
}

function Get-JunctionTarget([string]$Path) {
    $item = Get-Item -LiteralPath $Path -Force
    return @($item.Target)[0]
}

function Test-OurJunction([string]$Path) {
    if (-not (Test-Junction $Path)) {
        return $false
    }
    $target = Get-JunctionTarget $Path
    return $target -and $target.StartsWith($SkillsSource, [System.StringComparison]::OrdinalIgnoreCase)
}

function Remove-Junction([string]$Path) {
    # rmdir removes the junction itself, never the folder it points to.
    cmd /c rmdir "$Path" | Out-Null
}

function Get-ExcludeLine([string]$Folder, [string]$Skill) {
    return "/$Folder/$Skill"
}

# Resolve the project and check it is a git repository.
$ProjectPath = (Resolve-Path -LiteralPath $Project).Path
git -C $ProjectPath rev-parse --show-toplevel | Out-Null
if ($LASTEXITCODE -ne 0) {
    throw "Not a git repository: $ProjectPath"
}

$ExcludeFile = Get-GitPath 'info/exclude'
$HooksDir = Get-GitPath 'hooks'

$excludeLines = @()
if (Test-Path -LiteralPath $ExcludeFile) {
    $excludeLines = @(Get-Content -LiteralPath $ExcludeFile)
}
# Keep every line outside our block; the block is rebuilt below.
# Git reads a trailing comment as part of the pattern, so the markers are lines of their own.
$BlockStart = "$Marker begin"
$BlockEnd = "$Marker end"
$keptExcludeLines = @()
$insideBlock = $false
foreach ($line in $excludeLines) {
    if ($line -eq $BlockStart) {
        $insideBlock = $true
        continue
    }
    if ($line -eq $BlockEnd) {
        $insideBlock = $false
        continue
    }
    if (-not $insideBlock) {
        $keptExcludeLines += $line
    }
}
$ourExcludeLines = @()

$skills = @()
if (-not $Uninstall) {
    $skills = @(Get-ChildItem -LiteralPath $SkillsSource -Directory |
        Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'SKILL.md') })
}

foreach ($folder in $SkillFolders) {
    $folderPath = Join-Path $ProjectPath ($folder -replace '/', '\')

    # Remove our junctions that point to a skill that no longer exists, or all of them on uninstall.
    if (Test-Path -LiteralPath $folderPath) {
        foreach ($entry in Get-ChildItem -LiteralPath $folderPath -Force) {
            if (-not (Test-OurJunction $entry.FullName)) {
                continue
            }
            $stillExists = Test-Path -LiteralPath (Get-JunctionTarget $entry.FullName)
            if ($Uninstall -or -not $stillExists) {
                Remove-Junction $entry.FullName
                Write-Info "Removed $folder/$($entry.Name)"
            }
        }
    }

    foreach ($skill in $skills) {
        $linkPath = Join-Path $folderPath $skill.Name

        if (Test-Path -LiteralPath $linkPath) {
            if (-not (Test-OurJunction $linkPath)) {
                Write-Warning "Skipped $folder/$($skill.Name): the project already has a folder with that name."
                continue
            }
        }
        else {
            New-Item -ItemType Directory -Force -Path $folderPath | Out-Null
            New-Item -ItemType Junction -Path $linkPath -Target $skill.FullName | Out-Null
            Write-Info "Linked $folder/$($skill.Name)"
        }
        $ourExcludeLines += Get-ExcludeLine $folder $skill.Name
    }
}

$newExcludeLines = $keptExcludeLines
if ($ourExcludeLines.Count -gt 0) {
    $newExcludeLines = @($keptExcludeLines + $BlockStart + $ourExcludeLines + $BlockEnd)
}
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $ExcludeFile) | Out-Null
[System.IO.File]::WriteAllText($ExcludeFile, (($newExcludeLines -join "`n") + "`n"))

# Hooks: one marked line per hook, written with LF line endings for Git's sh.
$scriptPath = (Join-Path $PSScriptRoot 'link-skills.ps1') -replace '\\', '/'
$repoPath = $SkillsRepo -replace '\\', '/'
$projectForHook = $ProjectPath -replace '\\', '/'
$hookLine = "git -C `"$repoPath`" pull --ff-only --quiet && " +
    "powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$scriptPath`" " +
    "-Project `"$projectForHook`" -Quiet $Marker"

New-Item -ItemType Directory -Force -Path $HooksDir | Out-Null
foreach ($hookName in $HookNames) {
    $hookPath = Join-Path $HooksDir $hookName
    $lines = @()
    if (Test-Path -LiteralPath $hookPath) {
        $lines = @(Get-Content -LiteralPath $hookPath | Where-Object { -not $_.EndsWith($Marker) })
    }
    if (-not $Uninstall) {
        if ($lines.Count -eq 0) {
            $lines = @('#!/bin/sh')
        }
        $lines += $hookLine
    }

    $onlyShebang = ($lines.Count -eq 1) -and ($lines[0] -eq '#!/bin/sh')
    if ($lines.Count -eq 0 -or ($Uninstall -and $onlyShebang)) {
        if (Test-Path -LiteralPath $hookPath) {
            Remove-Item -LiteralPath $hookPath
        }
        continue
    }
    [System.IO.File]::WriteAllText($hookPath, (($lines -join "`n") + "`n"))
}

if ($Uninstall) {
    Write-Info "Removed the skills from $ProjectPath."
}
else {
    Write-Info "Done. $($skills.Count) skill(s) available in $ProjectPath; git pull keeps them up to date."
}
