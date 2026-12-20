function New-MSGRUser {
    <#
    .SYNOPSIS
        Creates Entra ID (Azure AD) users. Replacement for New-MgUser.
    .DESCRIPTION
        Calls POST /users through MSGraphRequest and returns the new user.
        If -Password is left out, a random 16-character password is generated and returned once, in the
        InitialPassword property of the output. Treat that output as a secret: hand the password over
        and don't write it to logs or files. Either way, the user must change the password at first
        sign-in unless -ForceChangePasswordNextSignIn $false is given.
        Accepts pipeline input by property name, so users can be created from a CSV with columns such as
        DisplayName, UserPrincipalName, GivenName, Surname, JobTitle, Department and UsageLocation.
        Set UsageLocation (a two-letter country code such as US) if the user will be given licenses.
        A user that can't be created writes an error and the next one is tried.
        Requires User.Create (least privileged) or User.ReadWrite.All.
    .PARAMETER DisplayName
        Name shown in the directory, e.g. 'Jane Doe'.
    .PARAMETER UserPrincipalName
        Sign-in name, e.g. jane.doe@contoso.com. The domain must be a verified domain in the tenant.
    .PARAMETER MailNickname
        Mail alias. Defaults to the part of the UPN before the @.
    .PARAMETER Password
        Initial password as a SecureString, e.g. (Read-Host -AsSecureString). Leave out to generate one.
    .PARAMETER ForceChangePasswordNextSignIn
        Whether the user must change the password at first sign-in. Default $true.
    .PARAMETER AccountEnabled
        Whether the account can sign in. Default $true.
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
        Two-letter country code (ISO 3166), e.g. US. Needed before licenses can be assigned.
    .PARAMETER AdditionalProperties
        Any other user properties as a hashtable, using Graph's names, e.g. @{ city = 'Chicago'; employeeType = 'Contractor' }.
    .PARAMETER APIVersion
        v1.0 (default) or Beta.
    .EXAMPLE
        New-MSGRUser -DisplayName 'Jane Doe' -UserPrincipalName jane.doe@contoso.com -UsageLocation US

        Create a user with a generated password, which is shown in the output once.
    .EXAMPLE
        New-MSGRUser -DisplayName 'Jane Doe' -UserPrincipalName jane.doe@contoso.com -Password (Read-Host -AsSecureString 'Password')

        Create a user with a password you type in.
    .EXAMPLE
        Import-Csv .\newhires.csv | New-MSGRUser | Select-Object UserPrincipalName, InitialPassword

        Create users from a CSV and list their generated passwords.
    .EXAMPLE
        New-MSGRUser -DisplayName 'Jane Doe' -UserPrincipalName jane.doe@contoso.com -AdditionalProperties @{ employeeType = 'Contractor'; city = 'Chicago' }

        Set properties that have no parameter of their own.
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    param(
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true)]
        [Alias('Name')]
        [ValidateNotNullOrEmpty()]
        [string]$DisplayName,

        [Parameter(Mandatory = $true, Position = 1, ValueFromPipelineByPropertyName = $true)]
        [Alias('UPN')]
        [ValidatePattern('^[^@\s]+@[^@\s]+\.[^@\s]+$')]
        [string]$UserPrincipalName,

        [Parameter(ValueFromPipelineByPropertyName = $true)]
        [string]$MailNickname,

        [System.Security.SecureString]$Password,

        [bool]$ForceChangePasswordNextSignIn = $true,

        [bool]$AccountEnabled = $true,

        [Parameter(ValueFromPipelineByPropertyName = $true)]
        [string]$GivenName,

        [Parameter(ValueFromPipelineByPropertyName = $true)]
        [string]$Surname,

        [Parameter(ValueFromPipelineByPropertyName = $true)]
        [string]$JobTitle,

        [Parameter(ValueFromPipelineByPropertyName = $true)]
        [string]$Department,

        [Parameter(ValueFromPipelineByPropertyName = $true)]
        [string]$CompanyName,

        [Parameter(ValueFromPipelineByPropertyName = $true)]
        [string]$OfficeLocation,

        [Parameter(ValueFromPipelineByPropertyName = $true)]
        [string]$EmployeeId,

        [Parameter(ValueFromPipelineByPropertyName = $true)]
        [string]$MobilePhone,

        [Parameter(ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^([A-Za-z]{2})?$')]
        [string]$UsageLocation,

        [hashtable]$AdditionalProperties,

        [ValidateSet('v1.0', 'Beta')]
        [string]$APIVersion = 'v1.0'
    )
    begin {
        if (-not (Test-MSGRConnection)) {
            throw 'Not connected to Microsoft Graph. Run Connect-MSGraphRequest first.'
        }
    }
    process {
        # A local copy, so a nickname made up for one piped user isn't reused for the next.
        $Nickname = if ($MailNickname) { $MailNickname } else { ($UserPrincipalName.Split('@')[0]) -replace '[^A-Za-z0-9._-]', '' }

        $Generated = -not $Password
        $PlainPassword = if ($Generated) { New-MSGRPassword } else { ConvertFrom-MSGRSecureString -SecureString $Password }

        $Body = [ordered]@{
            accountEnabled    = $AccountEnabled
            displayName       = $DisplayName
            mailNickname      = $Nickname
            userPrincipalName = $UserPrincipalName
            passwordProfile   = @{
                password                      = $PlainPassword
                forceChangePasswordNextSignIn = $ForceChangePasswordNextSignIn
            }
        }
        $Optional = [ordered]@{
            givenName = $GivenName; surname = $Surname; jobTitle = $JobTitle; department = $Department
            companyName = $CompanyName; officeLocation = $OfficeLocation; employeeId = $EmployeeId
            mobilePhone = $MobilePhone; usageLocation = $(if ($UsageLocation) { $UsageLocation.ToUpperInvariant() })
        }
        foreach ($Key in $Optional.Keys) {
            # Empty CSV cells arrive as '' and are left out rather than sent.
            if (-not [string]::IsNullOrEmpty($Optional[$Key])) { $Body[$Key] = $Optional[$Key] }
        }
        if ($AdditionalProperties) {
            foreach ($Key in $AdditionalProperties.Keys) { $Body[$Key] = $AdditionalProperties[$Key] }
        }

        if (-not $PSCmdlet.ShouldProcess("user $UserPrincipalName ($DisplayName)", 'Create')) { return }

        try {
            $User = Invoke-MSGraphOperation -Post -Resource 'users' -Body ($Body | ConvertTo-Json -Depth 5 -Compress) -APIVersion $APIVersion -ErrorAction Stop
        }
        catch {
            Write-Error -Message "Could not create user ${UserPrincipalName}: $($_.Exception.Message)"
            return
        }
        if ($Generated -and $User) {
            $User | Add-Member -NotePropertyName InitialPassword -NotePropertyValue $PlainPassword -Force
        }
        $User
    }
}
