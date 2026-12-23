# verify-macos-architectures

Verify that every Mach-O file contains the requested architecture slices.

## Inputs

| Input | Default | Description |
|---|---|---|
| `directory` | Required | Directory or .app bundle to scan recursively. |
| `executable-path` | Empty | Optional path to the required main executable, relative to the directory. |
| `architectures` | `arm64 x86_64` | Space-separated exact Mach-O architecture names. |

## Usage

```yaml
- uses: ./.github/actions/verify-macos-architectures
  with:
    directory: <value>
```

Requires macOS. For an app bundle, pass its root to include Helpers and other nested code. The action checks for at least one Mach-O file and, optionally, the expected main executable. It does not merge, sign, or change files.

## Implementation

The action invokes `verify-macos-architectures.sh` through `github.action_path`. The script uses the inputs supplied by the composite action. The workflow interface is defined in `action.yml`.
