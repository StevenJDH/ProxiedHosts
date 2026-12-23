# create-github-release

Generate SHA-256 checksums, resolve release notes, and create a stable or preview GitHub release.

## Inputs

| Input | Default | Description |
|---|---|---|
| `tag` | Required | Git release tag. |
| `target` | Required | Commit SHA or branch to target. |
| `assets-directory` | Required | Directory of downloaded release assets. |
| `asset-pattern` | `*` | Single filename glob selecting release assets. |
| `prerelease` | `false` | true for preview, false for stable. |
| `release-notes-file` | Empty | Explicit release notes file. If omitted, conventional notes are used when available. |
| `release-notes-directory` | `.github/release-notes` | Default release notes directory. An empty value disables lookup. |
| `version` | Empty | Version for default release notes filename, defaulting to the tag. |
| `title` | Empty | Release title, defaulting to the tag. |
| `token` | Required | Caller-provided token with contents: write. |
| `repository` | Empty | Target owner/repository, defaulting to the caller's repository. |

## Usage

```yaml
- uses: ./.github/actions/create-github-release
  with:
    tag: <value>
    target: <value>
    assets-directory: <value>
    token: <value>
```

Requires a Linux runner with GitHub CLI, Bash, and `sha256sum`. The caller must grant `contents: write` and decide whether to run in artifacts-only mode (normally skipped). Only files matching `asset-pattern` are uploaded, along with `SHA256SUMS.txt`. Existing releases are never updated. Explicit notes take precedence over `<release-notes-directory>/<version>.md`. Otherwise, GitHub-generated notes are used. The caller validates project-specific required assets before invoking.

## Implementation

The action invokes `create-github-release.sh` through `github.action_path`. The script uses the inputs supplied by the composite action. The workflow interface is defined in `action.yml`.
