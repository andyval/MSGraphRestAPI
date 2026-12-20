---
title: Get-MSGRIntuneDevice
parent: Commands
nav_order: 11
---

# Get-MSGRIntuneDevice
{: .no_toc }

Gets Intune managed devices. Replacement for Get-MgDeviceManagementManagedDevice.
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
Get-MSGRIntuneDevice [[-DeviceName] <string>] [-SerialNumber <string>] [-UserPrincipalName <string>] [-AzureADDeviceId <string>] [-OperatingSystem <string>] [-Filter <string>] [-Property <string[]>] [-Top <int>] [-APIVersion <string>] [<CommonParameters>]

Get-MSGRIntuneDevice -ManagedDeviceId <string> [-Property <string[]>] [-APIVersion <string>] [<CommonParameters>]
```

## Description

Calls GET /deviceManagement/managedDevices through MSGraphRequest.
Requires the DeviceManagementManagedDevices.Read.All permission.
The parameters are combined with 'and', so -UserPrincipalName with -OperatingSystem returns
that user's devices on that platform.

## Permissions

Choose the least privileged permission that works for you; use a higher one only if your app needs it for something else. These come from each API's page on Microsoft Learn.

**`GET /deviceManagement/managedDevices`** ([Microsoft Learn](https://learn.microsoft.com/graph/api/intune-devices-manageddevice-list?view=graph-rest-1.0))

| Permission type | Least privileged permissions | Higher privileged permissions |
| --- | --- | --- |
| Delegated (work or school account) | DeviceManagementManagedDevices.Read.All | DeviceManagementManagedDevices.ReadWrite.All |
| Delegated (personal Microsoft account) | Not supported. | Not supported. |
| Application | DeviceManagementManagedDevices.Read.All | DeviceManagementManagedDevices.ReadWrite.All |

- GET /deviceManagement/managedDevices/{id} (-ManagedDeviceId) needs the same permissions.

## Parameters

| Parameter | Type | Required | Pipeline | Aliases | Description |
| --- | --- | --- | --- | --- | --- |
| `-ManagedDeviceId` | String | Yes | By property name | `Id` | Intune device ID. Accepts pipeline input by property name (Id). |
| `-DeviceName` | String | No |  | `Name` | Exact device name, or a name ending in '*' to match the start ('LAPTOP-*'). |
| `-SerialNumber` | String | No |  | `Serial` | Device serial number. |
| `-UserPrincipalName` | String | No |  | `UPN` | Primary user's UPN. |
| `-AzureADDeviceId` | String | No |  |  | The Entra deviceId of the device. |
| `-OperatingSystem` | String | No |  |  | e.g. Windows, iOS, Android, macOS. |
| `-Filter` | String | No |  |  | Raw OData filter, e.g. "complianceState eq 'noncompliant'". |
| `-Property` | String[] | No |  | `Select` | Properties to return ($select). |
| `-Top` | Int32 | No |  |  | Return at most this many devices. |
| `-APIVersion` | String | No |  |  | v1.0 (default) or Beta. Beta returns extra properties such as hardware details. Allowed values: `v1.0`, `Beta`. |

## Examples

### Example 1: Get an Intune device by its exact name

```powershell
Get-MSGRIntuneDevice -DeviceName 'LAPTOP-12345'
```

### Example 2: Find an Intune device by serial number

```powershell
Get-MSGRIntuneDevice -SerialNumber 'PF3ABCDE'
```

### Example 3: List a user's Windows devices

```powershell
Get-MSGRIntuneDevice -UserPrincipalName jane.doe@contoso.com -OperatingSystem Windows
```

### Example 4: List noncompliant devices with only a few properties

```powershell
Get-MSGRIntuneDevice -Filter "complianceState eq 'noncompliant'" -Property deviceName,userPrincipalName,lastSyncDateTime
```
