BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'TestHelpers.ps1')
    Import-MSGRTestModule
}

Describe 'Shared request behaviour' {
    It 'throws a clear error when not connected' {
        Mock -ModuleName MSGraphRestAPI -CommandName Test-MSGRConnection -MockWith { $false }
        Mock -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -MockWith { }
        { Get-MSGRUser -UserId 'jane.doe@contoso.com' } | Should -Throw '*Connect-MSGraphRequest*'
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 0 -Exactly
    }

    It 'returns nothing when Graph returns an empty collection (0.3.1 fix)' {
        Set-MSGRTestMocks -Response { New-MSGRTestEmptyResponse }
        @(Get-MSGRUser -Filter "department eq 'Nobody'").Count | Should -Be 0
        @(Get-MSGRAutopilotImportStatus).Count | Should -Be 0
        @(Get-MSGRGroupMember -GroupId 'g1').Count | Should -Be 0
    }

    It 'still returns a single object from a by-ID lookup' {
        Set-MSGRTestMocks -Response { [PSCustomObject]@{ '@odata.context' = 'ctx'; id = 'u1'; displayName = 'Jane Doe' } }
        (Get-MSGRUser -UserId 'u1').displayName | Should -Be 'Jane Doe'
    }

    It 'adds and then removes the ConsistencyLevel header for advanced queries' {
        Set-MSGRTestMocks
        Get-MSGRUser -Search 'jane' | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Add-AuthenticationHeaderItem -Times 1 -Exactly -ParameterFilter { $Name -eq 'ConsistencyLevel' -and $Value -eq 'eventual' }
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Remove-AuthenticationHeaderItem -Times 1 -Exactly -ParameterFilter { $Name -eq 'ConsistencyLevel' }
    }

    It 'does not add the ConsistencyLevel header for simple lookups' {
        Set-MSGRTestMocks
        Get-MSGRUser -UserId 'jane.doe@contoso.com' | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Add-AuthenticationHeaderItem -Times 0 -Exactly
    }

    It 'passes -APIVersion Beta through' {
        Set-MSGRTestMocks
        Get-MSGRUser -UserId 'u1' -APIVersion Beta | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter { $APIVersion -eq 'Beta' }
    }
}
