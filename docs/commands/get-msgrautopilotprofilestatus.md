---
title: Get-MSGRAutopilotProfileStatus
parent: Commands
nav_order: 16
---

# Get-MSGRAutopilotProfileStatus
{: .no_toc }

Shows whether Windows Autopilot devices have a deployment profile assigned, and can wait until they do.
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
Get-MSGRAutopilotProfileStatus [-GroupTag <string>] [-NotAssigned] [-IncludeProfileName] [-TimeoutMinutes <int>] [-IntervalSeconds <int>] [<CommonParameters>]

Get-MSGRAutopilotProfileStatus [-SerialNumber] <string> [-NotAssigned] [-Wait] [-TimeoutMinutes <int>] [-IntervalSeconds <int>] [<CommonParameters>]

Get-MSGRAutopilotProfileStatus -Id <string> [-NotAssigned] [-Wait] [-TimeoutMinutes <int>] [-IntervalSeconds <int>] [<CommonParameters>]
```

## Description

Reads /deviceManagement/windowsAutopilotDeviceIdentities from the Graph beta endpoint, which is the only
version that reports profile assignment. Returns SerialNumber, GroupTag, ProfileStatus, ProfileAssigned,
ProfileAssignedDateTime and, for lookups by serial number or ID, ProfileName.
ProfileStatus is one of: notAssigned, pending, assignedInSync, assignedOutOfSync,
assignedUnkownSyncState (Microsoft's spelling), failed or unknown. ProfileAssigned is $true for any
of the assigned* values.
With -Wait, the command keeps checking every 30 seconds until every device has a profile, the
assignment fails, or the timeout passes. A device that was only just imported can take a few
minutes to appear; -Wait treats that as still pending.
Requires the DeviceManagementServiceConfig.Read.All permission.

## Permissions

Choose the least privileged permission that works for you; use a higher one only if your app needs it for something else. These come from each API's page on Microsoft Learn.

**`GET beta /deviceManagement/windowsAutopilotDeviceIdentities`** ([Microsoft Learn](https://learn.microsoft.com/graph/api/intune-enrollment-windowsautopilotdeviceidentity-list?view=graph-rest-beta))

| Permission type | Least privileged permissions | Higher privileged permissions |
| --- | --- | --- |
| Delegated (work or school account) | DeviceManagementServiceConfig.Read.All | DeviceManagementServiceConfig.ReadWrite.All |
| Delegated (personal Microsoft account) | Not supported. | Not supported. |
| Application | DeviceManagementServiceConfig.Read.All | DeviceManagementServiceConfig.ReadWrite.All |

## Parameters

| Parameter | Type | Required | Pipeline | Aliases | Description |
| --- | --- | --- | --- | --- | --- |
| `-SerialNumber` | String | Yes | Value, By property name | `Serial`, `Device Serial Number` | Serial number (exact). Accepts pipeline input, including CSVs with a 'Device Serial Number' column and objects from Import-MSGRAutopilotDevice or Get-MSGRAutopilotDevice. |
| `-Id` | String | Yes |  |  | Autopilot device identity ID. |
| `-GroupTag` | String | No |  |  | Only return devices with this group tag. '*' wildcards are allowed. |
| `-NotAssigned` | Switch | No |  |  | Only return devices that do not have a profile yet. |
| `-IncludeProfileName` | Switch | No |  |  | Look up the assigned profile's name when listing all devices (one extra request per device). Lookups by serial number or ID always include it. |
| `-Wait` | Switch | No |  |  | Keep checking until every device given has a profile assigned or has failed. |
| `-TimeoutMinutes` | Int32 | No |  |  | How long -Wait keeps checking. Default 60. |
| `-IntervalSeconds` | Int32 | No |  |  | How often -Wait checks. Default 30. |

## Examples

### Example 1: Check whether a device has its Autopilot profile

```powershell
Get-MSGRAutopilotProfileStatus -SerialNumber 'PF3ABCDE'
```

### Example 2: Wait until a device's profile is assigned

```powershell
Get-MSGRAutopilotProfileStatus -SerialNumber 'PF3ABCDE' -Wait
```

### Example 3: Wait for profiles on every device in a hardware hash CSV

```powershell
Import-Csv .\hashes.csv | Get-MSGRAutopilotProfileStatus -Wait -TimeoutMinutes 90
```

### Example 4: List devices with a group tag that are still missing a profile

```powershell
Get-MSGRAutopilotProfileStatus -GroupTag 'Kiosk' -NotAssigned
```
