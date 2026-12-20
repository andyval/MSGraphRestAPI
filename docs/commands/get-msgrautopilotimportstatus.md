---
title: Get-MSGRAutopilotImportStatus
parent: Commands
nav_order: 15
---

# Get-MSGRAutopilotImportStatus
{: .no_toc }

Gets the import status of Windows Autopilot devices uploaded with Import-MSGRAutopilotDevice.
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
Get-MSGRAutopilotImportStatus [[-SerialNumber] <string>] [-ImportStatus <string>] [-APIVersion <string>] [<CommonParameters>]

Get-MSGRAutopilotImportStatus -Id <string> [-ImportStatus <string>] [-APIVersion <string>] [<CommonParameters>]
```

## Description

Calls GET /deviceManagement/importedWindowsAutopilotDeviceIdentities through MSGraphRequest and
returns one status object per import record: SerialNumber, GroupTag, ImportStatus
(unknown, pending, partial, complete or error), ErrorCode, ErrorName and Id.
Import records stay until they are removed, so a serial number can have more than one.
Once an import is complete the device shows up in Get-MSGRAutopilotDevice, usually within a few minutes.
Requires the DeviceManagementServiceConfig.Read.All permission.

## Permissions

Choose the least privileged permission that works for you; use a higher one only if your app needs it for something else. These come from each API's page on Microsoft Learn.

**`GET /deviceManagement/importedWindowsAutopilotDeviceIdentities`** ([Microsoft Learn](https://learn.microsoft.com/graph/api/intune-enrollment-importedwindowsautopilotdeviceidentity-list?view=graph-rest-1.0))

| Permission type | Least privileged permissions | Higher privileged permissions |
| --- | --- | --- |
| Delegated (work or school account) | DeviceManagementServiceConfig.Read.All | DeviceManagementServiceConfig.ReadWrite.All |
| Delegated (personal Microsoft account) | Not supported. | Not supported. |
| Application | DeviceManagementServiceConfig.Read.All | DeviceManagementServiceConfig.ReadWrite.All |

- GET /deviceManagement/importedWindowsAutopilotDeviceIdentities/{id} (-Id) needs the same permissions.

## Parameters

| Parameter | Type | Required | Pipeline | Aliases | Description |
| --- | --- | --- | --- | --- | --- |
| `-SerialNumber` | String | No | Value, By property name | `Serial`, `Device Serial Number` | Serial number to check. '*' wildcards are allowed. Accepts pipeline input by property name. |
| `-Id` | String | Yes | By property name |  | ID of the import record, as returned by Import-MSGRAutopilotDevice. |
| `-ImportStatus` | String | No |  |  | Only return records with this status. Allowed values: `unknown`, `pending`, `partial`, `complete`, `error`. |
| `-APIVersion` | String | No |  |  | v1.0 (default) or Beta. Allowed values: `v1.0`, `Beta`. |

## Examples

### Example 1: Check the import status of one device

```powershell
Get-MSGRAutopilotImportStatus -SerialNumber 'PF3ABCDE'
```

### Example 2: List every import that failed, with its error

```powershell
Get-MSGRAutopilotImportStatus -ImportStatus error
```

### Example 3: Check the status of every device in a hardware hash CSV

```powershell
Import-Csv .\hashes.csv | Get-MSGRAutopilotImportStatus
```
