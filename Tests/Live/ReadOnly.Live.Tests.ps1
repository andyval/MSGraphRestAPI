#Requires -Modules MSGraphRequest
<#
    Read-only checks against a real tenant. Nothing here creates, changes or deletes anything.
    Run with:  ./Tests/Invoke-MSGRTests.ps1 -Live   (after Connect-MSGraphRequest)
    Values come from Tests/Live/Live.settings.local.json, which git ignores.
#>
BeforeDiscovery {
    $script:SettingsPath = Join-Path -Path $PSScriptRoot -ChildPath 'Live.settings.local.json'
    $script:HasSettings = Test-Path -Path $script:SettingsPath
}

BeforeAll {
    $SettingsPath = Join-Path -Path $PSScriptRoot -ChildPath 'Live.settings.local.json'
    if (-not (Test-Path -Path $SettingsPath)) {
        # The Describe block is skipped in this case; see BeforeDiscovery.
        return
    }
    $script:Settings = Get-Content -Path $SettingsPath -Raw | ConvertFrom-Json

    Get-Module -Name MSGraphRestAPI | Remove-Module -Force
    Import-Module -Name (Join-Path -Path $PSScriptRoot -ChildPath '../../MSGraphRestAPI/MSGraphRestAPI.psd1') -Force -ErrorAction Stop
    $Connected = & (Get-Module -Name MSGraphRestAPI) { Test-MSGRConnection }
    if (-not $Connected) {
        throw 'Run Connect-MSGraphRequest before the live tests.'
    }
}

Describe 'Live read-only lookups' -Tag 'Live' -Skip:(-not $script:HasSettings) {
    It 'Get-MSGRUser finds the user by UPN' {
        (Get-MSGRUser -UserId $Settings.UserPrincipalName).userPrincipalName | Should -Be $Settings.UserPrincipalName
    }

    It 'Get-MSGRUser -Search finds the user' {
        (Get-MSGRUser -Search $Settings.UserSearch -Property id, userPrincipalName).userPrincipalName | Should -Contain $Settings.UserPrincipalName
    }

    It 'Get-MSGRUser returns nothing for a user that does not exist' {
        Get-MSGRUser -Filter "userPrincipalName eq 'no.such.user.$([guid]::NewGuid())@contoso.com'" | Should -BeNullOrEmpty
    }

    It 'Get-MSGRGroup finds the group by name' {
        (Get-MSGRGroup -DisplayName $Settings.GroupName).displayName | Should -Be $Settings.GroupName
    }

    It 'Get-MSGRGroup prefix match only returns names with that prefix' {
        $Groups = @(Get-MSGRGroup -DisplayName "$($Settings.GroupPrefix)*")
        $Groups.Count | Should -BeGreaterThan 0
        $Groups.displayName | ForEach-Object { $_ | Should -BeLike "$($Settings.GroupPrefix)*" }
    }

    It 'Get-MSGRGroupMember lists members with a MemberType' {
        $Members = @(Get-MSGRGroup -DisplayName $Settings.GroupName | Get-MSGRGroupMember -Top 5)
        $Members.Count | Should -BeGreaterThan 0
        $Members.MemberType | Should -Not -Contain $null
    }

    It 'Get-MSGREntraDevice finds the device by name' {
        (Get-MSGREntraDevice -DisplayName $Settings.EntraDeviceName).displayName | Should -Be $Settings.EntraDeviceName
    }

    It 'Get-MSGRIntuneDevice finds the device by name and serial' {
        (Get-MSGRIntuneDevice -DeviceName $Settings.IntuneDeviceName).deviceName | Should -Be $Settings.IntuneDeviceName
        (Get-MSGRIntuneDevice -SerialNumber $Settings.SerialNumber).serialNumber | Should -Contain $Settings.SerialNumber
    }

    It 'Intune and Entra agree on the device ID' {
        $Intune = Get-MSGRIntuneDevice -DeviceName $Settings.IntuneDeviceName | Select-Object -First 1
        (Get-MSGREntraDevice -DeviceId $Intune.azureADDeviceId).deviceId | Should -Be $Intune.azureADDeviceId
    }

    It 'Get-MSGRAutopilotDevice finds the device by serial and group tag' {
        (Get-MSGRAutopilotDevice -SerialNumber $Settings.SerialNumber).serialNumber | Should -Be $Settings.SerialNumber
        (Get-MSGRAutopilotDevice -GroupTag $Settings.GroupTag).serialNumber | Should -Contain $Settings.SerialNumber
    }

    It 'Get-MSGRAutopilotProfileStatus reports a profile status for the device' {
        $Status = Get-MSGRAutopilotProfileStatus -SerialNumber $Settings.SerialNumber
        $Status.ProfileStatus | Should -Not -BeNullOrEmpty
    }

    It 'Get-MSGRAutopilotImportStatus returns only real records' {
        Get-MSGRAutopilotImportStatus | ForEach-Object { $_.Id | Should -Not -BeNullOrEmpty }
    }
}
