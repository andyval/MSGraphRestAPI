---
title: Remove-MSGRIntuneDevice
parent: Commands
nav_order: 12
---

# Remove-MSGRIntuneDevice
{: .no_toc }

Deletes devices from Intune. Replacement for Remove-MgDeviceManagementManagedDevice.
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
Remove-MSGRIntuneDevice -ManagedDeviceId <string> [-APIVersion <string>] [-WhatIf] [-Confirm] [<CommonParameters>]

Remove-MSGRIntuneDevice [-DeviceName] <string> [-APIVersion <string>] [-WhatIf] [-Confirm] [<CommonParameters>]

Remove-MSGRIntuneDevice -SerialNumber <string> [-APIVersion <string>] [-WhatIf] [-Confirm] [<CommonParameters>]

Remove-MSGRIntuneDevice -AzureADDeviceId <string> [-APIVersion <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Calls DELETE /deviceManagement/managedDevices/{id} through MSGraphRequest.
This removes the device record from Intune. It does not wipe or retire the device; if the
device is still enrolled it will check in and come back. The Autopilot registration and the
Entra device object are not touched (see Remove-MSGRAutopilotDevice and Remove-MSGREntraDevice).
Devices can be given by Intune ID, exact device name, serial number, or piped in from
Get-MSGRIntuneDevice. Objects piped from Get-MSGREntraDevice are matched by their Entra deviceId.
Name and serial lookups that match more than one device remove each match, with a separate
confirmation for each. Wildcards are not accepted; to remove many devices, pipe them in from
Get-MSGRIntuneDevice so you can check the list first.
Asks for confirmation by default. Use -Confirm:$false in scripts, and -WhatIf to preview.
Returns one result per device: DeviceName, SerialNumber, Id, Status (Removed, NotFound or Failed) and Error.
Requires the DeviceManagementManagedDevices.ReadWrite.All permission.

## Permissions

Choose the least privileged permission that works for you; use a higher one only if your app needs it for something else. These come from each API's page on Microsoft Learn.

**`DELETE /deviceManagement/managedDevices/{id}`** ([Microsoft Learn](https://learn.microsoft.com/graph/api/intune-devices-manageddevice-delete?view=graph-rest-1.0))

| Permission type | Least privileged permissions | Higher privileged permissions |
| --- | --- | --- |
| Delegated (work or school account) | DeviceManagementManagedDevices.ReadWrite.All | Not available. |
| Delegated (personal Microsoft account) | Not supported. | Not supported. |
| Application | DeviceManagementManagedDevices.ReadWrite.All | Not available. |

- Lookups by name, serial number or Entra deviceId are covered by the same permission.

## Parameters

| Parameter | Type | Required | Pipeline | Aliases | Description |
| --- | --- | --- | --- | --- | --- |
| `-ManagedDeviceId` | String | Yes | By property name | `Id` | Intune device ID. Accepts pipeline input by property name (id). |
| `-DeviceName` | String | Yes |  |  | Exact device name. |
| `-SerialNumber` | String | Yes |  | `Serial` | Exact serial number. |
| `-AzureADDeviceId` | String | Yes |  |  | The Entra deviceId of the device. Objects piped from Get-MSGREntraDevice are matched this way automatically. |
| `-APIVersion` | String | No |  |  | v1.0 (default) or Beta. Allowed values: `v1.0`, `Beta`. |

## Examples

### Example 1: Delete a device from Intune by name, after confirming

```powershell
Remove-MSGRIntuneDevice -DeviceName 'LAPTOP-12345'
```

### Example 2: Show which stale devices would be deleted, without deleting them

```powershell
Get-MSGRIntuneDevice -Filter "lastSyncDateTime le 2026-06-01T00:00:00Z" | Remove-MSGRIntuneDevice -WhatIf
```

### Example 3: Delete a device by serial number without prompting

```powershell
Remove-MSGRIntuneDevice -SerialNumber 'PF3ABCDE' -Confirm:$false
```
