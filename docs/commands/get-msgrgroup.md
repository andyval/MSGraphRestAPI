---
title: Get-MSGRGroup
parent: Commands
nav_order: 5
---

# Get-MSGRGroup
{: .no_toc }

Gets Entra ID (Azure AD) groups, by ID or by name. Replacement for Get-MgGroup.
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
Get-MSGRGroup [[-DisplayName] <string>] [-Search <string>] [-Filter <string>] [-Property <string[]>] [-Top <int>] [-AdvancedQuery] [-APIVersion <string>] [<CommonParameters>]

Get-MSGRGroup -GroupId <string> [-Property <string[]>] [-APIVersion <string>] [<CommonParameters>]
```

## Description

Calls GET /groups or GET /groups/{id} through MSGraphRequest.
Requires Group.ReadBasic.All, GroupMember.Read.All or Group.Read.All.

## Permissions

Choose the least privileged permission that works for you; use a higher one only if your app needs it for something else. These come from each API's page on Microsoft Learn.

**`GET /groups/{id}`** ([Microsoft Learn](https://learn.microsoft.com/graph/api/group-get?view=graph-rest-1.0))

| Permission type | Least privileged permissions | Higher privileged permissions |
| --- | --- | --- |
| Delegated (work or school account) | Group-NestingSupport.ReadWrite.All | Directory.Read.All, Directory.ReadWrite.All, Group-PreferredDataLocation.ReadWrite.All, Group-XTenantIdentitySync.Read.All, Group.ManageProtection.All, Group.Read.All, Group.ReadBasic.All, Group.ReadWrite.All, GroupMember.Read.All |
| Delegated (personal Microsoft account) | Not supported. | Not supported. |
| Application | Group-NestingSupport.ReadWrite.All | Directory.Read.All, Directory.ReadWrite.All, Group-PreferredDataLocation.ReadWrite.All, Group-XTenantIdentitySync.Read.All, Group.ManageProtection.All, Group.Read.All, Group.ReadBasic.All, Group.ReadWrite.All, GroupMember.Read.All |

**`GET /groups (-DisplayName, -Filter, -Search)`** ([Microsoft Learn](https://learn.microsoft.com/graph/api/group-list?view=graph-rest-1.0))

| Permission type | Least privileged permissions | Higher privileged permissions |
| --- | --- | --- |
| Delegated (work or school account) | Group-NestingSupport.ReadWrite.All | Group.ReadBasic.All, Directory.Read.All, Directory.ReadWrite.All, Group-PreferredDataLocation.ReadWrite.All, Group.ManageProtection.All, Group.Read.All, Group.ReadWrite.All, GroupMember.Read.All |
| Delegated (personal Microsoft account) | Not supported. | Not supported. |
| Application | Group-NestingSupport.ReadWrite.All | Group.ReadBasic.All, Directory.Read.All, Directory.ReadWrite.All, Group-PreferredDataLocation.ReadWrite.All, Group.ManageProtection.All, Group.Read.All, Group.ReadWrite.All, GroupMember.Read.All |

- Microsoft lists *Group-NestingSupport.ReadWrite.All* first. For read-only use, *Group.ReadBasic.All* or *GroupMember.Read.All* is enough to look groups up.

## Parameters

| Parameter | Type | Required | Pipeline | Aliases | Description |
| --- | --- | --- | --- | --- | --- |
| `-GroupId` | String | Yes | By property name | `Id` | Object ID of the group. Accepts pipeline input by property name (Id). |
| `-DisplayName` | String | No |  | `Name` | Exact group name, or a name ending in '*' to match the start of the name ('Intune-*'). |
| `-Search` | String | No |  |  | Finds groups whose name contains these words, e.g. 'autopilot'. Use 'property:value' to search another property, e.g. 'description:pilot'. |
| `-Filter` | String | No |  |  | Raw OData filter, e.g. "securityEnabled eq true". |
| `-Property` | String[] | No |  | `Select` | Properties to return ($select). |
| `-Top` | Int32 | No |  |  | Return at most this many groups. |
| `-AdvancedQuery` | Switch | No |  |  | Sends ConsistencyLevel: eventual with the filter (for endsWith, ne, not and similar). |
| `-APIVersion` | String | No |  |  | v1.0 (default) or Beta. Allowed values: `v1.0`, `Beta`. |

## Examples

### Example 1: Get a group by its exact name

```powershell
Get-MSGRGroup -DisplayName 'SG-Intune-Pilot'
```

### Example 2: List groups whose names start with a prefix

```powershell
Get-MSGRGroup -DisplayName 'SG-Intune-*' -Property id,displayName,membershipRule
```

### Example 3: Find groups whose names contain a word

```powershell
Get-MSGRGroup -Search 'autopilot'
```

### Example 4: List the members of a group found by name

```powershell
Get-MSGRGroup -DisplayName 'SG-Intune-Pilot' | Get-MSGRGroupMember
```
