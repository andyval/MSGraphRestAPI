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
