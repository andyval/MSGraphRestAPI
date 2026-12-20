---
title: Import-MSGRAutopilotDevice
parent: Commands
nav_order: 14
---

# Import-MSGRAutopilotDevice
{: .no_toc }

Imports a device into Windows Autopilot from its serial number and hardware hash.
{: .fs-6 .fw-300 }

Also available as `Add-MSGRAutopilotDevice`.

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
Import-MSGRAutopilotDevice [-SerialNumber] <string> [-HardwareHash] <string> [-GroupTag <string>] [-AssignedUserPrincipalName <string>] [-ProductKey <string>] [-Wait] [-WaitForProfile] [-TimeoutMinutes <int>] [-ProfileTimeoutMinutes <int>] [-APIVersion <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Calls POST /deviceManagement/importedWindowsAutopilotDeviceIdentities through MSGraphRequest, once per device.
Accepts pipeline input from Import-Csv, so the CSV made by Get-WindowsAutopilotInfo
(columns 'Device Serial Number', 'Windows Product ID', 'Hardware Hash', 'Group Tag' and
'Assigned User') can be piped in as it is.
Returns the import status of each device. Use -Wait to keep checking until every import is
complete or has failed, or check later with Get-MSGRAutopilotImportStatus.
Requires the DeviceManagementServiceConfig.ReadWrite.All permission.
Also available as Add-MSGRAutopilotDevice, to pair with Get-MSGRAutopilotDevice and Remove-MSGRAutopilotDevice.

## Permissions

Choose the least privileged permission that works for you; use a higher one only if your app needs it for something else. These come from each API's page on Microsoft Learn.

**`POST /deviceManagement/importedWindowsAutopilotDeviceIdentities`** ([Microsoft Learn](https://learn.microsoft.com/graph/api/intune-enrollment-importedwindowsautopilotdeviceidentity-create?view=graph-rest-1.0))

| Permission type | Least privileged permissions | Higher privileged permissions |
| --- | --- | --- |
| Delegated (work or school account) | DeviceManagementServiceConfig.ReadWrite.All | Not available. |
| Delegated (personal Microsoft account) | Not supported. | Not supported. |
| Application | DeviceManagementServiceConfig.ReadWrite.All | Not available. |

- `-Wait` and `-WaitForProfile` also read the import status and the Autopilot record; *DeviceManagementServiceConfig.ReadWrite.All* covers those.

## Parameters

| Parameter | Type | Required | Pipeline | Aliases | Description |
| --- | --- | --- | --- | --- | --- |
| `-SerialNumber` | String | Yes | By property name | `Serial`, `Device Serial Number` | Serial number of the device. |
| `-HardwareHash` | String | Yes | By property name | `Hash`, `Hardware Hash`, `HardwareIdentifier` | The device's hardware hash (base64), as collected by Get-WindowsAutopilotInfo. |
| `-GroupTag` | String | No | By property name | `Group Tag`, `OrderIdentifier` | Optional group tag (order identifier) to set on the device. |
| `-AssignedUserPrincipalName` | String | No | By property name | `Assigned User`, `AssignedUser` | Optional UPN of the user to assign to the device. |
| `-ProductKey` | String | No | By property name | `Windows Product ID` | Optional Windows product key or product ID. |
| `-Wait` | Switch | No |  |  | Keep checking every 30 seconds until every import is complete or has failed. |
| `-WaitForProfile` | Switch | No |  |  | After the import completes, also wait until each device has its Autopilot deployment profile assigned (for example by a dynamic group based on the group tag). Implies -Wait. Returns one combined object per device with both the import and the profile status. |
| `-TimeoutMinutes` | Int32 | No |  |  | How long -Wait keeps checking for the import to finish. Default 30. |
| `-ProfileTimeoutMinutes` | Int32 | No |  |  | How long -WaitForProfile keeps checking for the profile after the import finishes. Default 60. |
| `-APIVersion` | String | No |  |  | v1.0 (default) or Beta. Allowed values: `v1.0`, `Beta`. |

## Examples

### Example 1: Import one device with a group tag

```powershell
Import-MSGRAutopilotDevice -SerialNumber 'PF3ABCDE' -HardwareHash $Hash -GroupTag 'Kiosk'
```

### Example 2: Import every device in a Get-WindowsAutopilotInfo CSV and wait for the results

```powershell
Import-Csv .\hashes.csv | Import-MSGRAutopilotDevice -Wait
```

### Example 3: Import a device and wait until its group tag gets it an Autopilot profile

```powershell
Import-MSGRAutopilotDevice -SerialNumber 'PF3ABCDE' -HardwareHash $Hash -GroupTag 'Kiosk' -WaitForProfile
```

### Example 4: Show what would be imported, with one group tag for all devices, without importing

```powershell
Import-Csv .\hashes.csv | Import-MSGRAutopilotDevice -GroupTag 'Shared' -WhatIf
```
