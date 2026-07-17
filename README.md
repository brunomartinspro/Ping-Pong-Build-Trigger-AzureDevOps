# Ping Pong Build Trigger Azure DevOps Extension

This Azure Pipelines task downloads and runs [Ping Pong Build Trigger](https://github.com/brunomartinspro/Ping-Pong-Build-Trigger) to discover a workable order for interdependent builds.

## Usage

```yaml
steps:
- task: ping-pong-build-trigger@2
  inputs:
    mode: AzureDevOps
    apiKey: $(PingPongPat)
    source: https://dev.azure.com/your-organization/your-project
    projectName: your-project
    sourceBranch: main
    lastKnownFile: ''
    maxErrorCycles: 6
    infiniteCycles: false
    releaseVersion: latest
```

Store the personal access token in a secret pipeline variable; never place it directly in YAML. Grant only the permissions required to queue and inspect the target builds.

`releaseVersion` defaults to `latest`, so every run resolves the current upstream GitHub release. To make a pipeline reproducible, pin a tag such as `v1.0.0`.

## Development

```bash
cd Extension
npm test
# On a machine with PowerShell 7 and Pester installed:
pwsh -Command 'npm run test:powershell'
```
