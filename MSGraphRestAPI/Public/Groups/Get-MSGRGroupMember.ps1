function Get-MSGRGroupMember {
    <#
    .SYNOPSIS
        Gets the members of an Entra ID group. Replacement for Get-MgGroupMember.
    .DESCRIPTION
        Calls GET /groups/{id}/members (or /transitiveMembers with -Transitive).
        Each result gets a MemberType property (user, device, group, servicePrincipal...).
        Requires GroupMember.ReadBasic.All (least privileged) or GroupMember.Read.All, plus User/Device read permissions to see member details.
    .PARAMETER GroupId
        Object ID of the group. Accepts pipeline input from Get-MSGRGroup.
    .PARAMETER Transitive
        Include members of nested groups.
    .PARAMETER MemberType
        Only return members of this type.
    .PARAMETER Property
        Properties to return ($select).
    .PARAMETER Top
        Return at most this many members.
    .PARAMETER APIVersion
        v1.0 (default) or Beta.
    .EXAMPLE
        Get-MSGRGroup -DisplayName 'SG-Intune-Pilot' | Get-MSGRGroupMember -MemberType device

        List only the devices in a group found by name.
    .EXAMPLE
        Get-MSGRGroupMember -GroupId 00000000-0000-0000-0000-000000000000 -Transitive

        List all members, including members of nested groups.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$GroupId,

        [switch]$Transitive,

        [ValidateSet('user', 'device', 'group', 'servicePrincipal', 'orgContact')]
        [string]$MemberType,

        [Alias('Select')]
        [string[]]$Property,

        [ValidateRange(1, [int]::MaxValue)]
        [int]$Top,

        [ValidateSet('v1.0', 'Beta')]
        [string]$APIVersion = 'v1.0'
    )
    process {
        $Relationship = if ($Transitive) { 'transitiveMembers' } else { 'members' }
        $Resource = 'groups/{0}/{1}' -f [uri]::EscapeDataString($GroupId), $Relationship
        # Casting to a type (e.g. /members/microsoft.graph.device) lets Graph do the type filtering.
        if ($MemberType) { $Resource = "$Resource/microsoft.graph.$MemberType" }

        $Query = @{ '$select' = $Property }
        $Request = @{ Resource = $Resource; APIVersion = $APIVersion }
        if ($MemberType) { $Request.AdvancedQuery = $true }
        if ($PSBoundParameters.ContainsKey('Top')) {
            $Query['$top'] = [math]::Min($Top, 999)
            $Request.First = $Top
        }
        $Request.Query = $Query

        foreach ($Member in (Invoke-MSGRGetRequest @Request)) {
            $Type = if ($Member.'@odata.type') { $Member.'@odata.type' -replace '^#microsoft\.graph\.', '' } elseif ($MemberType) { $MemberType } else { $null }
            $Member | Add-Member -NotePropertyName 'MemberType' -NotePropertyValue $Type -Force -PassThru
        }
    }
}
