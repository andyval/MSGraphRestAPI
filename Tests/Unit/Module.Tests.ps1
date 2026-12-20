BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'TestHelpers.ps1')
    Import-MSGRTestModule
}

Describe 'MSGraphRestAPI module' {
    It 'has a valid manifest' {
        { Test-ModuleManifest -Path $script:ModuleManifest -ErrorAction Stop } | Should -Not -Throw
    }

    It 'exports the expected commands' {
        $Expected = @(
            'Add-MSGRGroupMember', 'Get-MSGRAutopilotDevice', 'Get-MSGRAutopilotImportStatus', 'Get-MSGRAutopilotProfileStatus',
            'Get-MSGREntraDevice', 'Get-MSGRGroup', 'Get-MSGRGroupMember', 'Get-MSGRIntuneDevice',
            'Get-MSGRUser', 'New-MSGRUser', 'Set-MSGRUser', 'Remove-MSGRUser', 'Import-MSGRAutopilotDevice', 'Remove-MSGRAutopilotDevice', 'Remove-MSGREntraDevice',
            'Remove-MSGRGroupMember', 'Remove-MSGRIntuneDevice'
        )
        $Exported = (Get-Command -Module MSGraphRestAPI -CommandType Function).Name | Sort-Object
        $Exported | Should -Be ($Expected | Sort-Object)
    }

    It 'exports Add-MSGRAutopilotDevice as an alias for Import-MSGRAutopilotDevice' {
        $Alias = Get-Alias -Name Add-MSGRAutopilotDevice -ErrorAction Stop
        $Alias.Definition | Should -Be 'Import-MSGRAutopilotDevice'
        $Alias.Source | Should -Be 'MSGraphRestAPI'
    }

    It 'lists Graph permissions for every exported command' {
        $Permissions = Import-PowerShellDataFile -Path (Join-Path -Path $PSScriptRoot -ChildPath '../../tools/Permissions.psd1')
        foreach ($Name in (Get-Command -Module MSGraphRestAPI -CommandType Function).Name) {
            $Permissions.Keys | Should -Contain $Name -Because "$Name needs a Permissions entry in tools/Permissions.psd1"
        }
    }

    It 'requires MSGraphRequest 2.0.0 or later' {
        $Manifest = Import-PowerShellDataFile -Path $script:ModuleManifest
        $Required = $Manifest.RequiredModules | Where-Object { $_.ModuleName -eq 'MSGraphRequest' }
        [version]$Required.ModuleVersion | Should -BeGreaterOrEqual ([version]'2.0.0')
    }

    It 'has release notes for the current version' {
        $Manifest = Import-PowerShellDataFile -Path $script:ModuleManifest
        $Manifest.PrivateData.PSData.ReleaseNotes | Should -Match ([regex]::Escape($Manifest.ModuleVersion))
    }
}

Describe 'Help for <_>' -ForEach @((Get-Command -Module MSGraphRestAPI -CommandType Function).Name) {
    BeforeAll {
        $Help = Get-Help -Name $_ -Full
    }

    It 'has a synopsis' {
        $Help.Synopsis | Should -Not -BeNullOrEmpty
    }

    It 'has at least one example, each with a short title for the docs' {
        $Examples = @($Help.examples.example)
        $Examples.Count | Should -BeGreaterThan 0
        foreach ($Example in $Examples) {
            (($Example.remarks | ForEach-Object { $_.Text }) -join '').Trim() | Should -Not -BeNullOrEmpty -Because "every .EXAMPLE needs a title line after the command"
        }
    }

    It 'documents every parameter' {
        $Common = [System.Management.Automation.PSCmdlet]::CommonParameters + [System.Management.Automation.PSCmdlet]::OptionalCommonParameters
        $Parameters = (Get-Command -Name $_).Parameters.Keys | Where-Object { $_ -notin $Common }
        foreach ($Parameter in $Parameters) {
            $ParamHelp = $Help.parameters.parameter | Where-Object { $_.name -eq $Parameter }
            (($ParamHelp.description | ForEach-Object { $_.Text }) -join '').Trim() | Should -Not -BeNullOrEmpty -Because "-$Parameter needs a .PARAMETER description"
        }
    }
}
