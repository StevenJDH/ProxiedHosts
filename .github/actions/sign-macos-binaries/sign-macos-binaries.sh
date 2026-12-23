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

fail() {
  report_error "$*"
  exit 1
}

root="$(cd "$INPUT_DIRECTORY" && pwd -P)"
name="$INPUT_EXECUTABLE_NAME"
[[ "$name" =~ ^[a-zA-Z0-9][a-zA-Z0-9._-]*$ ]] || fail 'Invalid executable name.'
[[ -n "$INPUT_IDENTITY" ]] || fail 'Missing signing identity.'

case "$INPUT_APP_BUNDLE" in
  true)
    [[ "$root" == *.app ]] || fail 'Expected .app directory.'
    main="$root/Contents/MacOS/$name"
    target="$root"
    [[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$root/Contents/Info.plist")" == "$name" ]] || fail 'CFBundleExecutable does not match executable-name.'
    ;;
  false)
    main="$root/$name"
    target="$main"
    ;;
  *)
    fail 'Invalid app-bundle value.'
    ;;
esac

[[ -f "$main" && ! -L "$main" ]] && file -b "$main" | grep -q 'Mach-O' || fail "Missing Mach-O executable: $main"

# Do not partially sign a layout whose nested bundle ordering is unknown.
nested="$(find "$root" -mindepth 1 -type d \( -name '*.app' -o -name '*.framework' -o -name '*.appex' -o -name '*.xpc' -o -name '*.bundle' -o -name '*.plugin' \) -print)"
[[ -z "$nested" ]] || fail "Nested bundle requires an explicit signing plan: $nested"

# Skip the main executable: signing its enclosing app seals it as well.
while IFS= read -r -d '' path; do
  [[ "$path" == "$main" ]] && continue
  if file -b "$path" | grep -q 'Mach-O'; then
    codesign --force --sign "$INPUT_IDENTITY" "$path"
    codesign --verify --strict --verbose=2 "$path"
  fi
done < <(find "$root" -type f -print0)

codesign --force --sign "$INPUT_IDENTITY" "$target"

if [[ "$INPUT_APP_BUNDLE" == true ]]; then
  codesign --verify --deep --strict --verbose=2 "$target"
else
  codesign --verify --strict --verbose=2 "$target"
fi
