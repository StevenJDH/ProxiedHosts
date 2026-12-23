# resolve-dotnet-version

Resolve the three-part package and four-part release version convention.

## Inputs

| Input | Default | Description |
|---|---|---|
| `project` | Required | Path to the version-owning MSBuild project. |
| `version-override` | Empty | Optional four-part version, with or without a `v` prefix. |

## Outputs

- `package_version`: Three-part package version.
- `assembly_version`: Four-part assembly version.
- `file_version`: Four-part file version.
- `version`: Release version.
- `tag`: Release tag.

## Usage

```yaml
- uses: ./.github/actions/resolve-dotnet-version
  with:
    project: <value>
```

Requires the .NET SDK and Bash. The action reads evaluated MSBuild properties and does not edit project files. `AssemblyVersion` and `FileVersion` must match when no override is supplied.

## Implementation

The action invokes `resolve-dotnet-version.sh` through `github.action_path`. The script uses the inputs supplied by the composite action. The workflow interface is defined in `action.yml`.
