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

$workloads = @($env:INPUT_WORKLOADS -split '\s+' | Where-Object { $_ })

foreach ($workload in $workloads) {
    if ($workload -notmatch '^[A-Za-z0-9][A-Za-z0-9.-]*$') {
        throw "Invalid workload ID: $workload"
    }
}

if ($workloads.Count) {
    & dotnet workload install @workloads

    if ($LASTEXITCODE -ne 0) {
        throw 'Workload installation failed.'
    }
}
