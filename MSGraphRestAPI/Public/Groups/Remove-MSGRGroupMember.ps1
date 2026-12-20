function Remove-MSGRGroupMember {
    <#
    .SYNOPSIS
        Removes users, devices, groups or service principals from an Entra ID group. Replacement for Remove-MgGroupMemberByRef.
    .DESCRIPTION
        Calls DELETE /groups/{id}/members/{memberId}/$ref through MSGraphRequest, once per member.
        This only removes the membership; the user, device or group itself is not deleted.
        Members are directory object IDs. The easiest way to get them is to pipe in objects from
        Get-MSGRGroupMember, Get-MSGRUser or Get-MSGREntraDevice. For devices this is the Entra object
        ID (the 'id' from Get-MSGREntraDevice), not the deviceId or the Intune device ID.
        A member that is not in the group is reported as NotMember, not as an error.
        Members cannot be removed from dynamic groups or from groups synced from on-premises AD;
        Graph rejects those and the result shows the reason.
        Returns one result per member: GroupId, MemberId, Status (Removed, NotMember or Failed) and Error.
        Supports -WhatIf and -Confirm. Requires the GroupMember.ReadWrite.All permission.
    .PARAMETER GroupId
        Object ID of the group to remove members from.
    .PARAMETER MemberId
        Object ID of each member to remove. Accepts pipeline input by property name (id), so objects from
        the Get-MSGR* commands can be piped in directly.
    .PARAMETER APIVersion
        v1.0 (default) or Beta.
    .EXAMPLE
        $Group = Get-MSGRGroup -DisplayName 'SG-Intune-Pilot'; Get-MSGRUser -UserId 'jane.doe@contoso.com' | Remove-MSGRGroupMember -GroupId $Group.id

        Remove a user from a group found by name.
    .EXAMPLE
        Get-MSGRGroupMember -GroupId $Group.id -MemberType device | Remove-MSGRGroupMember -GroupId $Group.id -WhatIf

        Show which devices would be removed from a group, without removing them.
    .EXAMPLE
        Get-MSGREntraDevice -DisplayName 'LAPTOP-12345' | Remove-MSGRGroupMember -GroupId $Group.id -Confirm

        Remove a device, asking for confirmation first.
    .EXAMPLE
        Remove-MSGRGroupMember -GroupId $Group.id -MemberId '11111111-2222-3333-4444-555555555555'

        Remove a member by object ID.
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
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
    }
    process {
        foreach ($Member in $MemberId) {
            if (-not $PSCmdlet.ShouldProcess("group $GroupId", "Remove member $Member")) { continue }

            $Resource = 'groups/{0}/members/{1}/$ref' -f [uri]::EscapeDataString($GroupId), [uri]::EscapeDataString($Member)
            $Status = 'Removed'
            $ErrorText = $null
            try {
                $null = Invoke-MSGraphOperation -Delete -Resource $Resource -APIVersion $APIVersion -ErrorAction Stop
            }
            catch {
                $ErrorText = $_.Exception.Message
                if ($ErrorText -match 'does not exist|not present|Request_ResourceNotFound') {
                    $Status = 'NotMember'
                    $ErrorText = $null
                }
                else {
                    $Status = 'Failed'
                    Write-Error -Message "Could not remove $Member from group ${GroupId}: $ErrorText"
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
