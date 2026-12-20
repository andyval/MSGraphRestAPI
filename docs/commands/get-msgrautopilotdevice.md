---
title: Get-MSGRAutopilotDevice
parent: Commands
nav_order: 13
---

# Get-MSGRAutopilotDevice
{: .no_toc }

Gets Windows Autopilot device identities.
Replacement for Get-MgDeviceManagementWindowsAutopilotDeviceIdentity.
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
Get-MSGRAutopilotDevice [[-SerialNumber] <string>] [-GroupTag <string>] [-Filter <string>] [-Top <int>] [-APIVersion <string>] [<CommonParameters>]

Get-MSGRAutopilotDevice -Id <string> [-APIVersion <string>] [<CommonParameters>]
```

## Description

Calls GET /deviceManagement/windowsAutopilotDeviceIdentities through MSGraphRequest.
Requires the DeviceManagementServiceConfig.Read.All permission.
The Autopilot API only supports contains() filters on a few properties, so serial number is
filtered by Graph and the group tag is filtered locally after download.

## Parameters

| Parameter | Type | Required | Pipeline | Aliases | Description |
| --- | --- | --- | --- | --- | --- |
| `-Id` | String | Yes | By property name |  | Autopilot device identity ID. Accepts pipeline input by property name. |
| `-SerialNumber` | String | No |  | `Serial` | Serial number. Exact match by default; use '*' wildcards for partial matches ('PF3*'). |
| `-GroupTag` | String | No |  | `OrderIdentifier` | Group tag (order identifier). Exact match by default; '*' wildcards are allowed ('Kiosk*'). |
| `-Filter` | String | No |  |  | Raw OData filter passed to Graph, e.g. "contains(model,'Surface')". |
| `-Top` | Int32 | No |  |  | Return at most this many devices. |
| `-APIVersion` | String | No |  |  | v1.0 (default) or Beta. Allowed values: `v1.0`, `Beta`. |

## Examples

### Example 1: Find an Autopilot device by serial number

```powershell
Get-MSGRAutopilotDevice -SerialNumber 'PF3ABCDE'
```

### Example 2: List Autopilot devices with a group tag

```powershell
Get-MSGRAutopilotDevice -GroupTag 'Kiosk'
```

### Example 3: Count Autopilot devices per group tag

```powershell
Get-MSGRAutopilotDevice | Group-Object groupTag | Select-Object Name, Count
```
