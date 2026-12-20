---
title: Remove-MSGRUser
parent: Commands
nav_order: 4
---

# Remove-MSGRUser
{: .no_toc }

Deletes Entra ID (Azure AD) users. Replacement for Remove-MgUser.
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
Remove-MSGRUser [-UserId] <string> [-APIVersion <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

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

## Permissions

Choose the least privileged permission that works for you; use a higher one only if your app needs it for something else. These come from each API's page on Microsoft Learn.

**`DELETE /users/{id}`** ([Microsoft Learn](https://learn.microsoft.com/graph/api/user-delete?view=graph-rest-1.0))

| Permission type | Least privileged permissions | Higher privileged permissions |
| --- | --- | --- |
| Delegated (work or school account) | User.ReadWrite.All | Not available. |
| Delegated (personal Microsoft account) | Not supported. | Not supported. |
| Application | User.ReadWrite.All | Not available. |

- In delegated scenarios the signed-in user needs the User Administrator or Privileged Authentication Administrator role.
- To delete users who hold privileged admin roles in delegated scenarios, the app needs *Directory.AccessAsUser.All* and the signed-in user a higher admin role.

## Parameters

| Parameter | Type | Required | Pipeline | Aliases | Description |
| --- | --- | --- | --- | --- | --- |
| `-UserId` | String | Yes | Value, By property name | `Id`, `UserPrincipalName`, `UPN` | Object ID or user principal name. Accepts pipeline input (Id, UserPrincipalName). |
| `-APIVersion` | String | No |  |  | v1.0 (default) or Beta. Allowed values: `v1.0`, `Beta`. |

## Examples

### Example 1: Delete a user, after confirming

```powershell
Remove-MSGRUser -UserId jane.doe@contoso.com
```

### Example 2: Show which disabled users would be deleted, without deleting them

```powershell
Get-MSGRUser -Filter "accountEnabled eq false and department eq 'Former Employees'" | Remove-MSGRUser -WhatIf
```

### Example 3: Delete the users listed by UPN in a text file, without prompting

```powershell
Get-Content .\leavers.txt | Remove-MSGRUser -Confirm:$false
```
