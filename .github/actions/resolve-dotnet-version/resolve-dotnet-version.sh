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

set -Eeuo pipefail

report_error() {
  local message="$*"
  message="${message//%/%25}"
  message="${message//$'\r'/%0D}"
  message="${message//$'\n'/%0A}"
  printf '::error::%s\n' "$message" >&2
}

# Preserve the original exit status and native diagnostics on unexpected failures.
report_command_failure() {
  local status="$1" line="$2"

  # A failed command substitution is reported by its parent assignment.
  if (( BASH_SUBSHELL == 0 )); then
    report_error "Command failed at line $line (exit code $status). See preceding output for details."
  fi
}

trap 'report_command_failure "$?" "$LINENO"' ERR

project="$INPUT_PROJECT"
[[ -f "$project" ]] || {
  report_error "Missing project: $project"
  exit 1
}

project_version="$(dotnet msbuild "$project" -nologo -getProperty:Version)"
project_assembly="$(dotnet msbuild "$project" -nologo -getProperty:AssemblyVersion)"
project_file="$(dotnet msbuild "$project" -nologo -getProperty:FileVersion)"

# MSBuild on Windows may emit CRLF.
project_version="${project_version%$'\r'}"
project_assembly="${project_assembly%$'\r'}"
project_file="${project_file%$'\r'}"

override="${INPUT_VERSION_OVERRIDE#v}"

if [[ -n "${override//[[:space:]]/}" ]]; then
  [[ "$override" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)\.([0-9]+)$ ]] || {
    report_error 'Expected four-part version override.'
    exit 1
  }

  package="${BASH_REMATCH[1]}.${BASH_REMATCH[2]}.${BASH_REMATCH[3]}"
  assembly="$override"
  file="$override"
else
  [[ "$project_version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || {
    report_error 'Expected three-part project Version.'
    exit 1
  }
  [[ "$project_assembly" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ && "$project_file" == "$project_assembly" ]] || {
    report_error 'Expected matching four-part AssemblyVersion and FileVersion.'
    exit 1
  }

  package="$project_version"
  assembly="$project_assembly"
  file="$project_file"
fi

printf '%s\n' \
  "package_version=$package" \
  "assembly_version=$assembly" \
  "file_version=$file" \
  "version=$file" \
  "tag=$file" >> "$GITHUB_OUTPUT"
printf 'Package version: %s\nAssembly version: %s\nFile version: %s\nRelease tag: %s\n' "$package" "$assembly" "$file" "$file"
