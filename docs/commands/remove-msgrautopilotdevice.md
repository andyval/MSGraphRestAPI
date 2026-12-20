---
title: Remove-MSGRAutopilotDevice
parent: Commands
nav_order: 17
---

# Remove-MSGRAutopilotDevice
{: .no_toc }

Deregisters devices from Windows Autopilot.
Replacement for Remove-MgDeviceManagementWindowsAutopilotDeviceIdentity.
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
Remove-MSGRAutopilotDevice -Id <string[]> [-APIVersion <string>] [-WhatIf] [-Confirm] [<CommonParameters>]

Remove-MSGRAutopilotDevice [-SerialNumber] <string[]> [-APIVersion <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Calls DELETE /deviceManagement/windowsAutopilotDeviceIdentities/{id} through MSGraphRequest.
Devices can be given by serial number, by Autopilot ID, or piped in from Get-MSGRAutopilotDevice.
This removes the Autopilot registration only. The Intune device and the Entra device object are
not touched; remove those separately if needed. If Graph refuses because the device is still
in use (for example still enrolled), the result shows Graph's reason.
Deregistration is processed in the background, so the device can take a few minutes to disappear
from Get-MSGRAutopilotDevice.
Because this cannot be undone (the device would need its hardware hash imported again), it asks
for confirmation by default. Use -Confirm:$false in scripts, and -WhatIf to preview.
Returns one result per device: SerialNumber, Id, Status (Removed, NotFound or Failed) and Error.
Requires the DeviceManagementServiceConfig.ReadWrite.All permission.

## Permissions

Choose the least privileged permission that works for you; use a higher one only if your app needs it for something else. These come from each API's page on Microsoft Learn.

**`DELETE /deviceManagement/windowsAutopilotDeviceIdentities/{id}`** ([Microsoft Learn](https://learn.microsoft.com/graph/api/intune-enrollment-windowsautopilotdeviceidentity-delete?view=graph-rest-1.0))

| Permission type | Least privileged permissions | Higher privileged permissions |
| --- | --- | --- |
| Delegated (work or school account) | DeviceManagementServiceConfig.ReadWrite.All | Not available. |
| Delegated (personal Microsoft account) | Not supported. | Not supported. |
| Application | DeviceManagementServiceConfig.ReadWrite.All | Not available. |

- Lookups by serial number are covered by the same permission.

## Parameters

| Parameter | Type | Required | Pipeline | Aliases | Description |
| --- | --- | --- | --- | --- | --- |
| `-SerialNumber` | String[] | Yes | By property name | `Serial`, `Device Serial Number` | Serial number (exact) of each device to deregister. Accepts pipeline input by property name, including CSVs with a 'Device Serial Number' column. |
| `-Id` | String[] | Yes | By property name |  | Autopilot device identity ID. Accepts pipeline input by property name, so objects from Get-MSGRAutopilotDevice can be piped in. |
| `-APIVersion` | String | No |  |  | v1.0 (default) or Beta. Allowed values: `v1.0`, `Beta`. |

## Examples

### Example 1: Deregister one device by serial number, after confirming

```powershell
Remove-MSGRAutopilotDevice -SerialNumber 'PF3ABCDE'
```

### Example 2: Show which devices with a group tag would be deregistered, without removing them

```powershell
Get-MSGRAutopilotDevice -GroupTag 'Retired' | Remove-MSGRAutopilotDevice -WhatIf
```

### Example 3: Deregister every serial in a CSV without prompting

```powershell
Import-Csv .\retired.csv | Remove-MSGRAutopilotDevice -Confirm:$false
```
