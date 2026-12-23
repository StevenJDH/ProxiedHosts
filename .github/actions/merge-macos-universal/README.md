# merge-macos-universal

Merge matching ARM64 and x86_64 Mach-O publish outputs into a universal directory.

## Inputs

| Input | Default | Description |
|---|---|---|
| `arm64-directory` | Required | ARM64 publish directory. |
| `x64-directory` | Required | x64 publish directory. |
| `output-directory` | Required | New or empty destination directory. |
| `executable-name` | Required | Main executable filename. |
| `remove-debug-symbols` | `true` | Remove `.pdb`, `.dbg`, and `.dSYM` files. |

## Usage

```yaml
- uses: ./.github/actions/merge-macos-universal
  with:
    arm64-directory: <value>
    x64-directory: <value>
    output-directory: <value>
    executable-name: <value>
```

Requires macOS. The action uses ARM64 non-Mach-O resources as common resources, so the caller must ensure they are architecture-independent. It rejects missing Mach-O counterparts and overlapping directories, and accepts already-universal slices. The destination must be absent or empty. Sign the result afterward.

## Implementation

The action invokes `merge-macos-universal.sh` through `github.action_path`. The script uses the inputs supplied by the composite action. The workflow interface is defined in `action.yml`.
