---
title: Get-MSGREntraDevice
parent: Commands
nav_order: 9
---

# Get-MSGREntraDevice
{: .no_toc }

Gets Entra ID (Azure AD) device objects. Replacement for Get-MgDevice.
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
Get-MSGREntraDevice [[-DisplayName] <string>] [-OperatingSystem <string>] [-Search <string>] [-Filter <string>] [-Property <string[]>] [-Top <int>] [-AdvancedQuery] [-APIVersion <string>] [<CommonParameters>]

Get-MSGREntraDevice -Id <string> [-Property <string[]>] [-APIVersion <string>] [<CommonParameters>]

Get-MSGREntraDevice -DeviceId <string> [-Property <string[]>] [-APIVersion <string>] [<CommonParameters>]
```

## Description

Calls GET /devices or GET /devices/{id} through MSGraphRequest.
Requires the Device.Read.All permission.
Note: Entra has two IDs per device. -Id is the directory object ID; -DeviceId is the
device ID that Intune shows as "Azure AD Device ID".

## Permissions

Choose the least privileged permission that works for you; use a higher one only if your app needs it for something else. These come from each API's page on Microsoft Learn.

**`GET /devices/{id}`** ([Microsoft Learn](https://learn.microsoft.com/graph/api/device-get?view=graph-rest-1.0))

| Permission type | Least privileged permissions | Higher privileged permissions |
| --- | --- | --- |
| Delegated (work or school account) | Device.Read.All | Directory.Read.All, Directory.ReadWrite.All |
| Delegated (personal Microsoft account) | Not supported. | Not supported. |
| Application | Device.Read.All | Device.ReadWrite.All, Directory.Read.All, Directory.ReadWrite.All |

**`GET /devices (-DisplayName, -DeviceId, -Filter, -Search)`** ([Microsoft Learn](https://learn.microsoft.com/graph/api/device-list?view=graph-rest-1.0))

| Permission type | Least privileged permissions | Higher privileged permissions |
| --- | --- | --- |
| Delegated (work or school account) | Device.Read.All | Directory.Read.All, Directory.ReadWrite.All |
| Delegated (personal Microsoft account) | Not supported. | Not supported. |
| Application | Device.Read.All | Device.ReadWrite.All, Directory.Read.All, Directory.ReadWrite.All |

## Parameters

| Parameter | Type | Required | Pipeline | Aliases | Description |
| --- | --- | --- | --- | --- | --- |
| `-Id` | String | Yes | By property name | `ObjectId` | Directory object ID. Accepts pipeline input by property name. |
| `-DeviceId` | String | Yes |  | `AzureADDeviceId` | The device's deviceId (Intune's azureADDeviceId). |
| `-DisplayName` | String | No |  | `Name`, `DeviceName` | Exact device name, or a name ending in '*' to match the start ('LAPTOP-*'). |
| `-OperatingSystem` | String | No |  |  | e.g. Windows, iOS, Android, MacMDM. |
| `-Search` | String | No |  |  | Finds devices whose name contains this text. |
| `-Filter` | String | No |  |  | Raw OData filter, e.g. "accountEnabled eq false" or "trustType eq 'AzureAd'". |
| `-Property` | String[] | No |  | `Select` | Properties to return ($select). |
| `-Top` | Int32 | No |  |  | Return at most this many devices. |
| `-AdvancedQuery` | Switch | No |  |  | Sends ConsistencyLevel: eventual with the filter (for endsWith, ne, not and similar). |
| `-APIVersion` | String | No |  |  | v1.0 (default) or Beta. Allowed values: `v1.0`, `Beta`. |

## Examples

### Example 1: Get an Entra device by its exact name

```powershell
Get-MSGREntraDevice -DisplayName 'LAPTOP-12345'
```

### Example 2: Get the Entra device that matches an Intune device

```powershell
Get-MSGREntraDevice -DeviceId (Get-MSGRIntuneDevice -DeviceName 'LAPTOP-12345').azureADDeviceId
```

### Example 3: List disabled Windows devices

```powershell
Get-MSGREntraDevice -OperatingSystem Windows -Filter "accountEnabled eq false"
```
