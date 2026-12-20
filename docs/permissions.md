---
title: Permissions
nav_order: 4
---

# Permissions

The least privileged Microsoft Graph permission for each command, from the API pages on Microsoft Learn. Each command's page has the full table, with higher privileged options and any Entra roles needed for delegated sign-in.

Personal Microsoft accounts are not supported by any of these commands except where a command's page says so.

| Command | Request | Delegated (work or school account) | Application |
| --- | --- | --- | --- |
| [Get-MSGRUser](commands/get-msgruser#permissions) | `GET /users/{id}` | User.Read | User.Read.All |
| [Get-MSGRUser](commands/get-msgruser#permissions) | `GET /users (-Filter, -Search)` | User.ReadBasic.All | User.Read.All |
| [New-MSGRUser](commands/new-msgruser#permissions) | `POST /users` | User.Create | User.Create |
| [Set-MSGRUser](commands/set-msgruser#permissions) | `PATCH /users/{id}` | User.ReadUpdate.All | User.ReadUpdate.All |
| [Set-MSGRUser](commands/set-msgruser#permissions) | `POST /users/{id}/revokeSignInSessions (-RevokeSessions)` | User.RevokeSessions.All | User.RevokeSessions.All |
| [Remove-MSGRUser](commands/remove-msgruser#permissions) | `DELETE /users/{id}` | User.ReadWrite.All | User.ReadWrite.All |
| [Get-MSGRGroup](commands/get-msgrgroup#permissions) | `GET /groups/{id}` | Group-NestingSupport.ReadWrite.All | Group-NestingSupport.ReadWrite.All |
| [Get-MSGRGroup](commands/get-msgrgroup#permissions) | `GET /groups (-DisplayName, -Filter, -Search)` | Group-NestingSupport.ReadWrite.All | Group-NestingSupport.ReadWrite.All |
| [Get-MSGRGroupMember](commands/get-msgrgroupmember#permissions) | `GET /groups/{id}/members` | GroupMember.ReadBasic.All | GroupMember.ReadBasic.All |
| [Get-MSGRGroupMember](commands/get-msgrgroupmember#permissions) | `GET /groups/{id}/transitiveMembers (-Transitive)` | GroupMember.ReadBasic.All | GroupMember.ReadBasic.All |
| [Add-MSGRGroupMember](commands/add-msgrgroupmember#permissions) | `POST /groups/{id}/members/$ref` | GroupMember.ReadWrite.All (more for some member types) | GroupMember.ReadWrite.All (more for some member types) |
| [Remove-MSGRGroupMember](commands/remove-msgrgroupmember#permissions) | `DELETE /groups/{id}/members/{memberId}/$ref` | GroupMember.ReadWrite.All | GroupMember.ReadWrite.All |
| [Get-MSGREntraDevice](commands/get-msgrentradevice#permissions) | `GET /devices/{id}` | Device.Read.All | Device.Read.All |
| [Get-MSGREntraDevice](commands/get-msgrentradevice#permissions) | `GET /devices (-DisplayName, -DeviceId, -Filter, -Search)` | Device.Read.All | Device.Read.All |
| [Remove-MSGREntraDevice](commands/remove-msgrentradevice#permissions) | `DELETE /devices/{id}` | Directory.AccessAsUser.All | Device.ReadWrite.All |
| [Get-MSGRIntuneDevice](commands/get-msgrintunedevice#permissions) | `GET /deviceManagement/managedDevices` | DeviceManagementManagedDevices.Read.All | DeviceManagementManagedDevices.Read.All |
| [Remove-MSGRIntuneDevice](commands/remove-msgrintunedevice#permissions) | `DELETE /deviceManagement/managedDevices/{id}` | DeviceManagementManagedDevices.ReadWrite.All | DeviceManagementManagedDevices.ReadWrite.All |
| [Get-MSGRAutopilotDevice](commands/get-msgrautopilotdevice#permissions) | `GET /deviceManagement/windowsAutopilotDeviceIdentities` | DeviceManagementServiceConfig.Read.All | DeviceManagementServiceConfig.Read.All |
| [Import-MSGRAutopilotDevice](commands/import-msgrautopilotdevice#permissions) | `POST /deviceManagement/importedWindowsAutopilotDeviceIdentities` | DeviceManagementServiceConfig.ReadWrite.All | DeviceManagementServiceConfig.ReadWrite.All |
| [Get-MSGRAutopilotImportStatus](commands/get-msgrautopilotimportstatus#permissions) | `GET /deviceManagement/importedWindowsAutopilotDeviceIdentities` | DeviceManagementServiceConfig.Read.All | DeviceManagementServiceConfig.Read.All |
| [Get-MSGRAutopilotProfileStatus](commands/get-msgrautopilotprofilestatus#permissions) | `GET beta /deviceManagement/windowsAutopilotDeviceIdentities` | DeviceManagementServiceConfig.Read.All | DeviceManagementServiceConfig.Read.All |
| [Remove-MSGRAutopilotDevice](commands/remove-msgrautopilotdevice#permissions) | `DELETE /deviceManagement/windowsAutopilotDeviceIdentities/{id}` | DeviceManagementServiceConfig.ReadWrite.All | DeviceManagementServiceConfig.ReadWrite.All |
