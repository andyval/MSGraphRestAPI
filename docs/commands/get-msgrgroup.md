---
title: Get-MSGRGroup
parent: Commands
nav_order: 2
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
Requires the GroupMember.Read.All or Group.Read.All permission.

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
