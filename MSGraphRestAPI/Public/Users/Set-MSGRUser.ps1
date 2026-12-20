function Set-MSGRUser {
    <#
    .SYNOPSIS
        Updates Entra ID (Azure AD) users: properties, enabled state, password, and sign-in sessions. Replacement for Update-MgUser.
    .DESCRIPTION
        Calls PATCH /users/{id} through MSGraphRequest with only the properties you give.
        -RevokeSessions also calls POST /users/{id}/revokeSignInSessions, which signs the user out of
        every app and device. Together with -AccountEnabled $false this covers the usual first offboarding steps.
        To clear a property, pass it in -AdditionalProperties with $null, e.g. @{ jobTitle = $null }.
        The user can be given by ID or UPN, or piped in from Get-MSGRUser. Only the user's identity is read
        from piped objects; the changes always come from the parameters.
        Returns one result per user: UserId, Status (Updated, NotFound or Failed), Changed (the properties
        sent), SessionsRevoked and Error.
        Requires User.ReadUpdate.All (least privileged) or User.ReadWrite.All. Resetting a password also needs
        User-PasswordProfile.ReadWrite.All, and -RevokeSessions needs User.RevokeSessions.All.
        Changing an administrator's account needs a higher role, such as Privileged Authentication Administrator.
    .PARAMETER UserId
        Object ID or user principal name. Accepts pipeline input (Id, UserPrincipalName).
    .PARAMETER DisplayName
        New display name.
    .PARAMETER NewUserPrincipalName
        New sign-in name (renames the account).
    .PARAMETER GivenName
        First name.
    .PARAMETER Surname
        Last name.
    .PARAMETER JobTitle
        Job title.
    .PARAMETER Department
        Department.
    .PARAMETER CompanyName
        Company name.
    .PARAMETER OfficeLocation
        Office location.
    .PARAMETER EmployeeId
        Employee ID.
    .PARAMETER MobilePhone
        Mobile phone number.
    .PARAMETER UsageLocation
        Two-letter country code (ISO 3166), e.g. US.
    .PARAMETER AccountEnabled
        $false blocks sign-in, $true allows it again.
    .PARAMETER Password
        New password as a SecureString. The user must change it at next sign-in unless
        -ForceChangePasswordNextSignIn $false is given.
    .PARAMETER ForceChangePasswordNextSignIn
        Used with -Password. Default $true.
    .PARAMETER RevokeSessions
        Signs the user out everywhere by invalidating refresh tokens and session cookies.
    .PARAMETER AdditionalProperties
        Any other user properties as a hashtable, using Graph's names. $null clears a value.
    .PARAMETER APIVersion
        v1.0 (default) or Beta.
    .EXAMPLE
        Set-MSGRUser -UserId jane.doe@contoso.com -JobTitle 'Senior Engineer' -Department 'IT'

        Change a user's job title and department.
    .EXAMPLE
        Set-MSGRUser -UserId jane.doe@contoso.com -AccountEnabled $false -RevokeSessions

        Offboard a user: block sign-in and sign them out everywhere.
    .EXAMPLE
        Get-MSGRUser -Filter "department eq 'Sales'" | Set-MSGRUser -UsageLocation US -WhatIf

        Show which users would get a usage location, without changing them.
    .EXAMPLE
        Set-MSGRUser -UserId jane.doe@contoso.com -Password (Read-Host -AsSecureString 'New password')

        Reset a password; the user changes it at next sign-in.
    .EXAMPLE
        Set-MSGRUser -UserId jane.doe@contoso.com -AdditionalProperties @{ mobilePhone = $null }

        Clear a property.
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    param(
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('Id', 'UserPrincipalName', 'UPN')]
        [ValidateNotNullOrEmpty()]
        [string]$UserId,

        [ValidateNotNullOrEmpty()]
        [string]$DisplayName,

        [ValidatePattern('^[^@\s]+@[^@\s]+\.[^@\s]+$')]
        [string]$NewUserPrincipalName,

        [string]$GivenName,
        [string]$Surname,
        [string]$JobTitle,
        [string]$Department,
        [string]$CompanyName,
        [string]$OfficeLocation,
        [string]$EmployeeId,
        [string]$MobilePhone,

        [ValidatePattern('^[A-Za-z]{2}$')]
        [string]$UsageLocation,

        [bool]$AccountEnabled,

        [System.Security.SecureString]$Password,

        [bool]$ForceChangePasswordNextSignIn = $true,

        [switch]$RevokeSessions,

        [hashtable]$AdditionalProperties,

        [ValidateSet('v1.0', 'Beta')]
        [string]$APIVersion = 'v1.0'
    )
    begin {
        if (-not (Test-MSGRConnection)) {
            throw 'Not connected to Microsoft Graph. Run Connect-MSGraphRequest first.'
        }
        $Map = [ordered]@{
            DisplayName = 'displayName'; NewUserPrincipalName = 'userPrincipalName'; GivenName = 'givenName'
            Surname = 'surname'; JobTitle = 'jobTitle'; Department = 'department'; CompanyName = 'companyName'
            OfficeLocation = 'officeLocation'; EmployeeId = 'employeeId'; MobilePhone = 'mobilePhone'
            UsageLocation = 'usageLocation'; AccountEnabled = 'accountEnabled'
        }
        $Body = [ordered]@{}
        foreach ($Name in $Map.Keys) {
            if ($PSBoundParameters.ContainsKey($Name)) {
                $Value = $PSBoundParameters[$Name]
                if ($Name -eq 'UsageLocation') { $Value = $Value.ToUpperInvariant() }
                $Body[$Map[$Name]] = $Value
            }
        }
        if ($Password) {
            $Body['passwordProfile'] = @{
                password                      = ConvertFrom-MSGRSecureString -SecureString $Password
                forceChangePasswordNextSignIn = $ForceChangePasswordNextSignIn
            }
        }
        if ($AdditionalProperties) {
            foreach ($Key in $AdditionalProperties.Keys) { $Body[$Key] = $AdditionalProperties[$Key] }
        }
        if ($Body.Count -eq 0 -and -not $RevokeSessions) {
            throw 'Nothing to change. Give at least one property, -Password, -AccountEnabled or -RevokeSessions.'
        }
        $Changed = @($Body.Keys | ForEach-Object { if ($_ -eq 'passwordProfile') { 'password' } else { $_ } })
        $Json = if ($Body.Count) { $Body | ConvertTo-Json -Depth 5 -Compress }
    }
    process {
        $Resource = 'users/' + [uri]::EscapeDataString($UserId)
        $Actions = @()
        if ($Changed.Count) { $Actions += 'Update ' + ($Changed -join ', ') }
        if ($RevokeSessions) { $Actions += 'Revoke sign-in sessions' }
        if (-not $PSCmdlet.ShouldProcess("user $UserId", ($Actions -join '; '))) { return }

        $Result = [PSCustomObject]@{
            PSTypeName      = 'MSGraphRestAPI.UserChange'
            UserId          = $UserId
            Status          = 'Updated'
            Changed         = $Changed
            SessionsRevoked = $false
            Error           = $null
        }
        try {
            if ($Json) {
                $null = Invoke-MSGraphOperation -Patch -Resource $Resource -Body $Json -APIVersion $APIVersion -ErrorAction Stop
            }
            if ($RevokeSessions) {
                $null = Invoke-MSGraphOperation -Post -Resource "$Resource/revokeSignInSessions" -Body '{}' -APIVersion $APIVersion -ErrorAction Stop
                $Result.SessionsRevoked = $true
            }
        }
        catch {
            $Message = $_.Exception.Message
            if ($Message -match 'ResourceNotFound|Request_ResourceNotFound|does not exist') {
                $Result.Status = 'NotFound'
            }
            else {
                $Result.Status = 'Failed'
                $Result.Error = $Message
                Write-Error -Message "Could not update user ${UserId}: $Message"
            }
        }
        $Result
    }
}
