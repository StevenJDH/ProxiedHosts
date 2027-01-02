# package-binaries

Package a native or managed publish directory into a root-level ZIP or TAR.GZ archive, or stage its contents in a directory.

## Inputs

| Input | Default | Description |
|---|---|---|
| `source-directory` | Required | Existing publish output directory. |
| `executable-name` | Required | Executable filename, including the extension if applicable. |
| `archive-path` | Empty | Destination .zip or .tar.gz archive (must not exist). |
| `output-directory` | Empty | Destination directory for uncompressed files (must not exist). |
| `include-dependencies` | `true` | Copy the complete output rather than just the executable. |
| `exclude-patterns` | `*.pdb; *.dbg` | Newline-separated filename globs to remove recursively. |
| `additional-files` | Empty | Newline-separated required files to copy to the package root. |
| `optional-files` | `README.md; LICENSE` | Newline-separated files to copy if present. |

## Usage

```yaml
- uses: ./.github/actions/package-binaries
  with:
    source-directory: <value>
    executable-name: <value>
    archive-path: <value>
```

Requires PowerShell 7. Unix also requires `cp` and `chmod`, plus `tar` for `.tar.gz` archives. Specify either `archive-path` or `output-directory`. For standalone packages, use a `.zip` archive on Windows or a `.tar.gz` archive on Unix to preserve executable bits. To package multiple applications together, stage each one in a separate directory outside the source tree. The action rejects existing destinations and filename collisions. It includes dotfiles, removes matching debug symbols, and uses temporary staging without changing the publish directory. For macOS `.app` bundles, use the dedicated DMG action.

## Implementation

The action invokes `package-binaries.ps1` through `github.action_path`. The script uses the inputs supplied by the composite action. The workflow interface is defined in `action.yml`.
