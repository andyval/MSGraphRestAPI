BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'TestHelpers.ps1')
    Import-MSGRTestModule
}

Describe 'Get-MSGRUser' {
    BeforeEach { Set-MSGRTestMocks }

    It 'gets a user by UPN' {
        Get-MSGRUser -UserId 'jane.doe@contoso.com' | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter {
            (ConvertFrom-MSGRTestUri $Resource) -eq 'users/jane.doe@contoso.com' -and $APIVersion -eq 'v1.0'
        }
    }

    It 'encodes the # in a guest UPN' {
        Get-MSGRUser -UserId 'jane_fabrikam.com#EXT#@contoso.onmicrosoft.com' | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Resource -like 'users/*%23EXT%23*' }
    }

    It 'accepts the user ID from the pipeline' {
        [PSCustomObject]@{ UserPrincipalName = 'jane.doe@contoso.com' } | Get-MSGRUser | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { (ConvertFrom-MSGRTestUri $Resource) -eq 'users/jane.doe@contoso.com' }
    }

    It 'searches displayName, mail and UPN for plain text' {
        Get-MSGRUser -Search 'jane doe' | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter {
            $Uri = ConvertFrom-MSGRTestUri $Resource
            $Uri -like 'users?*' -and
            $Uri -like '*$search="displayName:jane doe" OR "mail:jane doe" OR "userPrincipalName:jane doe"*' -and
            $Uri -like '*$count=true*'
        }
    }

    It 'passes a property:value search through' {
        Get-MSGRUser -Search 'mail:jane' | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { (ConvertFrom-MSGRTestUri $Resource) -like '*$search="mail:jane"*' }
    }

    It 'sends -Filter and -Property' {
        Get-MSGRUser -Filter 'accountEnabled eq false' -Property id, displayName | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter {
            $Uri = ConvertFrom-MSGRTestUri $Resource
            $Uri -like '*$filter=accountEnabled eq false*' -and $Uri -like '*$select=id,displayName*'
        }
    }

    It 'limits results with -Top' {
        Set-MSGRTestMocks -Response { 1..10 | ForEach-Object { [PSCustomObject]@{ id = "u$_" } } }
        @(Get-MSGRUser -Top 3).Count | Should -Be 3
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { (ConvertFrom-MSGRTestUri $Resource) -like '*$top=3*' }
    }

    It 'caps the page size at 999' {
        Get-MSGRUser -Top 5000 | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { (ConvertFrom-MSGRTestUri $Resource) -like '*$top=999*' }
    }
}
