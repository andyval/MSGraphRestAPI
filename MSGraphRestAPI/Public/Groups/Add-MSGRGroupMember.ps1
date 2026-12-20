function Add-MSGRGroupMember {
    <#
    .SYNOPSIS
        Adds users, devices, groups or service principals to an Entra ID group. Replacement for New-MgGroupMember.
    .DESCRIPTION
        Calls POST /groups/{id}/members/$ref through MSGraphRequest, once per member.
        Members are directory object IDs. The easiest way to get them is to pipe in objects from
        Get-MSGRUser, Get-MSGREntraDevice, Get-MSGRGroup or Get-MSGRGroupMember.
        Note that for devices this is the Entra object ID (the 'id' from Get-MSGREntraDevice), not the
        deviceId or the Intune device ID.
        A member that is already in the group is reported as AlreadyMember, not as an error.
        Members cannot be added to dynamic groups or to groups that are synced from on-premises AD;
        Graph rejects those and the result shows the reason.
        Returns one result per member: GroupId, MemberId, Status (Added, AlreadyMember or Failed) and Error.
        Requires the GroupMember.ReadWrite.All permission.
    .PARAMETER GroupId
        Object ID of the group to add members to.
    .PARAMETER MemberId
        Object ID of each member to add. Accepts pipeline input by property name (id), so objects from
        the Get-MSGR* commands can be piped in directly.
    .PARAMETER APIVersion
        v1.0 (default) or Beta.
    .EXAMPLE
        $Group = Get-MSGRGroup -DisplayName 'SG-Intune-Pilot'; Get-MSGRUser -UserId 'jane.doe@contoso.com' | Add-MSGRGroupMember -GroupId $Group.id

        Add a user to a group found by name.
    .EXAMPLE
        Get-MSGREntraDevice -DisplayName 'LAPTOP-*' | Add-MSGRGroupMember -GroupId $Group.id -WhatIf

        Show which devices would be added, without adding them.
    .EXAMPLE
        Import-Csv .\users.csv | ForEach-Object { Get-MSGRUser -UserId $_.UserPrincipalName } | Add-MSGRGroupMember -GroupId $Group.id

        Add every user listed in a CSV of UPNs.
    .EXAMPLE
        Add-MSGRGroupMember -GroupId $Group.id -MemberId '11111111-2222-3333-4444-555555555555', '66666666-7777-8888-9999-000000000000'

        Add members by object ID.
    #>
    [CmdletBinding(SupportsShouldProcess = $true)]
    param(
        [Parameter(Mandatory = $true, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string]$GroupId,

        [Parameter(Mandatory = $true, Position = 1, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('Id', 'ObjectId', 'DirectoryObjectId')]
        [ValidateNotNullOrEmpty()]
        [string[]]$MemberId,

        [ValidateSet('v1.0', 'Beta')]
        [string]$APIVersion = 'v1.0'
    )
    begin {
        if (-not (Test-MSGRConnection)) {
            throw 'Not connected to Microsoft Graph. Run Connect-MSGraphRequest first.'
        }
        $Resource = 'groups/{0}/members/$ref' -f [uri]::EscapeDataString($GroupId)
    }
    process {
        foreach ($Member in $MemberId) {
            if (-not $PSCmdlet.ShouldProcess("group $GroupId", "Add member $Member")) { continue }

            $Body = @{ '@odata.id' = "https://graph.microsoft.com/$APIVersion/directoryObjects/$Member" } | ConvertTo-Json -Compress
            $Status = 'Added'
            $ErrorText = $null
            try {
                $null = Invoke-MSGraphOperation -Post -Resource $Resource -Body $Body -APIVersion $APIVersion -ErrorAction Stop
            }
            catch {
                $ErrorText = $_.Exception.Message
                if ($ErrorText -match 'already exist') {
                    $Status = 'AlreadyMember'
                    $ErrorText = $null
                }
                else {
                    $Status = 'Failed'
                    Write-Error -Message "Could not add $Member to group ${GroupId}: $ErrorText"
                }
            }
            [PSCustomObject]@{
                PSTypeName = 'MSGraphRestAPI.GroupMemberChange'
                GroupId    = $GroupId
                MemberId   = $Member
                Status     = $Status
                Error      = $ErrorText
            }
        }
    }
}
