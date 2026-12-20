---
title: Get-MSGRGroupMember
parent: Commands
nav_order: 6
---

# Get-MSGRGroupMember
{: .no_toc }

Gets the members of an Entra ID group. Replacement for Get-MgGroupMember.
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
Get-MSGRGroupMember [-GroupId] <string> [-Transitive] [-MemberType <string>] [-Property <string[]>] [-Top <int>] [-APIVersion <string>] [<CommonParameters>]
```

## Description

Calls GET /groups/{id}/members (or /transitiveMembers with -Transitive).
Each result gets a MemberType property (user, device, group, servicePrincipal...).
Requires the GroupMember.Read.All permission, plus User/Device read permissions to see member details.

## Parameters

| Parameter | Type | Required | Pipeline | Aliases | Description |
| --- | --- | --- | --- | --- | --- |
| `-GroupId` | String | Yes | Value, By property name | `Id` | Object ID of the group. Accepts pipeline input from Get-MSGRGroup. |
| `-Transitive` | Switch | No |  |  | Include members of nested groups. |
| `-MemberType` | String | No |  |  | Only return members of this type. Allowed values: `user`, `device`, `group`, `servicePrincipal`, `orgContact`. |
| `-Property` | String[] | No |  | `Select` | Properties to return ($select). |
| `-Top` | Int32 | No |  |  | Return at most this many members. |
| `-APIVersion` | String | No |  |  | v1.0 (default) or Beta. Allowed values: `v1.0`, `Beta`. |

## Examples

### Example 1: List only the devices in a group found by name

```powershell
Get-MSGRGroup -DisplayName 'SG-Intune-Pilot' | Get-MSGRGroupMember -MemberType device
```

### Example 2: List all members, including members of nested groups

```powershell
Get-MSGRGroupMember -GroupId 00000000-0000-0000-0000-000000000000 -Transitive
```
