---
title: Add-MSGRGroupMember
parent: Commands
nav_order: 7
---

# Add-MSGRGroupMember
{: .no_toc }

Adds users, devices, groups or service principals to an Entra ID group. Replacement for New-MgGroupMember.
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
Add-MSGRGroupMember [-GroupId] <string> [-MemberId] <string[]> [-APIVersion <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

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

## Parameters

| Parameter | Type | Required | Pipeline | Aliases | Description |
| --- | --- | --- | --- | --- | --- |
| `-GroupId` | String | Yes |  |  | Object ID of the group to add members to. |
| `-MemberId` | String[] | Yes | Value, By property name | `Id`, `ObjectId`, `DirectoryObjectId` | Object ID of each member to add. Accepts pipeline input by property name (id), so objects from the Get-MSGR* commands can be piped in directly. |
| `-APIVersion` | String | No |  |  | v1.0 (default) or Beta. Allowed values: `v1.0`, `Beta`. |

## Examples

### Example 1: Add a user to a group found by name

```powershell
$Group = Get-MSGRGroup -DisplayName 'SG-Intune-Pilot'; Get-MSGRUser -UserId 'jane.doe@contoso.com' | Add-MSGRGroupMember -GroupId $Group.id
```

### Example 2: Show which devices would be added, without adding them

```powershell
Get-MSGREntraDevice -DisplayName 'LAPTOP-*' | Add-MSGRGroupMember -GroupId $Group.id -WhatIf
```

### Example 3: Add every user listed in a CSV of UPNs

```powershell
Import-Csv .\users.csv | ForEach-Object { Get-MSGRUser -UserId $_.UserPrincipalName } | Add-MSGRGroupMember -GroupId $Group.id
```

### Example 4: Add members by object ID

```powershell
Add-MSGRGroupMember -GroupId $Group.id -MemberId '11111111-2222-3333-4444-555555555555', '66666666-7777-8888-9999-000000000000'
```
