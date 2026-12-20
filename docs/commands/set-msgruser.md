---
title: Set-MSGRUser
parent: Commands
nav_order: 3
---

# Set-MSGRUser
{: .no_toc }

Updates Entra ID (Azure AD) users: properties, enabled state, password, and sign-in sessions. Replacement for Update-MgUser.
{: .fs-6 .fw-300 }

<details open markdown="block">
  <summary>
    On this page
  </summary>
  {: .text-delta }
1. TOC
{:toc}
</details>

## Syntax

```powershell
Set-MSGRUser [-UserId] <string> [-DisplayName <string>] [-NewUserPrincipalName <string>] [-GivenName <string>] [-Surname <string>] [-JobTitle <string>] [-Department <string>] [-CompanyName <string>] [-OfficeLocation <string>] [-EmployeeId <string>] [-MobilePhone <string>] [-UsageLocation <string>] [-AccountEnabled <bool>] [-Password <securestring>] [-ForceChangePasswordNextSignIn <bool>] [-RevokeSessions] [-AdditionalProperties <hashtable>] [-APIVersion <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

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

## Permissions

Choose the least privileged permission that works for you; use a higher one only if your app needs it for something else. These come from each API's page on Microsoft Learn.

**`PATCH /users/{id}`** ([Microsoft Learn](https://learn.microsoft.com/graph/api/user-update?view=graph-rest-1.0))

| Permission type | Least privileged permissions | Higher privileged permissions |
| --- | --- | --- |
| Delegated (work or school account) | User.ReadUpdate.All | User.ReadWrite.All, Directory.ReadWrite.All |
| Delegated (personal Microsoft account) | User.ReadWrite | Not available. |
| Application | User.ReadUpdate.All | User.ReadWrite.All, Directory.ReadWrite.All |

- `-Password`: *User-PasswordProfile.ReadWrite.All* is the least privileged permission to update **passwordProfile**.
- `-MobilePhone`: *User-Phone.ReadWrite.All* is the least privileged permission to update **mobilePhone** and **businessPhones**.
- `-AccountEnabled`: *User.EnableDisableAccount.All* + *User.Read.All* is the least privileged combination to update **accountEnabled**.
- Changing an administrator's password, phone or enabled state in delegated scenarios needs a higher role, such as Privileged Authentication Administrator.

**`POST /users/{id}/revokeSignInSessions (-RevokeSessions)`** ([Microsoft Learn](https://learn.microsoft.com/graph/api/user-revokesigninsessions?view=graph-rest-1.0))

| Permission type | Least privileged permissions | Higher privileged permissions |
| --- | --- | --- |
| Delegated (work or school account) | User.RevokeSessions.All | AgentIdUser.ReadWrite.All, AgentIdUser.ReadWrite.IdentityParentedBy, Directory.ReadWrite.All, User.ReadWrite.All |
| Delegated (personal Microsoft account) | Not supported. | Not supported. |
| Application | User.RevokeSessions.All | Not available. |

## Parameters

| Parameter | Type | Required | Pipeline | Aliases | Description |
| --- | --- | --- | --- | --- | --- |
| `-UserId` | String | Yes | Value, By property name | `Id`, `UserPrincipalName`, `UPN` | Object ID or user principal name. Accepts pipeline input (Id, UserPrincipalName). |
| `-DisplayName` | String | No |  |  | New display name. |
| `-NewUserPrincipalName` | String | No |  |  | New sign-in name (renames the account). |
| `-GivenName` | String | No |  |  | First name. |
| `-Surname` | String | No |  |  | Last name. |
| `-JobTitle` | String | No |  |  | Job title. |
| `-Department` | String | No |  |  | Department. |
| `-CompanyName` | String | No |  |  | Company name. |
| `-OfficeLocation` | String | No |  |  | Office location. |
| `-EmployeeId` | String | No |  |  | Employee ID. |
| `-MobilePhone` | String | No |  |  | Mobile phone number. |
| `-UsageLocation` | String | No |  |  | Two-letter country code (ISO 3166), e.g. US. |
| `-AccountEnabled` | Boolean | No |  |  | $false blocks sign-in, $true allows it again. |
| `-Password` | SecureString | No |  |  | New password as a SecureString. The user must change it at next sign-in unless -ForceChangePasswordNextSignIn $false is given. |
| `-ForceChangePasswordNextSignIn` | Boolean | No |  |  | Used with -Password. Default $true. |
| `-RevokeSessions` | Switch | No |  |  | Signs the user out everywhere by invalidating refresh tokens and session cookies. |
| `-AdditionalProperties` | Hashtable | No |  |  | Any other user properties as a hashtable, using Graph's names. $null clears a value. |
| `-APIVersion` | String | No |  |  | v1.0 (default) or Beta. Allowed values: `v1.0`, `Beta`. |

## Examples

### Example 1: Change a user's job title and department

```powershell
Set-MSGRUser -UserId jane.doe@contoso.com -JobTitle 'Senior Engineer' -Department 'IT'
```

### Example 2: Offboard a user: block sign-in and sign them out everywhere

```powershell
Set-MSGRUser -UserId jane.doe@contoso.com -AccountEnabled $false -RevokeSessions
```

### Example 3: Show which users would get a usage location, without changing them

```powershell
Get-MSGRUser -Filter "department eq 'Sales'" | Set-MSGRUser -UsageLocation US -WhatIf
```

### Example 4: Reset a password; the user changes it at next sign-in

```powershell
Set-MSGRUser -UserId jane.doe@contoso.com -Password (Read-Host -AsSecureString 'New password')
```

### Example 5: Clear a property

```powershell
Set-MSGRUser -UserId jane.doe@contoso.com -AdditionalProperties @{ mobilePhone = $null }
```
