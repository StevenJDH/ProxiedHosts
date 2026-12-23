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

app="$(cd "$INPUT_APP_BUNDLE" && pwd -P)"
[[ "$app" == *.app && -f "$app/Contents/Info.plist" ]] || fail 'Invalid app bundle.'
[[ "$INPUT_ARCHIVE_PATH" == *.dmg && ! -e "$INPUT_ARCHIVE_PATH" ]] || fail 'Expected a new .dmg path.'

mkdir -p "$(dirname "$INPUT_ARCHIVE_PATH")"
output="$(cd "$(dirname "$INPUT_ARCHIVE_PATH")" && pwd -P)/$(basename "$INPUT_ARCHIVE_PATH")"
case "$output/" in
  "$app/"*)
    fail 'DMG output must be outside the app.'
    ;;
esac
[[ "$INPUT_REQUIRE_SIGNATURE" == true || "$INPUT_REQUIRE_SIGNATURE" == false ]] || fail 'Invalid require-signature.'
[[ "$INPUT_INSTALL_TOOLS" == true || "$INPUT_INSTALL_TOOLS" == false ]] || fail 'Invalid install-tools.'
if [[ "$INPUT_REQUIRE_SIGNATURE" == true ]]; then
  codesign --verify --deep --strict --verbose=2 "$app"
fi

for pair in "$INPUT_WINDOW_POSITION" "$INPUT_WINDOW_SIZE" "$INPUT_APP_POSITION" "$INPUT_APPLICATIONS_POSITION"; do
  [[ "$pair" =~ ^[0-9]+[[:space:]][0-9]+$ ]] || fail 'Expected two nonnegative coordinates.'
done
[[ "$INPUT_ICON_SIZE" =~ ^[1-9][0-9]*$ ]] || fail 'Invalid icon size.'

read -r wx wy <<< "$INPUT_WINDOW_POSITION"
read -r ww wh <<< "$INPUT_WINDOW_SIZE"
read -r ax ay <<< "$INPUT_APP_POSITION"
read -r lx ly <<< "$INPUT_APPLICATIONS_POSITION"
((ww > 0 && wh > 0)) || fail 'Invalid window size.'

if [[ "$INPUT_INSTALL_TOOLS" == true ]]; then
  brew install create-dmg librsvg
fi

# Preserve the signed bundle when staging it for create-dmg.
stage="$(mktemp -d "$(dirname "$output")/.dmg-package.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
mkdir "$stage/source"
app_name="$(basename "$app")"
ditto "$app" "$stage/source/$app_name"

args=(
  --volname "$INPUT_VOLUME_NAME"
  --window-pos "$wx" "$wy"
  --window-size "$ww" "$wh"
  --icon-size "$INPUT_ICON_SIZE"
  --icon "$app_name" "$ax" "$ay"
  --hide-extension "$app_name"
  --app-drop-link "$lx" "$ly"
  --no-internet-enable
)

if [[ -n "$INPUT_VOLUME_ICON" ]]; then
  [[ -f "$INPUT_VOLUME_ICON" ]] || fail 'Missing volume icon.'
  args+=(--volicon "$INPUT_VOLUME_ICON")
fi

if [[ -n "$INPUT_BACKGROUND" ]]; then
  [[ -f "$INPUT_BACKGROUND" ]] || fail 'Missing background.'
  background="$INPUT_BACKGROUND"

  if [[ "$background" == *.svg ]]; then
    rsvg-convert --width "$ww" --height "$wh" --output "$stage/background.png" "$background"
    background="$stage/background.png"
  fi

  args+=(--background "$background")
fi

create-dmg "${args[@]}" "$stage/package.dmg" "$stage/source"
[[ -s "$stage/package.dmg" ]] || fail 'DMG was not created.'
mv "$stage/package.dmg" "$output"
echo "Created $output"
