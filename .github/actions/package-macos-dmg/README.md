# package-macos-dmg

Create a Finder-style DMG from an already prepared macOS app bundle.

## Inputs

| Input | Default | Description |
|---|---|---|
| `app-bundle` | Required | Existing .app bundle to package. |
| `archive-path` | Required | New .dmg destination. |
| `volume-name` | Required | Finder disk volume name. |
| `volume-icon` | Empty | Optional .icns icon path. |
| `background` | Empty | Optional SVG or raster background image path. |
| `window-position` | `200 120` | Two integers: x and y. |
| `window-size` | `660 430` | Two integers: width and height. |
| `icon-size` | `112` | Icon size in pixels. |
| `app-position` | `170 215` | Two integers: x and y. |
| `applications-position` | `490 215` | Two integers: x and y. |
| `install-tools` | `true` | Install `create-dmg` and `librsvg` via Homebrew. |
| `require-signature` | `true` | Require a valid strict deep app signature before packaging. |

## Usage

```yaml
- uses: ./.github/actions/package-macos-dmg
  with:
    app-bundle: <value>
    archive-path: <value>
    volume-name: <value>
```

Requires macOS. The action does not change `Info.plist`, sign the application, or notarize it. It uses `ditto` to preserve bundle metadata. Set `require-signature=false` only for intentionally unsigned builds. SVG backgrounds are rasterized to the window size. A GUI-capable runner is needed for the `create-dmg` Finder layout.

## Implementation

The action invokes `package-macos-dmg.sh` through `github.action_path`. The script uses the inputs supplied by the composite action. The workflow interface is defined in `action.yml`.
