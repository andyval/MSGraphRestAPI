function Remove-MSGRUser {
    <#
    .SYNOPSIS
        Deletes Entra ID (Azure AD) users. Replacement for Remove-MgUser.
    .DESCRIPTION
        Calls DELETE /users/{id} through MSGraphRequest.
        Deleted users stay in Entra's deleted users list for 30 days and can be restored there
        (Entra admin center > Users > Deleted users) with their group memberships and licenses.
        After 30 days they are gone for good.
        The user can be given by ID or UPN, or piped in from Get-MSGRUser. Wildcards are not accepted;
        to remove many users, pipe them in from Get-MSGRUser so you can check the list first.
        Asks for confirmation by default. Use -Confirm:$false in scripts, and -WhatIf to preview.
        Returns one result per user: UserId, DisplayName, Status (Removed, NotFound or Failed) and Error.
        Requires User.ReadWrite.All. Deleting an administrator needs a higher role, such as
        Privileged Authentication Administrator.
    .PARAMETER UserId
        Object ID or user principal name. Accepts pipeline input (Id, UserPrincipalName).
    .PARAMETER APIVersion
        v1.0 (default) or Beta.
    .EXAMPLE
        Remove-MSGRUser -UserId jane.doe@contoso.com

        Delete a user, after confirming.
    .EXAMPLE
        Get-MSGRUser -Filter "accountEnabled eq false and department eq 'Former Employees'" | Remove-MSGRUser -WhatIf

        Show which disabled users would be deleted, without deleting them.
    .EXAMPLE
        Get-Content .\leavers.txt | Remove-MSGRUser -Confirm:$false

        Delete the users listed by UPN in a text file, without prompting.
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('Id', 'UserPrincipalName', 'UPN')]
        [ValidateNotNullOrEmpty()]
        [string]$UserId,

        [ValidateSet('v1.0', 'Beta')]
        [string]$APIVersion = 'v1.0'
    )
    begin {
        if (-not (Test-MSGRConnection)) {
            throw 'Not connected to Microsoft Graph. Run Connect-MSGraphRequest first.'
        }
    }
    process {
        $Piped = if ($MyInvocation.ExpectingInput) { $_ } else { $null }
        if ($UserId.Contains('*')) {
            throw 'Wildcards are not allowed here. Pipe users from Get-MSGRUser instead, so you can check the list first.'
        }
        $DisplayName = if ($Piped -and $Piped.PSObject.Properties['displayName']) { $Piped.displayName }
        $Label = if ($DisplayName) { "user $DisplayName ($UserId)" } else { "user $UserId" }
        if (-not $PSCmdlet.ShouldProcess($Label, 'Delete')) { return }

        $Outcome = Invoke-MSGRDeleteRequest -Resource ('users/' + [uri]::EscapeDataString($UserId)) -Label $Label -APIVersion $APIVersion
        [PSCustomObject]@{
            PSTypeName  = 'MSGraphRestAPI.UserRemoval'
            UserId      = $UserId
            DisplayName = $DisplayName
            Status      = $Outcome.Status
            Error       = $Outcome.Error
        }
    }
}
