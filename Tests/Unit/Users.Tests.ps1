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

Describe 'New-MSGRUser' {
    BeforeEach {
        Set-MSGRTestMocks
        Mock -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Post } -MockWith {
            $Sent = $Body | ConvertFrom-Json
            [PSCustomObject]@{ id = 'new-id'; userPrincipalName = $Sent.userPrincipalName; displayName = $Sent.displayName }
        }
        Mock -ModuleName MSGraphRestAPI -CommandName Write-Error -MockWith { }
    }

    It 'creates a user with a generated password that must be changed' {
        $User = New-MSGRUser -DisplayName 'Jane Doe' -UserPrincipalName 'jane.doe@contoso.com' -UsageLocation 'us'
        $User.id | Should -Be 'new-id'
        $User.InitialPassword.Length | Should -Be 16
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter {
            $Sent = $Body | ConvertFrom-Json
            $Post -and $Resource -eq 'users' -and $Sent.mailNickname -eq 'jane.doe' -and $Sent.accountEnabled -eq $true -and
            $Sent.usageLocation -eq 'US' -and $Sent.passwordProfile.forceChangePasswordNextSignIn -eq $true -and
            $Sent.passwordProfile.password -eq $User.InitialPassword
        }
    }

    It 'generates passwords with upper, lower, digit and symbol characters' {
        foreach ($i in 1..20) {
            $Password = InModuleScope MSGraphRestAPI { New-MSGRPassword }
            $Password | Should -MatchExactly '[A-Z]'
            $Password | Should -MatchExactly '[a-z]'
            $Password | Should -Match '[0-9]'
            $Password | Should -Match '[^A-Za-z0-9]'
        }
    }

    It 'uses a given password and does not return it' {
        $Secure = ConvertTo-SecureString 'Contoso-Pa55word!' -AsPlainText -Force
        $User = New-MSGRUser -DisplayName 'Jane Doe' -UserPrincipalName 'jane.doe@contoso.com' -Password $Secure
        $User.PSObject.Properties['InitialPassword'] | Should -BeNullOrEmpty
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter {
            ($Body | ConvertFrom-Json).passwordProfile.password -eq 'Contoso-Pa55word!'
        }
    }

    It 'creates users from CSV rows, leaving out empty cells and making a nickname for each' {
        $Rows = "DisplayName,UserPrincipalName,JobTitle`nAlex Wilber,alex.wilber@contoso.com,Engineer`nMegan Bowen,megan.bowen@contoso.com," | ConvertFrom-Csv
        $Users = @($Rows | New-MSGRUser)
        $Users.Count | Should -Be 2
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter {
            $Sent = $Body | ConvertFrom-Json
            $Sent.mailNickname -eq 'megan.bowen' -and -not $Sent.PSObject.Properties['jobTitle']
        }
    }

    It 'generates a different password for each user' {
        $Users = @('a', 'b') | ForEach-Object { New-MSGRUser -DisplayName $_ -UserPrincipalName "$_@contoso.com" }
        $Users[0].InitialPassword | Should -Not -Be $Users[1].InitialPassword
    }

    It 'passes extra properties through' {
        New-MSGRUser -DisplayName 'Jane' -UserPrincipalName 'jane@contoso.com' -AdditionalProperties @{ employeeType = 'Contractor' } | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { ($Body | ConvertFrom-Json).employeeType -eq 'Contractor' }
    }

    It 'sends nothing with -WhatIf' {
        New-MSGRUser -DisplayName 'Jane' -UserPrincipalName 'jane@contoso.com' -WhatIf
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 0 -Exactly -ParameterFilter { $Post }
    }

    It 'writes an error and carries on when a user cannot be created' {
        Mock -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Post } -MockWith { throw 'BadRequest: Another object with the same value for property userPrincipalName already exists.' }
        $Users = @('a', 'b') | ForEach-Object { [PSCustomObject]@{ DisplayName = $_; UserPrincipalName = "$_@contoso.com" } } | New-MSGRUser
        $Users | Should -BeNullOrEmpty
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Write-Error -Times 2 -Exactly
    }

    It 'rejects a UPN without a domain' {
        { New-MSGRUser -DisplayName 'Jane' -UserPrincipalName 'jane' } | Should -Throw
    }
}

Describe 'Set-MSGRUser' {
    BeforeEach {
        Set-MSGRTestMocks
        Mock -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Patch -or $Post } -MockWith { }
        Mock -ModuleName MSGraphRestAPI -CommandName Write-Error -MockWith { }
    }

    It 'sends only the properties given' {
        $Result = Set-MSGRUser -UserId 'jane.doe@contoso.com' -JobTitle 'Engineer' -Department 'IT'
        $Result.Status | Should -Be 'Updated'
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter {
            $Sent = $Body | ConvertFrom-Json
            $Patch -and (ConvertFrom-MSGRTestUri $Resource) -eq 'users/jane.doe@contoso.com' -and
            $Sent.jobTitle -eq 'Engineer' -and $Sent.department -eq 'IT' -and @($Sent.PSObject.Properties).Count -eq 2
        }
    }

    It 'disables the account and revokes sessions' {
        $Result = Set-MSGRUser -UserId 'jane.doe@contoso.com' -AccountEnabled $false -RevokeSessions
        $Result.SessionsRevoked | Should -BeTrue
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter { $Patch -and ($Body | ConvertFrom-Json).accountEnabled -eq $false }
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter { $Post -and $Resource -like '*/revokeSignInSessions' }
    }

    It 'only revokes sessions when nothing else is given' {
        Set-MSGRUser -UserId 'jane.doe@contoso.com' -RevokeSessions | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 0 -Exactly -ParameterFilter { $Patch }
    }

    It 'resets the password' {
        Set-MSGRUser -UserId 'jane.doe@contoso.com' -Password (ConvertTo-SecureString 'Contoso-Pa55word!' -AsPlainText -Force) | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter {
            $Sent = ($Body | ConvertFrom-Json).passwordProfile
            $Sent.password -eq 'Contoso-Pa55word!' -and $Sent.forceChangePasswordNextSignIn -eq $true
        }
    }

    It 'clears a property given as $null' {
        Set-MSGRUser -UserId 'jane.doe@contoso.com' -AdditionalProperties @{ mobilePhone = $null } | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Body -eq '{"mobilePhone":null}' }
    }

    It 'takes only the identity from piped users' {
        [PSCustomObject]@{ id = 'u1'; userPrincipalName = 'jane.doe@contoso.com'; jobTitle = $null } | Set-MSGRUser -Department 'IT' | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter { $Patch -and $Body -eq '{"department":"IT"}' }
    }

    It 'refuses a call with nothing to change' {
        { Set-MSGRUser -UserId 'jane.doe@contoso.com' } | Should -Throw '*Nothing to change*'
    }

    It 'sends nothing with -WhatIf' {
        Set-MSGRUser -UserId 'jane.doe@contoso.com' -JobTitle 'X' -RevokeSessions -WhatIf
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 0 -Exactly -ParameterFilter { $Patch -or $Post }
    }

    It 'reports a failure with Graph''s reason' {
        Mock -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Patch } -MockWith { throw 'Authorization_RequestDenied: Insufficient privileges to complete the operation.' }
        $Result = Set-MSGRUser -UserId 'admin@contoso.com' -JobTitle 'X'
        $Result.Status | Should -Be 'Failed'
        $Result.Error | Should -BeLike '*Insufficient privileges*'
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Write-Error -Times 1 -Exactly
    }
}

Describe 'Remove-MSGRUser' {
    BeforeEach {
        Set-MSGRTestMocks
        Mock -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Delete } -MockWith { }
        Mock -ModuleName MSGraphRestAPI -CommandName Write-Error -MockWith { }
    }

    It 'asks for confirmation by default' {
        (Get-Command Remove-MSGRUser).ScriptBlock.Attributes |
            Where-Object { $_ -is [System.Management.Automation.CmdletBindingAttribute] } |
            ForEach-Object { $_.ConfirmImpact } | Should -Be 'High'
    }

    It 'deletes a user by UPN' {
        $Result = Remove-MSGRUser -UserId 'jane.doe@contoso.com' -Confirm:$false
        $Result.Status | Should -Be 'Removed'
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter {
            $Delete -and (ConvertFrom-MSGRTestUri $Resource) -eq 'users/jane.doe@contoso.com'
        }
    }

    It 'deletes users piped from Get-MSGRUser and from a text list' {
        [PSCustomObject]@{ id = 'u1'; userPrincipalName = 'a@contoso.com'; displayName = 'A' } | Remove-MSGRUser -Confirm:$false | Out-Null
        'b@contoso.com' | Remove-MSGRUser -Confirm:$false | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 2 -Exactly -ParameterFilter { $Delete }
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 0 -Exactly -ParameterFilter { $Get }
    }

    It 'refuses wildcards' {
        { Remove-MSGRUser -UserId 'jane*' -Confirm:$false } | Should -Throw '*Wildcards*'
    }

    It 'sends nothing with -WhatIf' {
        Remove-MSGRUser -UserId 'jane.doe@contoso.com' -WhatIf
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 0 -Exactly -ParameterFilter { $Delete }
    }

    It 'treats a user that is already gone as NotFound, without an error' {
        Mock -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Delete } -MockWith { throw "Request_ResourceNotFound: Resource 'x' does not exist." }
        (Remove-MSGRUser -UserId 'gone@contoso.com' -Confirm:$false).Status | Should -Be 'NotFound'
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Write-Error -Times 0 -Exactly
    }

    It 'reports a failure with Graph''s reason' {
        Mock -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Delete } -MockWith { throw 'Authorization_RequestDenied: Insufficient privileges to complete the operation.' }
        $Result = Remove-MSGRUser -UserId 'admin@contoso.com' -Confirm:$false
        $Result.Status | Should -Be 'Failed'
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Write-Error -Times 1 -Exactly
    }
}
