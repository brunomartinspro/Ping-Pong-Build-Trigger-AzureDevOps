[CmdletBinding()]
param(
    [string]$mode,
    [string]$apiKey,
    [string]$source,
    [string]$projectName,
    [string]$sourceBranch,
    [string]$lastKnownFile,
    [ValidateRange(0, [int]::MaxValue)][int]$maxErrorCycles,
    [string]$infiniteCycles,
    [string]$releaseVersion = 'latest'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'PingPongBuildTrigger.Common.psm1') -Force

if (-not [string]::IsNullOrWhiteSpace($source)) {
    $sourceUri = $null
    if (-not [uri]::TryCreate($source, [UriKind]::Absolute, [ref]$sourceUri) -or $sourceUri.Scheme -notin @('http', 'https')) {
        throw "AzureDevOps Project URI must be an absolute HTTP or HTTPS URI."
    }
}

# Azure Pipelines agents can run older Windows PowerShell versions. Explicitly enable
# currently supported TLS protocols while retaining compatibility with those agents.
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
if ([enum]::GetNames([Net.SecurityProtocolType]) -contains 'Tls13') {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls13
}

$workRoot = if ($env:AGENT_TEMPDIRECTORY) { $env:AGENT_TEMPDIRECTORY } else { [IO.Path]::GetTempPath() }
$release = Get-ReleaseAsset -ReleaseVersion $releaseVersion
$safeVersion = $release.Version -replace '[^0-9A-Za-z._-]', '_'
$releaseLocation = Join-Path $workRoot "PingPongBuildTrigger-$safeVersion"
$zipPath = Join-Path $releaseLocation 'release.zip'
$executablePath = Join-Path $releaseLocation 'PingPongBuildTrigger.exe'

New-Item -ItemType Directory -Path $releaseLocation -Force | Out-Null

if (-not (Test-Path -LiteralPath $executablePath -PathType Leaf)) {
    Write-Host "Downloading Ping Pong Build Trigger $($release.Version)..."
    Remove-Item -LiteralPath $zipPath -Force -ErrorAction SilentlyContinue
    Invoke-WebRequest -Uri $release.Uri -OutFile $zipPath -UseBasicParsing -ErrorAction Stop

    Write-Host "Extracting Ping Pong Build Trigger $($release.Version)..."
    Expand-Archive -LiteralPath $zipPath -DestinationPath $releaseLocation -Force
}

if (-not (Test-Path -LiteralPath $executablePath -PathType Leaf)) {
    throw "The release archive did not contain PingPongBuildTrigger.exe."
}

$arguments = Get-ExecutableArguments -Mode $mode -ApiKey $apiKey -Source $source -ProjectName $projectName -SourceBranch $sourceBranch -LastKnownFile $lastKnownFile -MaxErrorCycles $maxErrorCycles -InfiniteCycles $infiniteCycles
Write-Host "Running Ping Pong Build Trigger $($release.Version)..."
& $executablePath @arguments
if ($LASTEXITCODE -ne 0) {
    throw "PingPongBuildTrigger.exe exited with code $LASTEXITCODE."
}
