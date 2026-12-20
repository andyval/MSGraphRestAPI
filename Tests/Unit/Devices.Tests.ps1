BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'TestHelpers.ps1')
    Import-MSGRTestModule
}

Describe 'Get-MSGREntraDevice' {
    BeforeEach { Set-MSGRTestMocks }

    It 'finds a device by exact name' {
        Get-MSGREntraDevice -DisplayName 'LAPTOP-12345' | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter {
            (ConvertFrom-MSGRTestUri $Resource) -eq "devices?`$filter=displayName eq 'LAPTOP-12345'"
        }
    }

    It 'turns a trailing * into startswith' {
        Get-MSGREntraDevice -DisplayName 'LAPTOP-*' | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter {
            (ConvertFrom-MSGRTestUri $Resource) -eq "devices?`$filter=startswith(displayName,'LAPTOP-')"
        }
    }

    It 'finds a device by its Entra device ID' {
        Get-MSGREntraDevice -DeviceId '11111111-2222-3333-4444-555555555555' | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter {
            (ConvertFrom-MSGRTestUri $Resource) -eq "devices?`$filter=deviceId eq '11111111-2222-3333-4444-555555555555'"
        }
    }

    It 'gets a device by object ID' {
        Get-MSGREntraDevice -Id 'obj-1' | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Resource -eq 'devices/obj-1' }
    }

    It 'filters by operating system as an advanced query' {
        Get-MSGREntraDevice -OperatingSystem Windows -Filter 'accountEnabled eq false' | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter {
            $Uri = ConvertFrom-MSGRTestUri $Resource
            $Uri -like "*`$filter=(operatingSystem eq 'Windows') and (accountEnabled eq false)*" -and $Uri -like '*$count=true*'
        }
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Add-AuthenticationHeaderItem -Times 1 -Exactly
    }
}

Describe 'Get-MSGRIntuneDevice' {
    BeforeEach { Set-MSGRTestMocks }

    It 'finds a device by name' {
        Get-MSGRIntuneDevice -DeviceName 'LAPTOP-12345' | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter {
            (ConvertFrom-MSGRTestUri $Resource) -eq "deviceManagement/managedDevices?`$filter=deviceName eq 'LAPTOP-12345'"
        }
    }

    It 'finds a device by serial number' {
        Get-MSGRIntuneDevice -SerialNumber 'PF3ABCDE' | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter {
            (ConvertFrom-MSGRTestUri $Resource) -eq "deviceManagement/managedDevices?`$filter=serialNumber eq 'PF3ABCDE'"
        }
    }

    It 'combines user and operating system with and' {
        Get-MSGRIntuneDevice -UserPrincipalName 'jane.doe@contoso.com' -OperatingSystem Windows | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter {
            (ConvertFrom-MSGRTestUri $Resource) -eq "deviceManagement/managedDevices?`$filter=(userPrincipalName eq 'jane.doe@contoso.com') and (operatingSystem eq 'Windows')"
        }
    }

    It 'gets a device by Intune ID' {
        Get-MSGRIntuneDevice -ManagedDeviceId 'md-1' | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Resource -eq 'deviceManagement/managedDevices/md-1' }
    }

    It 'caps the page size at 1000' {
        Get-MSGRIntuneDevice -Top 5000 | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { (ConvertFrom-MSGRTestUri $Resource) -like '*$top=1000*' }
    }
}

Describe 'Remove-MSGRIntuneDevice' {
    BeforeEach {
        Set-MSGRTestMocks -Response {
            [PSCustomObject]@{ id = 'md1'; deviceName = 'LAPTOP-12345'; serialNumber = 'PF3ABC1' }
        }
        Mock -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Delete } -MockWith { }
        Mock -ModuleName MSGraphRestAPI -CommandName Write-Error -MockWith { }
    }

    It 'asks for confirmation by default' {
        (Get-Command Remove-MSGRIntuneDevice).ScriptBlock.Attributes |
            Where-Object { $_ -is [System.Management.Automation.CmdletBindingAttribute] } |
            ForEach-Object { $_.ConfirmImpact } | Should -Be 'High'
    }

    It 'looks up the serial number and deletes the match' {
        $Result = Remove-MSGRIntuneDevice -SerialNumber 'PF3ABC1' -Confirm:$false
        $Result.Status | Should -Be 'Removed'
        $Result.DeviceName | Should -Be 'LAPTOP-12345'
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter {
            $Get -and (ConvertFrom-MSGRTestUri $Resource) -like "*serialNumber eq 'PF3ABC1'*"
        }
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter {
            $Delete -and $Resource -eq 'deviceManagement/managedDevices/md1'
        }
    }

    It 'deletes objects piped from Get-MSGRIntuneDevice without another lookup' {
        [PSCustomObject]@{ id = 'md2'; deviceName = 'LAPTOP-2'; serialNumber = 'S2'; azureADDeviceId = 'aad2' } |
            Remove-MSGRIntuneDevice -Confirm:$false | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter { $Delete -and $Resource -like '*/md2' }
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 0 -Exactly -ParameterFilter { $Get }
    }

    It 'matches an Entra device piped in by its deviceId, not its object ID' {
        [PSCustomObject]@{ id = 'entra-object-id'; displayName = 'LAPTOP-12345'; deviceId = 'aad1' } |
            Remove-MSGRIntuneDevice -Confirm:$false | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter {
            $Get -and (ConvertFrom-MSGRTestUri $Resource) -like "*azureADDeviceId eq 'aad1'*"
        }
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter { $Delete -and $Resource -like '*/md1' }
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 0 -Exactly -ParameterFilter { $Delete -and $Resource -like '*entra-object-id*' }
    }

    It 'refuses wildcards' {
        { Remove-MSGRIntuneDevice -DeviceName 'LAPTOP-*' -Confirm:$false } | Should -Throw '*Wildcards*'
    }

    It 'sends nothing with -WhatIf' {
        Remove-MSGRIntuneDevice -DeviceName 'LAPTOP-12345' -WhatIf
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 0 -Exactly -ParameterFilter { $Delete }
    }

    It 'reports a name that is not in Intune as NotFound' {
        Mock -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Get } -MockWith { New-MSGRTestEmptyResponse }
        $Result = Remove-MSGRIntuneDevice -DeviceName 'NOTHERE' -Confirm:$false -WarningAction SilentlyContinue
        $Result.Status | Should -Be 'NotFound'
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 0 -Exactly -ParameterFilter { $Delete }
    }

    It 'treats a device that is already gone as NotFound, without an error' {
        Mock -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Delete } -MockWith { throw 'ResourceNotFound: Resource not found.' }
        $Result = Remove-MSGRIntuneDevice -ManagedDeviceId 'md9' -Confirm:$false
        $Result.Status | Should -Be 'NotFound'
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Write-Error -Times 0 -Exactly
    }

    It 'reports a failure with Graph''s reason and carries on' {
        Mock -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Delete } -MockWith { throw 'Forbidden: Insufficient privileges.' }
        $Results = @('a', 'b') | ForEach-Object { [PSCustomObject]@{ id = $_ } } | Remove-MSGRIntuneDevice -Confirm:$false
        $Results.Count | Should -Be 2
        $Results[0].Status | Should -Be 'Failed'
        $Results[0].Error | Should -BeLike '*Insufficient*'
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Write-Error -Times 2 -Exactly
    }
}

Describe 'Remove-MSGREntraDevice' {
    BeforeEach {
        Set-MSGRTestMocks -Response {
            [PSCustomObject]@{ id = 'obj1'; displayName = 'LAPTOP-12345'; deviceId = 'aad1' }
        }
        Mock -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Delete } -MockWith { }
        Mock -ModuleName MSGraphRestAPI -CommandName Write-Error -MockWith { }
    }

    It 'asks for confirmation by default' {
        (Get-Command Remove-MSGREntraDevice).ScriptBlock.Attributes |
            Where-Object { $_ -is [System.Management.Automation.CmdletBindingAttribute] } |
            ForEach-Object { $_.ConfirmImpact } | Should -Be 'High'
    }

    It 'looks up the name and deletes by object ID' {
        $Result = Remove-MSGREntraDevice -DisplayName 'LAPTOP-12345' -Confirm:$false
        $Result.Status | Should -Be 'Removed'
        $Result.Id | Should -Be 'obj1'
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter {
            $Delete -and $Resource -eq 'devices/obj1'
        }
    }

    It 'deletes by deviceId with the alternate key' {
        Remove-MSGREntraDevice -DeviceId 'aad1' -Confirm:$false | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter {
            $Delete -and (ConvertFrom-MSGRTestUri $Resource) -eq "devices(deviceId='aad1')"
        }
    }

    It 'deletes objects piped from Get-MSGREntraDevice without another lookup' {
        [PSCustomObject]@{ id = 'obj2'; displayName = 'LAPTOP-2'; deviceId = 'aad2' } | Remove-MSGREntraDevice -Confirm:$false | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter { $Delete -and $Resource -eq 'devices/obj2' }
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 0 -Exactly -ParameterFilter { $Get }
    }

    It 'matches an Intune device piped in by its azureADDeviceId, not its Intune ID' {
        [PSCustomObject]@{ id = 'intune-id'; deviceName = 'LAPTOP-12345'; serialNumber = 'S1'; azureADDeviceId = 'aad1' } |
            Remove-MSGREntraDevice -Confirm:$false | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter {
            $Delete -and (ConvertFrom-MSGRTestUri $Resource) -eq "devices(deviceId='aad1')"
        }
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 0 -Exactly -ParameterFilter { $Delete -and $Resource -like '*intune-id*' }
    }

    It 'skips an Intune device that has no Entra device' {
        [PSCustomObject]@{ id = 'intune-id'; deviceName = 'LAPTOP-9'; azureADDeviceId = '00000000-0000-0000-0000-000000000000' } |
            Remove-MSGREntraDevice -Confirm:$false -WarningAction SilentlyContinue | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 0 -Exactly -ParameterFilter { $Delete }
    }

    It 'refuses wildcards' {
        { Remove-MSGREntraDevice -DisplayName 'LAPTOP-*' -Confirm:$false } | Should -Throw '*Wildcards*'
    }

    It 'sends nothing with -WhatIf' {
        Remove-MSGREntraDevice -Id 'obj1' -WhatIf
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 0 -Exactly -ParameterFilter { $Delete }
    }

    It 'reports a failure with Graph''s reason' {
        Mock -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Delete } -MockWith { throw 'BadRequest: Device is registered in Windows Autopilot.' }
        $Result = Remove-MSGREntraDevice -Id 'obj1' -Confirm:$false
        $Result.Status | Should -Be 'Failed'
        $Result.Error | Should -BeLike '*Autopilot*'
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Write-Error -Times 1 -Exactly
    }
}
