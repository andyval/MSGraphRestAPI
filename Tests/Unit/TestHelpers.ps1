# Shared setup for the mocked unit tests. Dot-source inside BeforeAll.
# Nothing here signs in or calls Microsoft Graph.

$script:ModuleManifest = Join-Path -Path $PSScriptRoot -ChildPath '../../MSGraphRestAPI/MSGraphRestAPI.psd1'

function Import-MSGRTestModule {
    Get-Module -Name MSGraphRestAPI | Remove-Module -Force
    Import-Module -Name $script:ModuleManifest -Force -ErrorAction Stop
}

# Mocks every MSGraphRequest call the module makes, so tests run offline.
# -Response is what the fake Invoke-MSGraphOperation returns for GET requests.
function Set-MSGRTestMocks {
    param([scriptblock]$Response = { @([PSCustomObject]@{ id = 'id-1' }) })
    Mock -ModuleName MSGraphRestAPI -CommandName Test-MSGRConnection -MockWith { $true }
    Mock -ModuleName MSGraphRestAPI -CommandName Add-AuthenticationHeaderItem -MockWith { }
    Mock -ModuleName MSGraphRestAPI -CommandName Remove-AuthenticationHeaderItem -MockWith { }
    Mock -ModuleName MSGraphRestAPI -CommandName Start-Sleep -MockWith { }
    Mock -ModuleName MSGraphRestAPI -CommandName Write-Progress -MockWith { }
    Mock -ModuleName MSGraphRestAPI -CommandName Invoke-MSGraphOperation -ParameterFilter { $Get } -MockWith $Response
}

# The request path as a readable string, e.g. users?$filter=displayName eq 'Jane'
function ConvertFrom-MSGRTestUri([string]$Resource) {
    return [uri]::UnescapeDataString($Resource)
}

# What Graph returns for an empty collection; MSGraphRequest passes it through as a result.
function New-MSGRTestEmptyResponse {
    [PSCustomObject]@{ '@odata.context' = 'https://graph.microsoft.com/v1.0/$metadata#x'; value = @() }
}
