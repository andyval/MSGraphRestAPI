BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'TestHelpers.ps1')
    Import-MSGRTestModule
}

Describe 'Get-MSGRGroup' {
    BeforeEach { Set-MSGRTestMocks }

    It 'finds a group by exact name' {
        Get-MSGRGroup -DisplayName 'SG-Intune-Pilot' | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter {
            (ConvertFrom-MSGRTestUri $Resource) -eq "groups?`$filter=displayName eq 'SG-Intune-Pilot'"
        }
    }

    It 'escapes single quotes in names' {
        Get-MSGRGroup -DisplayName "O'Brien Team" | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter {
            (ConvertFrom-MSGRTestUri $Resource) -eq "groups?`$filter=displayName eq 'O''Brien Team'"
        }
    }

    It 'turns a trailing * into startswith' {
        Get-MSGRGroup -DisplayName 'Autopilot*' | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter {
            (ConvertFrom-MSGRTestUri $Resource) -eq "groups?`$filter=startswith(displayName,'Autopilot')"
        }
    }

    It 'rejects a leading wildcard with a hint to use -Search' {
        { Get-MSGRGroup -DisplayName '*pilot' } | Should -Throw '*-Search*'
    }

    It 'searches group names' {
        Get-MSGRGroup -Search 'Autopil' | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter {
            (ConvertFrom-MSGRTestUri $Resource) -like 'groups?*$search="displayName:Autopil"*'
        }
    }

    It 'combines -DisplayName and -Filter with and' {
        Get-MSGRGroup -DisplayName 'Autopilot*' -Filter 'securityEnabled eq true' | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter {
            (ConvertFrom-MSGRTestUri $Resource) -like "*`$filter=(startswith(displayName,'Autopilot')) and (securityEnabled eq true)*"
        }
    }

    It 'gets a group by ID' {
        Get-MSGRGroup -GroupId '00000000-0000-0000-0000-000000000001' | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Resource -eq 'groups/00000000-0000-0000-0000-000000000001' }
    }
}

Describe 'Get-MSGRGroupMember' {
    BeforeEach {
        Set-MSGRTestMocks -Response {
            [PSCustomObject]@{ id = 'm1'; '@odata.type' = '#microsoft.graph.user' }
            [PSCustomObject]@{ id = 'm2'; '@odata.type' = '#microsoft.graph.device' }
        }
    }

    It 'lists direct members' {
        Get-MSGRGroupMember -GroupId 'g1' | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Resource -eq 'groups/g1/members' }
    }

    It 'lists nested members with -Transitive' {
        Get-MSGRGroupMember -GroupId 'g1' -Transitive | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Resource -eq 'groups/g1/transitiveMembers' }
    }

    It 'adds a MemberType property' {
        (Get-MSGRGroupMember -GroupId 'g1').MemberType | Should -Be @('user', 'device')
    }

    It 'filters by type on the server with -MemberType' {
        Get-MSGRGroupMember -GroupId 'g1' -MemberType device | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Resource -like 'groups/g1/members/microsoft.graph.device*' }
    }

    It 'takes groups from Get-MSGRGroup on the pipeline' {
        @([PSCustomObject]@{ id = 'g1' }, [PSCustomObject]@{ id = 'g2' }) | Get-MSGRGroupMember | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter { $Resource -eq 'groups/g1/members' }
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter { $Resource -eq 'groups/g2/members' }
    }
}

Describe 'Add-MSGRGroupMember' {
    BeforeEach {
        Set-MSGRTestMocks
        Mock -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Post } -MockWith { }
    }

    It 'posts a directory object reference to members/$ref' {
        $Result = Add-MSGRGroupMember -GroupId 'g1' -MemberId 'u1'
        $Result.Status | Should -Be 'Added'
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter {
            $Post -and $Resource -eq 'groups/g1/members/$ref' -and
            ($Body | ConvertFrom-Json).'@odata.id' -eq 'https://graph.microsoft.com/v1.0/directoryObjects/u1'
        }
    }

    It 'adds every object piped in from a Get-MSGR command' {
        @([PSCustomObject]@{ id = 'u1'; userPrincipalName = 'jane.doe@contoso.com' }, [PSCustomObject]@{ id = 'd1'; displayName = 'LAPTOP-1' }) |
            Add-MSGRGroupMember -GroupId 'g1' | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 2 -Exactly -ParameterFilter { $Post }
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter { $Post -and $Body -like '*directoryObjects/d1*' }
    }

    It 'accepts several IDs at once' {
        (Add-MSGRGroupMember -GroupId 'g1' -MemberId 'u1', 'u2').MemberId | Should -Be @('u1', 'u2')
    }

    It 'sends nothing with -WhatIf' {
        Add-MSGRGroupMember -GroupId 'g1' -MemberId 'u1' -WhatIf
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 0 -Exactly -ParameterFilter { $Post }
    }

    It 'reports an existing member as AlreadyMember, not an error' {
        Mock -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Post } -MockWith {
            throw "Request_BadRequest: One or more added object references already exist for the following modified properties: 'members'."
        }
        Mock -ModuleName MSGraphRestAPI -CommandName Write-Error -MockWith { }
        $Result = Add-MSGRGroupMember -GroupId 'g1' -MemberId 'u1'
        $Result.Status | Should -Be 'AlreadyMember'
        $Result.Error | Should -BeNullOrEmpty
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Write-Error -Times 0 -Exactly
    }

    It 'reports other failures and carries on with the next member' {
        Mock -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Post -and $Body -like '*u1*' } -MockWith {
            throw 'Request_BadRequest: Insufficient privileges to complete the operation.'
        }
        Mock -ModuleName MSGraphRestAPI -CommandName Write-Error -MockWith { }
        $Result = Add-MSGRGroupMember -GroupId 'g1' -MemberId 'u1', 'u2'
        $Result[0].Status | Should -Be 'Failed'
        $Result[0].Error | Should -BeLike '*Insufficient privileges*'
        $Result[1].Status | Should -Be 'Added'
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Write-Error -Times 1 -Exactly
    }
}

Describe 'Remove-MSGRGroupMember' {
    BeforeEach {
        Set-MSGRTestMocks
        Mock -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Delete } -MockWith { }
        Mock -ModuleName MSGraphRestAPI -CommandName Write-Error -MockWith { }
    }

    It 'deletes the membership reference' {
        $Result = Remove-MSGRGroupMember -GroupId 'g1' -MemberId 'u1' -Confirm:$false
        $Result.Status | Should -Be 'Removed'
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 1 -Exactly -ParameterFilter { $Delete -and $Resource -eq 'groups/g1/members/u1/$ref' }
    }

    It 'removes every member piped in from Get-MSGRGroupMember' {
        @([PSCustomObject]@{ id = 'd1'; MemberType = 'device' }, [PSCustomObject]@{ id = 'd2'; MemberType = 'device' }) |
            Remove-MSGRGroupMember -GroupId 'g1' -Confirm:$false | Out-Null
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 2 -Exactly -ParameterFilter { $Delete }
    }

    It 'sends nothing with -WhatIf' {
        Remove-MSGRGroupMember -GroupId 'g1' -MemberId 'u1' -WhatIf
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -Times 0 -Exactly -ParameterFilter { $Delete }
    }

    It 'reports a member that is not in the group as NotMember, not an error' {
        Mock -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Delete } -MockWith {
            throw "Request_ResourceNotFound: Resource 'u1' does not exist or one of its queried reference-property objects are not present."
        }
        $Result = Remove-MSGRGroupMember -GroupId 'g1' -MemberId 'u1' -Confirm:$false
        $Result.Status | Should -Be 'NotMember'
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Write-Error -Times 0 -Exactly
    }

    It 'reports other failures and carries on with the next member' {
        Mock -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Delete -and $Resource -like '*/u1/*' } -MockWith {
            throw 'Authorization_RequestDenied: Insufficient privileges to complete the operation.'
        }
        $Result = Remove-MSGRGroupMember -GroupId 'g1' -MemberId 'u1', 'u2' -Confirm:$false
        $Result[0].Status | Should -Be 'Failed'
        $Result[1].Status | Should -Be 'Removed'
        Should -Invoke -ModuleName MSGraphRestAPI -CommandName Write-Error -Times 1 -Exactly
    }
}
