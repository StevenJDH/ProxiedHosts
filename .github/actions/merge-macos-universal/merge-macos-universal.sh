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

arch_has() {
  lipo "$1" -verify_arch "$2" >/dev/null 2>&1
}

is_macho() {
  file -b "$1" | grep -q 'Mach-O'
}

name="$INPUT_EXECUTABLE_NAME"
[[ "$name" =~ ^[a-zA-Z0-9][a-zA-Z0-9._-]*$ ]] || fail 'Invalid executable name.'

arm="$(cd "$INPUT_ARM64_DIRECTORY" && pwd -P)"
x64="$(cd "$INPUT_X64_DIRECTORY" && pwd -P)"
[[ -n "$INPUT_OUTPUT_DIRECTORY" && ! -L "$INPUT_OUTPUT_DIRECTORY" ]] || fail 'Invalid output directory.'
base="$(basename "$INPUT_OUTPUT_DIRECTORY")"
[[ "$base" != . && "$base" != .. && "$base" != / ]] || fail 'Invalid output directory.'
mkdir -p "$(dirname "$INPUT_OUTPUT_DIRECTORY")"
output="$(cd "$(dirname "$INPUT_OUTPUT_DIRECTORY")" && pwd -P)/$base"

for input in "$arm" "$x64"; do
  case "$output/" in
    "$input/"*)
      fail 'Output overlaps an input directory.'
      ;;
  esac
  case "$input/" in
    "$output/"*)
      fail 'Output overlaps an input directory.'
      ;;
  esac
  [[ -f "$input/$name" ]] && is_macho "$input/$name" || fail "Missing Mach-O executable: $input/$name"
done

[[ "$arm" != "$x64" ]] || fail 'Input directories must differ.'
[[ ! -e "$output" || ( -d "$output" && -z "$(ls -A "$output")" ) ]] || fail 'Output directory must be absent or empty.'
[[ "$INPUT_REMOVE_DEBUG_SYMBOLS" == true || "$INPUT_REMOVE_DEBUG_SYMBOLS" == false ]] || fail 'Invalid remove-debug-symbols value.'

stage="$(mktemp -d "$(dirname "$output")/.universal.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
cp -a "$arm/." "$stage/"

# Do not follow symlinked destination components from the copied ARM tree.
while IFS= read -r -d '' arm_file; do
  is_macho "$arm_file" || continue

  relative="${arm_file#"$arm"/}"
  other="$x64/$relative"
  merged="$stage/$relative"
  [[ -f "$other" && ! -L "$other" ]] && is_macho "$other" || fail "Missing x64 Mach-O counterpart: $relative"
  arch_has "$arm_file" arm64 && arch_has "$other" x86_64 || fail "Unexpected Mach-O architectures: $relative"

  if arch_has "$arm_file" x86_64; then
    : # Already universal; the ARM copy is sufficient.
  elif arch_has "$other" arm64; then
    cp -p "$other" "$merged"
  else
    lipo -create "$arm_file" "$other" -output "$merged"
  fi

  lipo "$merged" -verify_arch arm64 x86_64
done < <(find "$arm" -type f -print0)

# Reject x64-only Mach-O files as well.
while IFS= read -r -d '' x64_file; do
  is_macho "$x64_file" || continue
  relative="${x64_file#"$x64"/}"
  counterpart="$arm/$relative"
  [[ -f "$counterpart" && ! -L "$counterpart" ]] && is_macho "$counterpart" || fail "Missing arm64 Mach-O counterpart: $relative"
done < <(find "$x64" -type f -print0)

if [[ "$INPUT_REMOVE_DEBUG_SYMBOLS" == true ]]; then
  find "$stage" -type f \( -name '*.pdb' -o -name '*.dbg' \) -delete
  find "$stage" -type d -name '*.dSYM' -prune -exec rm -rf {} +
fi

chmod +x "$stage/$name"
lipo "$stage/$name" -verify_arch arm64 x86_64

if [[ -d "$output" ]]; then
  rmdir "$output"
fi
mv "$stage" "$output"
echo "Merged universal macOS executable: $output/$name"
