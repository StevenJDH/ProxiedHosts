# package-binaries

Package a native or managed publish directory into a root-level ZIP or TAR.GZ archive.

## Inputs

| Input | Default | Description |
|---|---|---|
| `source-directory` | Required | Existing publish output directory. |
| `executable-name` | Required | Executable filename, including the extension if applicable. |
| `archive-path` | Required | Destination .zip or .tar.gz archive (must not exist). |
| `include-dependencies` | `true` | Copy the complete output rather than just the executable. |
| `exclude-patterns` | `*.pdb; *.dbg` | Newline-separated filename globs to remove recursively. |
| `additional-files` | Empty | Newline-separated required files to copy to archive root. |
| `optional-files` | `README.md; LICENSE` | Newline-separated files to copy if present. |

## Usage

```yaml
- uses: ./.github/actions/package-binaries
  with:
    source-directory: <value>
    executable-name: <value>
    archive-path: <value>
```

Requires PowerShell 7. Unix also requires `cp`, `chmod`, and `tar`. Use a `.zip` archive on Windows or a `.tar.gz` archive on Unix to preserve executable bits. The action rejects an existing archive and filename collisions. It includes dotfiles, removes matching debug symbols, and uses temporary staging rather than changing the publish directory. For macOS `.app` bundles, use the dedicated DMG action.

## Implementation

The action invokes `package-binaries.ps1` through `github.action_path`. The script uses the inputs supplied by the composite action. The workflow interface is defined in `action.yml`.
