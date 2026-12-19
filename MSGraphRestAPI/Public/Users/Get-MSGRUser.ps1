function Get-MSGRUser {
    <#
    .SYNOPSIS
        Gets Entra ID (Azure AD) users. Replacement for Get-MgUser.
    .DESCRIPTION
        Calls GET /users or GET /users/{id} through MSGraphRequest.
        Requires the User.Read.All permission (or Directory.Read.All).
    .PARAMETER UserId
        Object ID or user principal name. Accepts pipeline input by property name (Id, UserPrincipalName).
    .PARAMETER Filter
        Raw OData filter, e.g. "department eq 'IT'" or "accountEnabled eq false".
    .PARAMETER Search
        Text to search for. 'john' searches displayName, mail and userPrincipalName.
        Use 'property:value' to search one property, e.g. 'mail:john'.
    .PARAMETER Property
        Properties to return ($select), e.g. id,displayName,userPrincipalName,accountEnabled.
    .PARAMETER Top
        Return at most this many users.
    .PARAMETER AdvancedQuery
        Sends ConsistencyLevel: eventual with the filter. Needed for filters such as endsWith,
        ne or not. -Search turns this on by itself.
    .PARAMETER APIVersion
        v1.0 (default) or Beta.
    .EXAMPLE
        Get-MSGRUser -UserId jane.doe@contoso.com

        Get a user by user principal name.
    .EXAMPLE
        Get-MSGRUser -Search 'jane' -Property id,displayName,userPrincipalName

        Search users by name, mail or UPN.
    .EXAMPLE
        Get-MSGRUser -Filter "endsWith(mail,'@contoso.com')" -AdvancedQuery

        List users whose mail ends with a domain.
    .EXAMPLE
        Get-MSGRUser -Filter "accountEnabled eq false" -Top 50

        List up to 50 disabled accounts.
    #>
    [CmdletBinding(DefaultParameterSetName = 'List')]
    param(
        [Parameter(Mandatory = $true, Position = 0, ParameterSetName = 'ById', ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('Id', 'UserPrincipalName', 'UPN')]
        [ValidateNotNullOrEmpty()]
        [string]$UserId,

        [Parameter(ParameterSetName = 'List')]
        [string]$Filter,

        [Parameter(ParameterSetName = 'List')]
        [string]$Search,

        [Alias('Select')]
        [string[]]$Property,

        [Parameter(ParameterSetName = 'List')]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$Top,

        [Parameter(ParameterSetName = 'List')]
        [switch]$AdvancedQuery,

        [ValidateSet('v1.0', 'Beta')]
        [string]$APIVersion = 'v1.0'
    )
    process {
        $Query = @{ '$select' = $Property }
        $Request = @{ APIVersion = $APIVersion }

        if ($PSCmdlet.ParameterSetName -eq 'ById') {
            $Request.Resource = 'users/' + [uri]::EscapeDataString($UserId)
        }
        else {
            $Request.Resource = 'users'
            $Query['$filter'] = $Filter
            if ($Search) {
                $Query['$search'] = ConvertTo-MSGRSearchString -Value $Search -DefaultProperty 'displayName', 'mail', 'userPrincipalName'
                $Request.AdvancedQuery = $true
            }
            if ($AdvancedQuery) { $Request.AdvancedQuery = $true }
            if ($PSBoundParameters.ContainsKey('Top')) {
                $Query['$top'] = [math]::Min($Top, 999)
                $Request.First = $Top
            }
        }
        $Request.Query = $Query
        Invoke-MSGRGetRequest @Request
    }
}
