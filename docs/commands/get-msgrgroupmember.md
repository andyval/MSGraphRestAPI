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
Requires GroupMember.ReadBasic.All (least privileged) or GroupMember.Read.All, plus User/Device read permissions to see member details.

## Permissions

Choose the least privileged permission that works for you; use a higher one only if your app needs it for something else. These come from each API's page on Microsoft Learn.

**`GET /groups/{id}/members`** ([Microsoft Learn](https://learn.microsoft.com/graph/api/group-list-members?view=graph-rest-1.0))

| Permission type | Least privileged permissions | Higher privileged permissions |
| --- | --- | --- |
| Delegated (work or school account) | GroupMember.ReadBasic.All | Directory.Read.All, Group.Read.All, Group.ReadBasic.All, Group.ReadWrite.All, GroupMember.Read.All, GroupMember.ReadWrite.All |
| Delegated (personal Microsoft account) | Not supported. | Not supported. |
| Application | GroupMember.ReadBasic.All | Directory.Read.All, Group.Read.All, Group.ReadBasic.All, Group.ReadWrite.All, GroupMember.Read.All, GroupMember.ReadWrite.All |

- Members of groups with hidden membership are only returned in delegated scenarios to a user with a role such as User Administrator or Exchange Administrator.

**`GET /groups/{id}/transitiveMembers (-Transitive)`** ([Microsoft Learn](https://learn.microsoft.com/graph/api/group-list-transitivemembers?view=graph-rest-1.0))

| Permission type | Least privileged permissions | Higher privileged permissions |
| --- | --- | --- |
| Delegated (work or school account) | GroupMember.ReadBasic.All | Directory.Read.All, Group.Read.All, Group.ReadBasic.All, Group.ReadWrite.All, GroupMember.Read.All, GroupMember.ReadWrite.All |
| Delegated (personal Microsoft account) | Not supported. | Not supported. |
| Application | GroupMember.ReadBasic.All | Directory.Read.All, Group.Read.All, Group.ReadBasic.All, Group.ReadWrite.All, GroupMember.Read.All, GroupMember.ReadWrite.All |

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
