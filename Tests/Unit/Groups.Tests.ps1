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
