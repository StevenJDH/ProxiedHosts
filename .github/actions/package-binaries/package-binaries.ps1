# This file is part of GitHub-Actions <https://github.com/StevenJDH/GitHub-Actions>.
# Copyright (C) 2026-2027 Steven Jenkins De Haro.
#
# GitHub-Actions is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
# GitHub-Actions is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with GitHub-Actions.  If not, see <https://www.gnu.org/licenses/>.

$ErrorActionPreference = 'Stop'

# Annotate terminating errors without suppressing the original exception.
trap {
    $message = $_.Exception.Message.Replace('%', '%25').Replace("`r", '%0D').Replace("`n", '%0A')
    Write-Host "::error::$message"
    break
}

function Invoke-Tool([string] $File, [string[]] $Arguments) {
    & $File @Arguments

    if ($LASTEXITCODE -ne 0) {
        throw "$File failed ($LASTEXITCODE)."
    }
}

function Copy-ExtraFiles([string] $List, [bool] $Required, [string] $Stage) {
    foreach ($path in ($List -split '\r?\n')) {
        if (-not $path.Trim()) {
            continue
        }
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
            if ($Required) {
                throw "Missing required packaging file: $path"
            }

            $message = "Missing optional packaging file: $path. Skipping."
            $message = $message.Replace('%', '%25').Replace("`r", '%0D').Replace("`n", '%0A')
            Write-Host "::warning::$message"
            continue
        }

        $target = Join-Path $Stage (Split-Path -Leaf $path)
        if (Test-Path -LiteralPath $target) {
            throw "Packaging file collision: $target"
        }
        Copy-Item -LiteralPath $path -Destination $target
    }
}

$source = (Resolve-Path -LiteralPath $env:INPUT_SOURCE_DIRECTORY).Path
$name = $env:INPUT_EXECUTABLE_NAME
if ($name -notmatch '^[a-zA-Z0-9][a-zA-Z0-9._-]*$') {
    throw 'Invalid executable filename.'
}
if (-not (Test-Path -LiteralPath (Join-Path $source $name) -PathType Leaf)) {
    throw "Missing executable: $name"
}

$archive = $env:INPUT_ARCHIVE_PATH
$directory = $env:INPUT_OUTPUT_DIRECTORY
if ([bool]$archive -eq [bool]$directory) {
    throw 'Specify either archive-path or output-directory.'
}
if ($env:INPUT_INCLUDE_DEPENDENCIES -notin @('true', 'false')) {
    throw 'Invalid include-dependencies value.'
}

if ($directory) {
    $directory = [IO.Path]::TrimEndingDirectorySeparator([IO.Path]::GetFullPath($directory))
    if (Test-Path -LiteralPath $directory) {
        throw "Output directory already exists: $directory"
    }
    $relative = [IO.Path]::GetRelativePath($source, $directory)
    if (-not [IO.Path]::IsPathRooted($relative) -and $relative -notmatch '^\.\.[\\/]') {
        throw 'The output directory must be outside the source directory.'
    }

    # Keep the temporary directory on the same volume for the final move.
    $stage = "$directory.pending-$([Guid]::NewGuid().ToString('N'))"
} else {
    $archive = [IO.Path]::GetFullPath($archive)
    if ((Test-Path -LiteralPath $archive) -or $archive -notmatch '(\.zip|\.tar\.gz)$') {
        throw 'Archive must be a new .zip or .tar.gz file.'
    }
    $stage = Join-Path ([IO.Path]::GetTempPath()) ('release-package-' + [Guid]::NewGuid().ToString('N'))
    $pending = "$archive.pending-$([Guid]::NewGuid().ToString('N'))"
}
New-Item -ItemType Directory -Path $stage | Out-Null

try {
    if ($env:INPUT_INCLUDE_DEPENDENCIES -eq 'true') {
        if ($IsWindows) {
            foreach ($item in (Get-ChildItem -LiteralPath $source -Force)) {
                Copy-Item -LiteralPath $item.FullName -Destination $stage -Recurse -Force
            }
        } else {
            Invoke-Tool 'cp' @('-a', "$source/.", "$stage/")
        }
    } else {
        Copy-Item -LiteralPath (Join-Path $source $name) -Destination $stage
    }

    foreach ($pattern in ([string]$env:INPUT_EXCLUDE_PATTERNS -split '\r?\n')) {
        if ($pattern.Trim()) {
            Get-ChildItem -LiteralPath $stage -Force -Recurse -File -Filter $pattern | Remove-Item -Force
        }
    }

    Copy-ExtraFiles $env:INPUT_OPTIONAL_FILES $false $stage
    Copy-ExtraFiles $env:INPUT_ADDITIONAL_FILES $true $stage

    $binary = Join-Path $stage $name
    if (-not (Test-Path -LiteralPath $binary -PathType Leaf)) {
        throw 'Executable was excluded from package.'
    }
    if (-not $IsWindows) {
        Invoke-Tool 'chmod' @('+x', $binary)
    }

    if ($directory) {
        [IO.Directory]::Move($stage, $directory)
        Write-Host "Staged $directory"
        return
    }

    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $archive) | Out-Null

    if ($archive.EndsWith('.zip')) {
        [IO.Compression.ZipFile]::CreateFromDirectory($stage, $pending, [IO.Compression.CompressionLevel]::Optimal, $false)
    } else {
        $entries = @(Get-ChildItem -LiteralPath $stage -Force | ForEach-Object { $_.Name })
        if (-not $entries.Count) {
            throw 'Empty release package.'
        }
        Invoke-Tool 'tar' (@('-czf', $pending, '-C', $stage, '--') + $entries)
    }

    if ((Get-Item -LiteralPath $pending).Length -le 0) {
        throw 'Empty archive.'
    }

    # Move the completed archive into its final location.
    [IO.File]::Move($pending, $archive)
    Write-Host "Created $archive"
} finally {
    if (Test-Path -LiteralPath $stage) {
        Remove-Item -LiteralPath $stage -Recurse -Force
    }
    if ($archive -and (Test-Path -LiteralPath $pending)) {
        Remove-Item -LiteralPath $pending -Force
    }
}
