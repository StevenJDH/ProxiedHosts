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

root="$(cd "$INPUT_DIRECTORY" && pwd -P)"
read -r -a arches <<< "$INPUT_ARCHITECTURES"
((${#arches[@]})) || {
  report_error 'No architectures supplied.'
  exit 1
}
for arch in "${arches[@]}"; do
  [[ "$arch" =~ ^[a-zA-Z0-9_]+$ ]] || {
    report_error "Invalid architecture: $arch"
    exit 1
  }
done

if [[ -n "$INPUT_EXECUTABLE_PATH" ]]; then
  [[ "$INPUT_EXECUTABLE_PATH" != /* && "/$INPUT_EXECUTABLE_PATH/" != */../* ]] || {
    report_error 'Executable path must be relative to the input directory and must not traverse parents.'
    exit 1
  }
  main="$root/$INPUT_EXECUTABLE_PATH"
  [[ -f "$main" ]] && file -b "$main" | grep -q 'Mach-O' || {
    report_error "Missing Mach-O executable: $main"
    exit 1
  }
fi

found=0
failed=0

while IFS= read -r -d '' path; do
  if ! file -b "$path" | grep -q 'Mach-O'; then
    continue
  fi

  found=$((found + 1))
  printf '%s: %s\n' "$path" "$(lipo -archs "$path")"

  if ! lipo "$path" -verify_arch "${arches[@]}"; then
    failed=1
    report_error "Missing required architecture: $path"
  fi
done < <(find "$root" -type f -print0)

((found > 0 && failed == 0)) || {
  report_error 'Mach-O architecture validation failed.'
  exit 1
}

if [[ -n "$INPUT_EXECUTABLE_PATH" ]]; then
  lipo "$main" -verify_arch "${arches[@]}"
fi
