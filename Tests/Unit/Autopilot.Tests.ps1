BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'TestHelpers.ps1')
    Import-MSGRTestModule
}

Describe 'Get-MSGRAutopilotDevice' {
    BeforeEach {
        Set-MSGRTestMocks -Response {
            [PSCustomObject]@{ id = 'ap1'; serialNumber = 'PF3ABC1'; groupTag = 'UserDevice' }
            [PSCustomObject]@{ id = 'ap2'; serialNumber = 'PF3ABC12'; groupTag = 'Kiosk' }
            [PSCustomObject]@{ id = 'ap3'; serialNumber = 'XPF3ABC1'; groupTag = 'Kiosk-Lobby' }
        }
    }

    It 'asks Graph for serials containing the value, then keeps the exact match' {
        $Result = @(Get-MSGRAutopilotDevice -SerialNumber 'PF3ABC1')
        $Result.id | Should -Be 'ap1'
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter {
            (ConvertFrom-MSGRTestUri $Resource) -eq "deviceManagement/windowsAutopilotDeviceIdentities?`$filter=contains(serialNumber,'PF3ABC1')"
        }
    }

    It 'supports wildcards in the serial number' {
        (Get-MSGRAutopilotDevice -SerialNumber 'PF3ABC1*').id | Should -Be @('ap1', 'ap2')
    }

    It 'filters by group tag locally' {
        (Get-MSGRAutopilotDevice -GroupTag 'Kiosk').id | Should -Be 'ap2'
        (Get-MSGRAutopilotDevice -GroupTag 'Kiosk*').id | Should -Be @('ap2', 'ap3')
    }

    It 'gets a device by ID' {
        Get-MSGRAutopilotDevice -Id 'ap1' | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Resource -eq 'deviceManagement/windowsAutopilotDeviceIdentities/ap1' }
    }
}

Describe 'Get-MSGRAutopilotImportStatus' {
    BeforeEach {
        Set-MSGRTestMocks -Response {
            [PSCustomObject]@{ id = 'i1'; serialNumber = 'PF3ABC1'; groupTag = 'Kiosk'; state = [PSCustomObject]@{ deviceImportStatus = 'complete'; deviceErrorCode = 0; deviceErrorName = '' } }
            [PSCustomObject]@{ id = 'i2'; serialNumber = 'PF3ABC2'; groupTag = ''; state = [PSCustomObject]@{ deviceImportStatus = 'error'; deviceErrorCode = 806; deviceErrorName = 'ZtdDeviceAlreadyAssigned' } }
        }
    }

    It 'flattens the import state' {
        $Result = Get-MSGRAutopilotImportStatus -SerialNumber 'PF3ABC2'
        $Result.ImportStatus | Should -Be 'error'
        $Result.ErrorCode | Should -Be 806
        $Result.ErrorName | Should -Be 'ZtdDeviceAlreadyAssigned'
        $Result.Id | Should -Be 'i2'
    }

    It 'filters by status' {
        (Get-MSGRAutopilotImportStatus -ImportStatus complete).SerialNumber | Should -Be 'PF3ABC1'
    }

    It 'downloads the import list only once for many serials from the pipeline' {
        'PF3ABC1', 'PF3ABC2' | Get-MSGRAutopilotImportStatus | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly
    }
}

Describe 'Get-MSGRAutopilotProfileStatus' {
    BeforeEach {
        Set-MSGRTestMocks -Response {
            $Uri = [uri]::UnescapeDataString($Resource)
            if ($Uri -like '*$expand=deploymentProfile*') {
                return [PSCustomObject]@{ id = 'ap1'; deploymentProfile = [PSCustomObject]@{ id = 'p1'; displayName = 'User Driven' } }
            }
            [PSCustomObject]@{ id = 'ap1'; serialNumber = 'PF3ABC1'; groupTag = 'UserDevice'; deploymentProfileAssignmentStatus = 'assignedInSync'; deploymentProfileAssignedDateTime = '2026-12-01T00:00:00Z' }
            [PSCustomObject]@{ id = 'ap2'; serialNumber = 'PF3ABC2'; groupTag = 'UserDevice'; deploymentProfileAssignmentStatus = 'notAssigned' }
        }
    }

    It 'always reads the beta endpoint' {
        Get-MSGRAutopilotProfileStatus | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $APIVersion -eq 'Beta' -and $Resource -like 'deviceManagement/windowsAutopilotDeviceIdentities*' }
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 0 -Exactly -ParameterFilter { $APIVersion -ne 'Beta' }
    }

    It 'reports an assigned profile with its name for a serial lookup' {
        $Result = Get-MSGRAutopilotProfileStatus -SerialNumber 'PF3ABC1'
        $Result.ProfileAssigned | Should -BeTrue
        $Result.ProfileStatus | Should -Be 'assignedInSync'
        $Result.ProfileName | Should -Be 'User Driven'
    }

    It 'lists devices still missing a profile' {
        (Get-MSGRAutopilotProfileStatus -GroupTag 'UserDevice' -NotAssigned).SerialNumber | Should -Be 'PF3ABC2'
    }

    It 'warns when the serial is not in Autopilot' {
        $Result = Get-MSGRAutopilotProfileStatus -SerialNumber 'NOTHERE' -WarningVariable Warnings -WarningAction SilentlyContinue
        $Result | Should -BeNullOrEmpty
        $Warnings | Should -Not -BeNullOrEmpty
    }

    It 'waits until the profile is assigned' {
        $script:Checks = 0
        Mock -ModuleName MSGraphRestAPI -CommandName Get-MSGRAutopilotProfileRecord -MockWith {
            $script:Checks++
            [PSCustomObject]@{ SerialNumber = 'PF3ABC9'; ProfileAssigned = ($script:Checks -ge 3); ProfileStatus = $(if ($script:Checks -ge 3) { 'assignedInSync' } else { 'notAssigned' }) }
        }
        $Result = Get-MSGRAutopilotProfileStatus -SerialNumber 'PF3ABC9' -Wait -IntervalSeconds 10
        $Result.ProfileAssigned | Should -BeTrue
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Get-MSGRAutopilotProfileRecord -Times 3 -Exactly
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Start-Sleep -Times 2 -Exactly
    }
}

Describe 'Import-MSGRAutopilotDevice (offline, no tenant)' {
    BeforeEach {
        Set-MSGRTestMocks
        Mock -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Post } -MockWith {
            $Sent = $Body | ConvertFrom-Json
            [PSCustomObject]@{ id = "imp-$($Sent.serialNumber)"; serialNumber = $Sent.serialNumber; groupTag = $Sent.groupTag; state = $Sent.state }
        }
        $script:Hash = [Convert]::ToBase64String([byte[]](1..16))
    }

    It 'sends nothing with -WhatIf' {
        Import-MSGRAutopilotDevice -SerialNumber 'PF3ABC1' -HardwareHash $script:Hash -GroupTag 'UserDevice' -WhatIf
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 0 -Exactly -ParameterFilter { $Post }
    }

    It 'posts the serial, hash and group tag' {
        $Result = Import-MSGRAutopilotDevice -SerialNumber 'PF3ABC1' -HardwareHash $script:Hash -GroupTag 'UserDevice'
        $Result.ImportStatus | Should -Be 'pending'
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter {
            $Sent = $Body | ConvertFrom-Json
            $Post -and $Resource -eq 'deviceManagement/importedWindowsAutopilotDeviceIdentities' -and
            $Sent.serialNumber -eq 'PF3ABC1' -and $Sent.hardwareIdentifier -eq $script:Hash -and $Sent.groupTag -eq 'UserDevice'
        }
    }

    It 'skips a device whose hash is not base64' {
        Import-MSGRAutopilotDevice -SerialNumber 'PF3ABC1' -HardwareHash 'not base64!!' -ErrorAction SilentlyContinue -ErrorVariable Errors
        $Errors | Should -Not -BeNullOrEmpty
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 0 -Exactly -ParameterFilter { $Post }
    }

    It 'reads the Get-WindowsAutopilotInfo CSV columns from the pipeline' {
        [PSCustomObject]@{ 'Device Serial Number' = 'PF3ABC7'; 'Hardware Hash' = $script:Hash; 'Group Tag' = 'Kiosk'; 'Windows Product ID' = '' } | Import-MSGRAutopilotDevice | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter {
            $Sent = $Body | ConvertFrom-Json
            $Post -and $Sent.serialNumber -eq 'PF3ABC7' -and $Sent.groupTag -eq 'Kiosk'
        }
    }
}

Describe 'Remove-MSGRAutopilotDevice' {
    BeforeEach {
        Set-MSGRTestMocks -Response {
            [PSCustomObject]@{ id = 'ap1'; serialNumber = 'PF3ABC1'; groupTag = 'Retired' }
            [PSCustomObject]@{ id = 'ap2'; serialNumber = 'PF3ABC12'; groupTag = 'Retired' }
        }
        Mock -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Delete } -MockWith { }
        Mock -ModuleName MSGraphRestAPI -CommandName Write-Error -MockWith { }
    }

    It 'asks for confirmation by default' {
        (Get-Command Remove-MSGRAutopilotDevice).ScriptBlock.Attributes |
            Where-Object { $_ -is [System.Management.Automation.CmdletBindingAttribute] } |
            ForEach-Object { $_.ConfirmImpact } | Should -Be 'High'
    }

    It 'looks up the serial number and deletes only the exact match' {
        $Result = Remove-MSGRAutopilotDevice -SerialNumber 'PF3ABC1' -Confirm:$false
        $Result.Status | Should -Be 'Removed'
        $Result.Id | Should -Be 'ap1'
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter {
            $Delete -and $Resource -eq 'deviceManagement/windowsAutopilotDeviceIdentities/ap1'
        }
    }

    It 'deletes by ID for objects piped from Get-MSGRAutopilotDevice, without another lookup' {
        [PSCustomObject]@{ id = 'ap2'; serialNumber = 'PF3ABC12' } | Remove-MSGRAutopilotDevice -Confirm:$false | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter { $Delete -and $Resource -like '*/ap2' }
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 0 -Exactly -ParameterFilter { $Get }
    }

    It 'reads serials from a CSV with the Get-WindowsAutopilotInfo column name' {
        [PSCustomObject]@{ 'Device Serial Number' = 'PF3ABC1' } | Remove-MSGRAutopilotDevice -Confirm:$false | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter { $Delete -and $Resource -like '*/ap1' }
    }

    It 'sends nothing with -WhatIf' {
        Remove-MSGRAutopilotDevice -SerialNumber 'PF3ABC1' -WhatIf
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 0 -Exactly -ParameterFilter { $Delete }
    }

    It 'reports a serial that is not in Autopilot as NotFound' {
        $Result = Remove-MSGRAutopilotDevice -SerialNumber 'NOTHERE' -Confirm:$false -WarningAction SilentlyContinue
        $Result.Status | Should -Be 'NotFound'
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 0 -Exactly -ParameterFilter { $Delete }
    }

    It 'reports a failure with Graph''s reason' {
        Mock -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Delete } -MockWith { throw 'BadRequest: The device is still in use.' }
        $Result = Remove-MSGRAutopilotDevice -Id 'ap1' -Confirm:$false
        $Result.Status | Should -Be 'Failed'
        $Result.Error | Should -BeLike '*still in use*'
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Write-Error -Times 1 -Exactly
    }
}
