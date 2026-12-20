---
title: Getting started
nav_order: 2
---

# Getting started
{: .no_toc }

<details open markdown="block">
  <summary>
    On this page
  </summary>
  {: .text-delta }
1. TOC
{:toc}
</details>

## Requirements

- Windows PowerShell 5.1 or PowerShell 7
- [MSGraphRequest](https://www.powershellgallery.com/packages/MSGraphRequest) 2.0.0 or later

## Install

From the PowerShell Gallery:

```powershell
Install-Module MSGraphRequest -Scope CurrentUser
Install-Module MSGraphRestAPI -Scope CurrentUser
Import-Module MSGraphRestAPI
Get-Command -Module MSGraphRestAPI
```

To use a copy from GitHub instead, copy the `MSGraphRestAPI` folder from the repository into one of your module folders:

| PowerShell | Folder |
| --- | --- |
| PowerShell 7 | `$HOME\Documents\PowerShell\Modules\MSGraphRestAPI` |
| Windows PowerShell 5.1 | `$HOME\Documents\WindowsPowerShell\Modules\MSGraphRestAPI` |

## Sign in

MSGraphRestAPI uses the connection made by MSGraphRequest, so sign in with `Connect-MSGraphRequest` first.

```powershell
# Interactive sign-in
Connect-MSGraphRequest -TenantId contoso.onmicrosoft.com

# App registration with a client secret (unattended scripts)
Connect-MSGraphRequest -TenantId $TenantId -ClientId $ClientId -ClientSecret $ClientSecret
```

Run `Get-Help Connect-MSGraphRequest -Full` for device code, certificate and managed identity sign-in.
The token is refreshed automatically while you work.

## Permissions

Grant these Microsoft Graph permissions (delegated or application) to the account or app registration you sign in with.

| Commands | Minimum permission |
| --- | --- |
| Get-MSGRUser | `User.Read.All` |
| New-MSGRUser, Set-MSGRUser, Remove-MSGRUser | `User.ReadWrite.All` |
| Set-MSGRUser -Password | `User-PasswordProfile.ReadWrite.All` (or a role such as User Administrator) |
| Set-MSGRUser -RevokeSessions | `User.RevokeSessions.All` |
| Get-MSGRGroup, Get-MSGRGroupMember | `GroupMember.Read.All` |
| Add-MSGRGroupMember, Remove-MSGRGroupMember | `GroupMember.ReadWrite.All` |
| Get-MSGREntraDevice | `Device.Read.All` |
| Remove-MSGREntraDevice | `Device.ReadWrite.All` (delegated: a role such as Cloud Device Administrator) |
| Get-MSGRIntuneDevice | `DeviceManagementManagedDevices.Read.All` |
| Remove-MSGRIntuneDevice | `DeviceManagementManagedDevices.ReadWrite.All` |
| Get-MSGRAutopilotDevice, Get-MSGRAutopilotImportStatus, Get-MSGRAutopilotProfileStatus | `DeviceManagementServiceConfig.Read.All` |
| Import-MSGRAutopilotDevice, Remove-MSGRAutopilotDevice | `DeviceManagementServiceConfig.ReadWrite.All` |

## Things that work the same everywhere

- **Paging is automatic.** A query without `-Top` returns every match.
- **`-Property`** picks the properties to return (Graph's `$select`).
- **`-APIVersion Beta`** switches to the beta endpoint, which often returns more properties.
- **`-Verbose`** shows the exact Graph URL each command calls, which is handy when a filter doesn't do what you expect.
- **Names:** name parameters take an exact name, or a name ending in `*` to match the start (`'LAPTOP-*'`). Use `-Search` to match text anywhere in a name.
- **Advanced queries:** `-Search`, and filters using `endsWith`, `ne` or `not`, need Graph's advanced query mode. The commands turn it on for `-Search`; add `-AdvancedQuery` when you write such a `-Filter` yourself.
- **Not found:** a lookup that fails, such as a user that doesn't exist, shows a warning from MSGraphRequest and returns nothing.
