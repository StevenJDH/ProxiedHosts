# resolve-dotnet-assembly-name

Read and validate the evaluated MSBuild AssemblyName.

## Inputs

| Input | Default | Description |
|---|---|---|
| `project` | Required | Path to the MSBuild project. |

## Outputs

- `assembly-name`: Validated assembly/executable base name.

## Usage

```yaml
- uses: ./.github/actions/resolve-dotnet-assembly-name
  with:
    project: <value>
```

Requires the .NET SDK and Bash. No extension is appended. Call the action once per project.

## Implementation

The action invokes `resolve-dotnet-assembly-name.sh` through `github.action_path`. The script uses the inputs supplied by the composite action. The workflow interface is defined in `action.yml`.
