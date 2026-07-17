BeforeAll {
    Import-Module "$PSScriptRoot/../task/PingPongBuildTrigger.Common.psm1" -Force
}

Describe 'ConvertTo-Boolean' {
    It 'accepts common true values' {
        foreach ($value in @('true', 'TRUE', '1', 'yes')) {
            ConvertTo-Boolean $value | Should -BeTrue
        }
    }

    It 'rejects missing and unknown values' {
        foreach ($value in @('', 'false', '0', 'anything')) {
            ConvertTo-Boolean $value | Should -BeFalse
        }
    }
}

Describe 'Get-ExecutableArguments' {
    It 'keeps values with spaces as one argument and does not expose a PAT in a command string' {
        $arguments = Get-ExecutableArguments -Mode AzureDevOps -ApiKey 'token with spaces' -Source 'https://dev.azure.com/example' -ProjectName 'Example Project' -SourceBranch main -LastKnownFile 'C:\build order.json' -MaxErrorCycles 6 -InfiniteCycles true

        $arguments | Should -Contain 'token with spaces'
        $arguments | Should -Contain 'Example Project'
        $arguments | Should -Contain 'C:\build order.json'
        $arguments | Should -Contain '--infinite-cycles'
        $arguments.Count | Should -Be 16
    }

    It 'omits optional empty values and disabled flags' {
        $arguments = Get-ExecutableArguments -MaxErrorCycles 0 -InfiniteCycles false

        $arguments.Count | Should -Be 0
    }
}

Describe 'Get-ReleaseAsset' {
    It 'builds a stable tag download URL for an explicit version' {
        $release = Get-ReleaseAsset -ReleaseVersion '1.2.3'

        $release.Version | Should -Be 'v1.2.3'
        $release.Uri.AbsoluteUri | Should -Be 'https://github.com/brunomartinspro/Ping-Pong-Build-Trigger/releases/download/v1.2.3/Ping-Pong-Build-Trigger-v1.2.3.zip'
    }

    It 'rejects unsafe version strings' {
        { Get-ReleaseAsset -ReleaseVersion '../bad' } | Should -Throw
    }
}
