---
title: Remove-MSGREntraDevice
parent: Commands
nav_order: 10
---

# Remove-MSGREntraDevice
{: .no_toc }

Deletes device objects from Entra ID. Replacement for Remove-MgDevice.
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
Remove-MSGREntraDevice -Id <string> [-APIVersion <string>] [-WhatIf] [-Confirm] [<CommonParameters>]

Remove-MSGREntraDevice -DeviceId <string> [-APIVersion <string>] [-WhatIf] [-Confirm] [<CommonParameters>]

Remove-MSGREntraDevice [-DisplayName] <string> [-APIVersion <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## Description

Calls DELETE /devices/{id} (or /devices(deviceId='...')) through MSGraphRequest.
This deletes the Entra device object, which also removes it from every group and stops the
device from signing in to Entra ID. Deleted devices cannot be restored, so consider disabling
a device first if you are unsure.
Devices registered in Windows Autopilot usually have to be deregistered first
(Remove-MSGRAutopilotDevice); otherwise Entra refuses and the result shows Graph's reason.
Devices can be given by object ID, Entra deviceId, exact display name, or piped in from
Get-MSGREntraDevice. Objects piped from Get-MSGRIntuneDevice are matched by their azureADDeviceId.
Name lookups that match more than one device remove each match, with a separate confirmation for
each. Wildcards are not accepted; pipe devices from Get-MSGREntraDevice to remove many.
Asks for confirmation by default. Use -Confirm:$false in scripts, and -WhatIf to preview.
Returns one result per device: DisplayName, DeviceId, Id, Status (Removed, NotFound or Failed) and Error.
Requires Device.ReadWrite.All (application) or Directory.AccessAsUser.All (delegated). Delegated sign-in
also needs the Intune Administrator, Windows 365 Administrator or Cloud Device Administrator role.

## Permissions

Choose the least privileged permission that works for you; use a higher one only if your app needs it for something else. These come from each API's page on Microsoft Learn.

**`DELETE /devices/{id}`** ([Microsoft Learn](https://learn.microsoft.com/graph/api/device-delete?view=graph-rest-1.0))

| Permission type | Least privileged permissions | Higher privileged permissions |
| --- | --- | --- |
| Delegated (work or school account) | Directory.AccessAsUser.All | Not available. |
| Delegated (personal Microsoft account) | Not supported. | Not supported. |
| Application | Device.ReadWrite.All | Not available. |

- In delegated scenarios the signed-in user also needs the Intune Administrator, Windows 365 Administrator or Cloud Device Administrator role.
- `-DisplayName` first looks the device up with GET /devices (see [Get-MSGREntraDevice](get-msgrentradevice#permissions)); *Device.ReadWrite.All* covers that.

## Parameters

| Parameter | Type | Required | Pipeline | Aliases | Description |
| --- | --- | --- | --- | --- | --- |
| `-Id` | String | Yes | By property name | `ObjectId` | Directory object ID of the device. Accepts pipeline input by property name. |
| `-DeviceId` | String | Yes |  | `AzureADDeviceId` | The device's Entra deviceId (Intune's azureADDeviceId). Objects piped from Get-MSGRIntuneDevice are matched this way automatically. |
| `-DisplayName` | String | Yes |  | `Name`, `DeviceName` | Exact device name. |
| `-APIVersion` | String | No |  |  | v1.0 (default) or Beta. Allowed values: `v1.0`, `Beta`. |

## Examples

### Example 1: Delete an Entra device by name, after confirming

```powershell
Remove-MSGREntraDevice -DisplayName 'LAPTOP-12345'
```

### Example 2: Show which Entra device belongs to an Intune device and would be deleted

```powershell
Get-MSGRIntuneDevice -SerialNumber 'PF3ABCDE' | Remove-MSGREntraDevice -WhatIf
```

### Example 3: Delete every disabled device without prompting

```powershell
Get-MSGREntraDevice -Filter "accountEnabled eq false" | Remove-MSGREntraDevice -Confirm:$false
```
