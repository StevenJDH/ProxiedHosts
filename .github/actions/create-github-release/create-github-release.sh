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
export LC_ALL=C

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

tag="$INPUT_TAG"
target="$INPUT_TARGET"
pattern="$INPUT_ASSET_PATTERN"
repo="${INPUT_REPOSITORY:-${GITHUB_REPOSITORY:-}}"

[[ "$repo" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || fail 'Invalid target repository.'
[[ -n "$tag" && "$tag" != -* && "$tag" != *$'\n'* ]] || fail 'Invalid release tag.'
[[ -n "$target" && "$target" != -* ]] || fail 'Invalid release target.'
[[ -n "$pattern" && "$pattern" != */* ]] || fail 'Asset pattern must be a filename glob.'
[[ "$INPUT_PRERELEASE" == true || "$INPUT_PRERELEASE" == false ]] || fail 'Invalid prerelease value.'

assets="$(cd "$INPUT_ASSETS_DIRECTORY" && pwd -P)"
notes="$INPUT_RELEASE_NOTES_FILE"

if [[ -n "${notes//[[:space:]]/}" ]]; then
  [[ -f "$notes" ]] || fail "Missing explicit release notes: $notes"
  notes="$(cd "$(dirname "$notes")" && pwd -P)/$(basename "$notes")"
else
  notes=''
  version="${INPUT_VERSION:-$tag}"
  if [[ -n "$INPUT_RELEASE_NOTES_DIRECTORY" && "$version" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ && -f "$INPUT_RELEASE_NOTES_DIRECTORY/$version.md" ]]; then
    notes="$(cd "$INPUT_RELEASE_NOTES_DIRECTORY" && pwd -P)/$version.md"
  fi
fi

# Distinguish a missing release from authentication/network failures.
if status="$(gh release view "$tag" --repo "$repo" 2>&1)"; then
  fail "Release $tag already exists."
else
  case "$status" in
    *'release not found'*|*'Release not found'*|*'HTTP 404'*)
      ;;
    *)
      fail "Unable to check release: $status"
      ;;
  esac
fi

cd "$assets"
shopt -s nullglob dotglob
# Disable word splitting while expanding the user-supplied filename glob.
old_ifs="$IFS"
IFS=
matches=( $pattern )
IFS="$old_ifs"

files=()
for path in "${matches[@]}"; do
  [[ "$path" != SHA256SUMS.txt ]] || continue
  [[ -f "$path" && ! -L "$path" ]] || fail "Asset is not a regular file: $path"
  files+=("$path")
done
((${#files[@]})) || fail 'No release assets found.'

# Exclude an existing checksum manifest from its own digest list.
[[ ! -L SHA256SUMS.txt ]] || fail 'Checksum output cannot be a symlink.'
sha256sum -- "${files[@]}" > SHA256SUMS.txt
cat SHA256SUMS.txt

args=(
  release create "$tag"
  --repo "$repo"
  --target "$target"
  --title "${INPUT_TITLE:-$tag}"
)
if [[ -n "$notes" ]]; then
  args+=(--notes-file "$notes")
else
  args+=(--generate-notes)
fi

if [[ "$INPUT_PRERELEASE" == true ]]; then
  args+=(--prerelease --latest=false)
else
  args+=(--latest)
fi

# Prefix assets with ./ so names starting with a dash cannot be parsed as options.
for path in "${files[@]}" SHA256SUMS.txt; do
  args+=("./$path")
done

gh "${args[@]}"
