# sign-macos-binaries

Sign Mach-O files from the inside out, then verify the app or standalone executable.

## Inputs

| Input | Default | Description |
|---|---|---|
| `directory` | Required | App bundle root or standalone binary directory. |
| `executable-name` | Required | Main executable filename. |
| `app-bundle` | `false` | Sign enclosing .app instead of standalone executable. |
| `identity` | `-` | Code-signing identity (default is ad-hoc). |

## Usage

```yaml
- uses: ./.github/actions/sign-macos-binaries
  with:
    directory: <value>
    executable-name: <value>
```

Requires macOS. The action supports flat .NET desktop bundles with Mach-O libraries or helpers, and standalone publish directories. Nested framework, app, and plugin bundles are explicitly rejected rather than incorrectly signed. Projects using them need their own nested signing plan. The caller supplies any certificate setup. No notarization, hardened runtime, entitlements, or provisioning profile is added. Do not use the action for unsigned ThaiQuiz packages.

## Implementation

The action invokes `sign-macos-binaries.sh` through `github.action_path`. The script uses the inputs supplied by the composite action. The workflow interface is defined in `action.yml`.
