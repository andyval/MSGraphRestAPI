---
title: Get-MSGRUser
parent: Commands
nav_order: 1
---

# Get-MSGRUser
{: .no_toc }

Gets Entra ID (Azure AD) users. Replacement for Get-MgUser.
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
Get-MSGRUser [-Filter <string>] [-Search <string>] [-Property <string[]>] [-Top <int>] [-AdvancedQuery] [-APIVersion <string>] [<CommonParameters>]

Get-MSGRUser [-UserId] <string> [-Property <string[]>] [-APIVersion <string>] [<CommonParameters>]
```

## Description

Calls GET /users or GET /users/{id} through MSGraphRequest.
Requires the User.Read.All permission (or Directory.Read.All).

## Permissions

Choose the least privileged permission that works for you; use a higher one only if your app needs it for something else. These come from each API's page on Microsoft Learn.

**`GET /users/{id}`** ([Microsoft Learn](https://learn.microsoft.com/graph/api/user-get?view=graph-rest-1.0))

| Permission type | Least privileged permissions | Higher privileged permissions |
| --- | --- | --- |
| Delegated (work or school account) | User.Read | User.ReadWrite, User.ReadBasic.All, User.Read.All, User.ReadWrite.All, Directory.Read.All, Directory.ReadWrite.All |
| Delegated (personal Microsoft account) | User.Read | User.ReadWrite |
| Application | User.Read.All | User.ReadWrite.All, Directory.Read.All, Directory.ReadWrite.All |

- *User.Read* only covers the signed-in user. To read other users, use *User.ReadBasic.All* (basic properties only) or *User.Read.All*.

**`GET /users (-Filter, -Search)`** ([Microsoft Learn](https://learn.microsoft.com/graph/api/user-list?view=graph-rest-1.0))

| Permission type | Least privileged permissions | Higher privileged permissions |
| --- | --- | --- |
| Delegated (work or school account) | User.ReadBasic.All | User.Read.All, User.ReadWrite.All, Directory.Read.All, Directory.ReadWrite.All |
| Delegated (personal Microsoft account) | Not supported. | Not supported. |
| Application | User.Read.All | User.ReadWrite.All, Directory.Read.All, Directory.ReadWrite.All |

## Parameters

| Parameter | Type | Required | Pipeline | Aliases | Description |
| --- | --- | --- | --- | --- | --- |
| `-UserId` | String | Yes | Value, By property name | `Id`, `UserPrincipalName`, `UPN` | Object ID or user principal name. Accepts pipeline input by property name (Id, UserPrincipalName). |
| `-Filter` | String | No |  |  | Raw OData filter, e.g. "department eq 'IT'" or "accountEnabled eq false". |
| `-Search` | String | No |  |  | Text to search for. 'john' searches displayName, mail and userPrincipalName. Use 'property:value' to search one property, e.g. 'mail:john'. |
| `-Property` | String[] | No |  | `Select` | Properties to return ($select), e.g. id,displayName,userPrincipalName,accountEnabled. |
| `-Top` | Int32 | No |  |  | Return at most this many users. |
| `-AdvancedQuery` | Switch | No |  |  | Sends ConsistencyLevel: eventual with the filter. Needed for filters such as endsWith, ne or not. -Search turns this on by itself. |
| `-APIVersion` | String | No |  |  | v1.0 (default) or Beta. Allowed values: `v1.0`, `Beta`. |

## Examples

### Example 1: Get a user by user principal name

```powershell
Get-MSGRUser -UserId jane.doe@contoso.com
```

### Example 2: Search users by name, mail or UPN

```powershell
Get-MSGRUser -Search 'jane' -Property id,displayName,userPrincipalName
```

### Example 3: List users whose mail ends with a domain

```powershell
Get-MSGRUser -Filter "endsWith(mail,'@contoso.com')" -AdvancedQuery
```

### Example 4: List up to 50 disabled accounts

```powershell
Get-MSGRUser -Filter "accountEnabled eq false" -Top 50
```
