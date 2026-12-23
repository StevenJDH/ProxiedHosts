# publish-dotnet-aot

Publish one self-contained Native AOT project and verify its executable.

## Inputs

| Input | Default | Description |
|---|---|---|
| `project` | Required | Path to a project. |
| `rid` | Required | Target .NET runtime identifier. |
| `output-directory` | Required | Publish output directory. |
| `executable-name` | Required | Expected executable base name, without .exe. |
| `package-version` | Empty | Optional package Version. |
| `assembly-version` | Empty | Optional AssemblyVersion. |
| `file-version` | Empty | Optional FileVersion. |
| `configuration` | `Release` | MSBuild configuration. |
| `additional-properties` | Empty | One additional MSBuild Name=Value per line. |

## Usage

```yaml
- uses: ./.github/actions/publish-dotnet-aot
  with:
    project: <value>
    rid: <value>
    output-directory: <value>
    executable-name: <value>
```

Requires the .NET SDK and a compatible native toolchain. Call the action for each project and RID. Additional properties cannot override the core publish options. Values are passed as arguments, not evaluated as shell code.

## Implementation

The action invokes `publish-dotnet-aot.ps1` through `github.action_path`. The script uses the inputs supplied by the composite action. The workflow interface is defined in `action.yml`.
