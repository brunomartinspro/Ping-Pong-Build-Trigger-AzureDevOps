Set-StrictMode -Version Latest

function ConvertTo-Boolean {
    [CmdletBinding()]
    param([AllowNull()][string]$Value)

    if ([string]::IsNullOrWhiteSpace($Value)) { return $false }

    switch ($Value.Trim().ToLowerInvariant()) {
        'true' { return $true }
        '1' { return $true }
        'yes' { return $true }
        default { return $false }
    }
}

function Get-ReleaseAsset {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$ReleaseVersion,
        [string]$Repository = 'brunomartinspro/Ping-Pong-Build-Trigger'
    )

    if ($ReleaseVersion -eq 'latest') {
        $release = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repository/releases/latest" -Headers @{ 'User-Agent' = 'Ping-Pong-Build-Trigger-AzureDevOps' } -ErrorAction Stop
        $asset = @($release.assets | Where-Object { $_.name -match '^Ping-Pong-Build-Trigger-.*\.zip$' }) | Select-Object -First 1
        if ($null -eq $asset) {
            throw "The latest release for '$Repository' does not contain a Ping-Pong-Build-Trigger ZIP asset."
        }

        return [pscustomobject]@{ Version = $release.tag_name; Uri = [uri]$asset.browser_download_url }
    }

    if ($ReleaseVersion -notmatch '^v?[0-9]+(?:\.[0-9]+){1,3}(?:[-+][0-9A-Za-z.-]+)?$') {
        throw "ReleaseVersion '$ReleaseVersion' must be 'latest' or a semantic version tag (for example, v1.0.0)."
    }

    $tag = if ($ReleaseVersion.StartsWith('v')) { $ReleaseVersion } else { "v$ReleaseVersion" }
    return [pscustomobject]@{
        Version = $tag
        Uri = [uri]"https://github.com/$Repository/releases/download/$tag/Ping-Pong-Build-Trigger-$tag.zip"
    }
}

function Get-ExecutableArguments {
    [CmdletBinding()]
    param(
        [string]$Mode,
        [string]$ApiKey,
        [string]$Source,
        [string]$ProjectName,
        [string]$SourceBranch,
        [string]$LastKnownFile,
        [int]$MaxErrorCycles,
        [string]$InfiniteCycles
    )

    $arguments = [System.Collections.Generic.List[string]]::new()
    $options = @(
        @{ Name = '--mode'; Value = $Mode },
        @{ Name = '--source'; Value = $Source },
        @{ Name = '--api-key'; Value = $ApiKey },
        @{ Name = '--project-name'; Value = $ProjectName },
        @{ Name = '--source-branch'; Value = $SourceBranch },
        @{ Name = '--last-known-file'; Value = $LastKnownFile }
    )

    foreach ($option in $options) {
        if (-not [string]::IsNullOrWhiteSpace([string]$option.Value)) {
            $arguments.Add($option.Name)
            $arguments.Add([string]$option.Value)
        }
    }

    if ($MaxErrorCycles -gt 0) {
        $arguments.Add('--cycles')
        $arguments.Add([string]$MaxErrorCycles)
    }

    if (ConvertTo-Boolean $InfiniteCycles) {
        $arguments.Add('--infinite-cycles')
        $arguments.Add('True')
    }

    return $arguments.ToArray()
}

Export-ModuleMember -Function ConvertTo-Boolean, Get-ReleaseAsset, Get-ExecutableArguments
