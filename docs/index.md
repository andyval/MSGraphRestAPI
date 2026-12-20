---
title: Home
layout: home
nav_order: 1
---

# MSGraphRestAPI
{: .fs-9 }

Everyday Microsoft Graph lookups for Entra ID and Intune, built on plain REST calls.
{: .fs-6 .fw-300 }

[Get started](getting-started){: .btn .btn-primary .fs-5 .mb-4 .mb-md-0 .mr-2 }
[View on GitHub](https://github.com/andyval/MSGraphRestAPI){: .btn .fs-5 .mb-4 .mb-md-0 }

---

The Microsoft.Graph PowerShell SDK is huge, split into dozens of submodules that have to stay on
matching versions, and updates regularly break scripts. MSGraphRestAPI takes a different approach:
each command builds a Graph REST request and sends it through
[MSGraphRequest](https://github.com/MSEndpointMgr/MSGraphRequest), which handles sign-in, paging
and throttling. There are no SDK assemblies to load and nothing to keep in sync.

## Commands

| Command | Replaces | What it gets |
| --- | --- | --- |
| [Get-MSGRUser](commands/get-msgruser) | `Get-MgUser` | Entra ID users |
| [New-MSGRUser](commands/new-msgruser) | `New-MgUser` | Creates users, with a generated password if you want one |
| [Set-MSGRUser](commands/set-msgruser) | `Update-MgUser` | Updates users, blocks sign-in, resets passwords, revokes sessions |
| [Remove-MSGRUser](commands/remove-msgruser) | `Remove-MgUser` | Deletes users (restorable for 30 days) |
| [Get-MSGRGroup](commands/get-msgrgroup) | `Get-MgGroup` | Entra ID groups, by ID or name |
| [Get-MSGRGroupMember](commands/get-msgrgroupmember) | `Get-MgGroupMember` | Members of a group |
| [Add-MSGRGroupMember](commands/add-msgrgroupmember) | `New-MgGroupMember` | Adds users or devices to a group |
| [Remove-MSGRGroupMember](commands/remove-msgrgroupmember) | `Remove-MgGroupMemberByRef` | Removes users or devices from a group |
| [Get-MSGREntraDevice](commands/get-msgrentradevice) | `Get-MgDevice` | Entra ID device objects |
| [Remove-MSGREntraDevice](commands/remove-msgrentradevice) | `Remove-MgDevice` | Deletes Entra ID device objects |
| [Get-MSGRIntuneDevice](commands/get-msgrintunedevice) | `Get-MgDeviceManagementManagedDevice` | Intune managed devices |
| [Remove-MSGRIntuneDevice](commands/remove-msgrintunedevice) | `Remove-MgDeviceManagementManagedDevice` | Deletes devices from Intune |
| [Get-MSGRAutopilotDevice](commands/get-msgrautopilotdevice) | `Get-MgDeviceManagementWindowsAutopilotDeviceIdentity` | Windows Autopilot devices |
| [Import-MSGRAutopilotDevice](commands/import-msgrautopilotdevice) (alias `Add-MSGRAutopilotDevice`) | `New-MgDeviceManagementImportedWindowsAutopilotDeviceIdentity` | Imports devices into Autopilot from a hardware hash |
| [Get-MSGRAutopilotImportStatus](commands/get-msgrautopilotimportstatus) | `Get-MgDeviceManagementImportedWindowsAutopilotDeviceIdentity` | Import status of uploaded hashes |
| [Get-MSGRAutopilotProfileStatus](commands/get-msgrautopilotprofilestatus) | (beta only, no v1.0 cmdlet) | Whether a deployment profile is assigned, with an option to wait |
| [Remove-MSGRAutopilotDevice](commands/remove-msgrautopilotdevice) | `Remove-MgDeviceManagementWindowsAutopilotDeviceIdentity` | Deregisters devices from Autopilot |

## Quick example

```powershell
Import-Module MSGraphRestAPI
Connect-MSGraphRequest -TenantId contoso.onmicrosoft.com

Get-MSGRUser -UserId jane.doe@contoso.com
Get-MSGRGroup -DisplayName 'SG-Intune-Pilot' | Get-MSGRGroupMember -MemberType device
Get-MSGRIntuneDevice -SerialNumber 'PF3ABCDE'
Import-Csv .\hashes.csv | Import-MSGRAutopilotDevice -GroupTag 'Kiosk' -WaitForProfile
```
