# setup-dotnet-build

Install the .NET SDK, with optional NuGet caching, Linux prerequisites, and workload installation.

## Inputs

| Input | Default | Description |
|---|---|---|
| `dotnet-version` | `10.0.x` | SDK version accepted by setup-dotnet. |
| `cache-nuget` | `true` | Enable NuGet caching: true or false. |
| `cache-path` | `~/.nuget/packages` | NuGet global packages directory to cache. |
| `cache-key-suffix` | Empty | Extra cache identity for custom restore requirements. |
| `linux-aot-prerequisites` | `false` | Install base Linux Native AOT prerequisites: true or false. |
| `linux-extra-packages` | Empty | Whitespace-separated additional apt package names. |
| `workloads` | Empty | Whitespace-separated .NET workload IDs (optional). |

## Usage

```yaml
- uses: ./.github/actions/setup-dotnet-build
  with:
```

Check out the repository first. Linux package installation assumes an apt-based runner with `sudo`. Cache keys include the OS, architecture, SDK request, and dependency inputs. For a custom NuGet path, configure NuGet separately. Workload installation is optional. No MAUI platform policy is imposed.

## Implementation

The action invokes `install-dotnet-workloads.ps1` and `install-linux-prerequisites.sh` through `github.action_path`. These scripts use the inputs supplied by the composite action. The workflow interface is defined in `action.yml`.
