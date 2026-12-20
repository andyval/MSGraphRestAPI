---
title: New-MSGRUser
parent: Commands
nav_order: 2
---

# New-MSGRUser
{: .no_toc }

Creates Entra ID (Azure AD) users. Replacement for New-MgUser.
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
New-MSGRUser [-DisplayName] <string> [-UserPrincipalName] <string> [-MailNickname <string>] [-Password <securestring>] [-ForceChangePasswordNextSignIn <bool>] [-AccountEnabled <bool>] [-GivenName <string>] [-Surname <string>] [-JobTitle <string>] [-Department <string>] [-CompanyName <string>] [-OfficeLocation <string>] [-EmployeeId <string>] [-MobilePhone <string>] [-UsageLocation <string>] [-AdditionalProperties <hashtable>] [-APIVersion <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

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

## Permissions

Choose the least privileged permission that works for you; use a higher one only if your app needs it for something else. These come from each API's page on Microsoft Learn.

**`POST /users`** ([Microsoft Learn](https://learn.microsoft.com/graph/api/user-post-users?view=graph-rest-1.0))

| Permission type | Least privileged permissions | Higher privileged permissions |
| --- | --- | --- |
| Delegated (work or school account) | User.Create | User.ReadWrite.All, Directory.ReadWrite.All |
| Delegated (personal Microsoft account) | Not supported. | Not supported. |
| Application | User.Create | User.ReadWrite.All, Directory.ReadWrite.All |

- In delegated scenarios the signed-in user also needs an Entra role that can create users, such as User Administrator.

## Parameters

| Parameter | Type | Required | Pipeline | Aliases | Description |
| --- | --- | --- | --- | --- | --- |
| `-DisplayName` | String | Yes | By property name | `Name` | Name shown in the directory, e.g. 'Jane Doe'. |
| `-UserPrincipalName` | String | Yes | By property name | `UPN` | Sign-in name, e.g. jane.doe@contoso.com. The domain must be a verified domain in the tenant. |
| `-MailNickname` | String | No | By property name |  | Mail alias. Defaults to the part of the UPN before the @. |
| `-Password` | SecureString | No |  |  | Initial password as a SecureString, e.g. (Read-Host -AsSecureString). Leave out to generate one. |
| `-ForceChangePasswordNextSignIn` | Boolean | No |  |  | Whether the user must change the password at first sign-in. Default $true. |
| `-AccountEnabled` | Boolean | No |  |  | Whether the account can sign in. Default $true. |
| `-GivenName` | String | No | By property name |  | First name. |
| `-Surname` | String | No | By property name |  | Last name. |
| `-JobTitle` | String | No | By property name |  | Job title. |
| `-Department` | String | No | By property name |  | Department. |
| `-CompanyName` | String | No | By property name |  | Company name. |
| `-OfficeLocation` | String | No | By property name |  | Office location. |
| `-EmployeeId` | String | No | By property name |  | Employee ID. |
| `-MobilePhone` | String | No | By property name |  | Mobile phone number. |
| `-UsageLocation` | String | No | By property name |  | Two-letter country code (ISO 3166), e.g. US. Needed before licenses can be assigned. |
| `-AdditionalProperties` | Hashtable | No |  |  | Any other user properties as a hashtable, using Graph's names, e.g. @{ city = 'Chicago'; employeeType = 'Contractor' }. |
| `-APIVersion` | String | No |  |  | v1.0 (default) or Beta. Allowed values: `v1.0`, `Beta`. |

## Examples

### Example 1: Create a user with a generated password, which is shown in the output once

```powershell
New-MSGRUser -DisplayName 'Jane Doe' -UserPrincipalName jane.doe@contoso.com -UsageLocation US
```

### Example 2: Create a user with a password you type in

```powershell
New-MSGRUser -DisplayName 'Jane Doe' -UserPrincipalName jane.doe@contoso.com -Password (Read-Host -AsSecureString 'Password')
```

### Example 3: Create users from a CSV and list their generated passwords

```powershell
Import-Csv .\newhires.csv | New-MSGRUser | Select-Object UserPrincipalName, InitialPassword
```

### Example 4: Set properties that have no parameter of their own

```powershell
New-MSGRUser -DisplayName 'Jane Doe' -UserPrincipalName jane.doe@contoso.com -AdditionalProperties @{ employeeType = 'Contractor'; city = 'Chicago' }
```
