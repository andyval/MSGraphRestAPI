---
title: Remove-MSGRGroupMember
parent: Commands
nav_order: 8
---

# Remove-MSGRGroupMember
{: .no_toc }

Removes users, devices, groups or service principals from an Entra ID group. Replacement for Remove-MgGroupMemberByRef.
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
Remove-MSGRGroupMember [-GroupId] <string> [-MemberId] <string[]> [-APIVersion <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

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

## Permissions

Choose the least privileged permission that works for you; use a higher one only if your app needs it for something else. These come from each API's page on Microsoft Learn.

**`DELETE /groups/{id}/members/{memberId}/$ref`** ([Microsoft Learn](https://learn.microsoft.com/graph/api/group-delete-members?view=graph-rest-1.0))

| Permission type | Least privileged permissions | Higher privileged permissions |
| --- | --- | --- |
| Delegated (work or school account) | GroupMember.ReadWrite.All | Directory.ReadWrite.All, Group.ReadWrite.All |
| Delegated (personal Microsoft account) | Not supported. | Not supported. |
| Application | GroupMember.ReadWrite.All | Directory.ReadWrite.All, Group.ReadWrite.All |

- In delegated scenarios the signed-in user also needs a role such as Groups Administrator, Identity Governance Administrator or User Administrator (these roles do not cover role-assignable groups).

## Parameters

| Parameter | Type | Required | Pipeline | Aliases | Description |
| --- | --- | --- | --- | --- | --- |
| `-GroupId` | String | Yes |  |  | Object ID of the group to remove members from. |
| `-MemberId` | String[] | Yes | Value, By property name | `Id`, `ObjectId`, `DirectoryObjectId` | Object ID of each member to remove. Accepts pipeline input by property name (id), so objects from the Get-MSGR* commands can be piped in directly. |
| `-APIVersion` | String | No |  |  | v1.0 (default) or Beta. Allowed values: `v1.0`, `Beta`. |

## Examples

### Example 1: Remove a user from a group found by name

```powershell
$Group = Get-MSGRGroup -DisplayName 'SG-Intune-Pilot'; Get-MSGRUser -UserId 'jane.doe@contoso.com' | Remove-MSGRGroupMember -GroupId $Group.id
```

### Example 2: Show which devices would be removed from a group, without removing them

```powershell
Get-MSGRGroupMember -GroupId $Group.id -MemberType device | Remove-MSGRGroupMember -GroupId $Group.id -WhatIf
```

### Example 3: Remove a device, asking for confirmation first

```powershell
Get-MSGREntraDevice -DisplayName 'LAPTOP-12345' | Remove-MSGRGroupMember -GroupId $Group.id -Confirm
```

### Example 4: Remove a member by object ID

```powershell
Remove-MSGRGroupMember -GroupId $Group.id -MemberId '11111111-2222-3333-4444-555555555555'
```
