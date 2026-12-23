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

if (-not (Test-Path -LiteralPath $env:INPUT_PROJECT -PathType Leaf)) {
    throw 'Missing project.'
}
if ($env:INPUT_RID -notmatch '^[a-z0-9][a-z0-9.-]+$') {
    throw 'Invalid RID.'
}
if ($env:INPUT_EXECUTABLE_NAME -notmatch '^[a-zA-Z0-9][a-zA-Z0-9._-]*$') {
    throw 'Invalid executable name.'
}
if (-not $env:INPUT_OUTPUT_DIRECTORY) {
    throw 'Missing publish output directory.'
}

$arguments = @(
    'publish', $env:INPUT_PROJECT,
    '--configuration', $env:INPUT_CONFIGURATION,
    '--runtime', $env:INPUT_RID,
    '--self-contained', 'true',
    '-p:PublishAot=true',
    '-o', $env:INPUT_OUTPUT_DIRECTORY
)

$versions = @{
    Version = $env:INPUT_PACKAGE_VERSION
    AssemblyVersion = $env:INPUT_ASSEMBLY_VERSION
    FileVersion = $env:INPUT_FILE_VERSION
}

foreach ($key in $versions.Keys) {
    if ($versions[$key]) {
        if ($versions[$key] -match '[;,"\r\n]') {
            throw "Invalid version property: $key"
        }
        $arguments += "-p:$key=$($versions[$key])"
    }
}

# Keep caller-supplied properties from overriding the publish contract.
$reserved = @(
    'PublishAot', 'SelfContained', 'PublishSelfContained',
    'RuntimeIdentifier', 'RuntimeIdentifiers', 'Configuration',
    'PublishDir', 'OutputPath', 'Version', 'AssemblyVersion',
    'FileVersion', 'AssemblyName'
)

foreach ($line in ([string]$env:INPUT_ADDITIONAL_PROPERTIES -split '\r?\n')) {
    if (-not $line.Trim()) {
        continue
    }
    if ($line -notmatch '^([A-Za-z_][A-Za-z0-9_.-]*)=(.*)$' -or $Matches[1] -in $reserved -or $line -match '[;,"]') {
        throw "Invalid or reserved MSBuild property: $line"
    }

    $arguments += "-p:$line"
}

& dotnet @arguments
if ($LASTEXITCODE -ne 0) {
    throw "Native AOT publish failed: $env:INPUT_PROJECT"
}

$extension = if ($env:INPUT_RID.StartsWith('win-')) {
    '.exe'
} else {
    ''
}

$binary = Join-Path $env:INPUT_OUTPUT_DIRECTORY "$($env:INPUT_EXECUTABLE_NAME)$extension"
if (-not (Test-Path -LiteralPath $binary -PathType Leaf)) {
    throw "Expected executable was not produced: $binary"
}

Write-Host "Published $binary"
