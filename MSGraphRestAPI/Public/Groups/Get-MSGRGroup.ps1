function Get-MSGRGroup {
    <#
    .SYNOPSIS
        Gets Entra ID (Azure AD) groups, by ID or by name. Replacement for Get-MgGroup.
    .DESCRIPTION
        Calls GET /groups or GET /groups/{id} through MSGraphRequest.
        Requires Group.ReadBasic.All, GroupMember.Read.All or Group.Read.All.
    .PARAMETER GroupId
        Object ID of the group. Accepts pipeline input by property name (Id).
    .PARAMETER DisplayName
        Exact group name, or a name ending in '*' to match the start of the name ('Intune-*').
    .PARAMETER Search
        Finds groups whose name contains these words, e.g. 'autopilot'. Use 'property:value' to search
        another property, e.g. 'description:pilot'.
    .PARAMETER Filter
        Raw OData filter, e.g. "securityEnabled eq true".
    .PARAMETER Property
        Properties to return ($select).
    .PARAMETER Top
        Return at most this many groups.
    .PARAMETER AdvancedQuery
        Sends ConsistencyLevel: eventual with the filter (for endsWith, ne, not and similar).
    .PARAMETER APIVersion
        v1.0 (default) or Beta.
    .EXAMPLE
        Get-MSGRGroup -DisplayName 'SG-Intune-Pilot'

        Get a group by its exact name.
    .EXAMPLE
        Get-MSGRGroup -DisplayName 'SG-Intune-*' -Property id,displayName,membershipRule

        List groups whose names start with a prefix.
    .EXAMPLE
        Get-MSGRGroup -Search 'autopilot'

        Find groups whose names contain a word.
    .EXAMPLE
        Get-MSGRGroup -DisplayName 'SG-Intune-Pilot' | Get-MSGRGroupMember

        List the members of a group found by name.
    #>
    [CmdletBinding(DefaultParameterSetName = 'List')]
    param(
        [Parameter(Mandatory = $true, ParameterSetName = 'ById', ValueFromPipelineByPropertyName = $true)]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$GroupId,

        [Parameter(Position = 0, ParameterSetName = 'List')]
        [Alias('Name')]
        [string]$DisplayName,

        [Parameter(ParameterSetName = 'List')]
        [string]$Search,

        [Parameter(ParameterSetName = 'List')]
        [string]$Filter,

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
            $Request.Resource = 'groups/' + [uri]::EscapeDataString($GroupId)
        }
        else {
            $Request.Resource = 'groups'
            $NameClause = if ($DisplayName) { ConvertTo-MSGRNameFilter -Property 'displayName' -Value $DisplayName }
            $Query['$filter'] = Join-MSGRFilter -Clause @($NameClause, $Filter)
            if ($Search) {
                $Query['$search'] = ConvertTo-MSGRSearchString -Value $Search -DefaultProperty 'displayName'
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
