# MSGraphRestAPI

[![Tests](https://github.com/andyval/MSGraphRestAPI/actions/workflows/test.yml/badge.svg)](https://github.com/andyval/MSGraphRestAPI/actions/workflows/test.yml)

Everyday Microsoft Graph lookups for Entra ID and Intune, built on plain REST calls through
[MSGraphRequest](https://github.com/MSEndpointMgr/MSGraphRequest). No Microsoft.Graph SDK, no
assembly conflicts, nothing to keep in version sync.

**Documentation:** https://andyval.github.io/MSGraphRestAPI/

## Commands

| Command | Replaces | Graph endpoint |
| --- | --- | --- |
| `Get-MSGRUser` | `Get-MgUser` | `/users` |
| `New-MSGRUser` | `New-MgUser` | `POST /users` |
| `Set-MSGRUser` | `Update-MgUser`, `Revoke-MgUserSignInSession` | `PATCH /users/{id}` |
| `Remove-MSGRUser` | `Remove-MgUser` | `DELETE /users/{id}` |
| `Get-MSGRGroup` | `Get-MgGroup` | `/groups` |
| `Get-MSGRGroupMember` | `Get-MgGroupMember` | `/groups/{id}/members` |
| `Add-MSGRGroupMember` | `New-MgGroupMember` | `POST /groups/{id}/members/$ref` |
| `Remove-MSGRGroupMember` | `Remove-MgGroupMemberByRef` | `DELETE /groups/{id}/members/{memberId}/$ref` |
| `Get-MSGREntraDevice` | `Get-MgDevice` | `/devices` |
| `Remove-MSGREntraDevice` | `Remove-MgDevice` | `DELETE /devices/{id}` |
| `Get-MSGRIntuneDevice` | `Get-MgDeviceManagementManagedDevice` | `/deviceManagement/managedDevices` |
| `Remove-MSGRIntuneDevice` | `Remove-MgDeviceManagementManagedDevice` | `DELETE /deviceManagement/managedDevices/{id}` |
| `Get-MSGRAutopilotDevice` | `Get-MgDeviceManagementWindowsAutopilotDeviceIdentity` | `/deviceManagement/windowsAutopilotDeviceIdentities` |
| `Import-MSGRAutopilotDevice` (alias `Add-MSGRAutopilotDevice`) | `New-MgDeviceManagementImportedWindowsAutopilotDeviceIdentity` | `POST /deviceManagement/importedWindowsAutopilotDeviceIdentities` |
| `Get-MSGRAutopilotImportStatus` | `Get-MgDeviceManagementImportedWindowsAutopilotDeviceIdentity` | `/deviceManagement/importedWindowsAutopilotDeviceIdentities` |
| `Get-MSGRAutopilotProfileStatus` | (beta only) | `beta/deviceManagement/windowsAutopilotDeviceIdentities` |
| `Remove-MSGRAutopilotDevice` | `Remove-MgDeviceManagementWindowsAutopilotDeviceIdentity` | `DELETE /deviceManagement/windowsAutopilotDeviceIdentities/{id}` |

Every command takes `-Property` (`$select`), `-Top`, `-APIVersion v1.0|Beta` and `-Verbose`
(shows the exact request URL). Run `Get-Help <command> -Examples` for more.

## Install

```powershell
Install-Module MSGraphRequest -Scope CurrentUser
Install-Module MSGraphRestAPI -Scope CurrentUser
Import-Module MSGraphRestAPI
```

## Connect

Sign in with MSGraphRequest, then use the MSGR commands:

```powershell
Connect-MSGraphRequest -TenantId contoso.onmicrosoft.com            # interactive
Connect-MSGraphRequest -TenantId $tenant -ClientId $app -ClientSecret $secret   # app registration
```

See `Get-Help Connect-MSGraphRequest -Full` for device code, certificate and managed identity sign-in.

## Examples

```powershell
Get-MSGRUser -UserId jane.doe@contoso.com
Get-MSGRUser -Search 'jane' -Property id,displayName,userPrincipalName

Get-MSGRGroup -DisplayName 'SG-Intune-Pilot'
Get-MSGRGroup -DisplayName 'SG-Intune-*'                 # starts with
Get-MSGRGroup -Search 'autopilot'                          # name contains
Get-MSGRGroup -DisplayName 'SG-Intune-Pilot' | Get-MSGRGroupMember -MemberType device

Get-MSGREntraDevice -DisplayName 'LAPTOP-12345'
Get-MSGRIntuneDevice -SerialNumber 'PF3ABCDE'
Get-MSGRIntuneDevice -UserPrincipalName jane.doe@contoso.com -OperatingSystem Windows
Get-MSGRAutopilotDevice -GroupTag 'Kiosk'

Import-Csv .\hashes.csv | Import-MSGRAutopilotDevice -GroupTag 'Kiosk' -WaitForProfile
Get-MSGRAutopilotProfileStatus -SerialNumber 'PF3ABCDE' -Wait
Get-MSGRAutopilotImportStatus -SerialNumber 'PF3ABCDE'
```

## Permissions

| Command | Minimum Graph permission |
| --- | --- |
| Users | `User.Read.All` |
| Creating, changing or deleting users | `User.ReadWrite.All` (plus `User-PasswordProfile.ReadWrite.All` to reset passwords, `User.RevokeSessions.All` to revoke sessions) |
| Groups and members | `GroupMember.Read.All` |
| Adding or removing group members | `GroupMember.ReadWrite.All` |
| Entra devices | `Device.Read.All` |
| Deleting Entra devices | `Device.ReadWrite.All` (delegated: a role such as Cloud Device Administrator) |
| Intune devices | `DeviceManagementManagedDevices.Read.All` |
| Deleting Intune devices | `DeviceManagementManagedDevices.ReadWrite.All` |
| Autopilot devices and import status | `DeviceManagementServiceConfig.Read.All` |
| Autopilot import and removal | `DeviceManagementServiceConfig.ReadWrite.All` |

## Notes

- Results are paged automatically, so a query without `-Top` returns everything that matches.
- `-Search`, and filters such as `endsWith`, `ne` or `not`, need Graph's "advanced query" mode.
  The commands turn it on for `-Search`; add `-AdvancedQuery` when you write such a `-Filter` yourself.
- Name parameters accept an exact name or a trailing `*` (starts with). Use `-Search` for "contains".
- Failed lookups (for example a user that does not exist) show a warning from MSGraphRequest and return nothing.

## Layout

```
MSGraphRestAPI/       the module (copy this folder to your Modules folder)
  Private/            shared helpers (request builder, OData escaping)
  Public/Users  Public/Groups  Public/Devices  Public/Intune
docs/                 GitHub Pages site (just-the-docs)
tools/Build-Docs.ps1  regenerates docs/commands from each command's help
```

To add a command, drop a `Get-MSGR<Thing>.ps1` file in the right Public folder, call
`Invoke-MSGRGetRequest`, add its name to `FunctionsToExport` in the .psd1, and run
`./tools/Build-Docs.ps1`.

## Tests

```powershell
Install-Module Pester -MinimumVersion 5.5 -Scope CurrentUser -SkipPublisherCheck
./Tests/Invoke-MSGRTests.ps1            # mocked unit tests: no sign-in, never calls Graph
```

The unit tests run on Windows PowerShell 5.1 and PowerShell 7 on every push.

To also run read-only checks against your own tenant, copy `Tests/Live/Live.settings.example.json` to
`Tests/Live/Live.settings.local.json` (git ignores it), fill in names from your tenant, then:

```powershell
Connect-MSGraphRequest
./Tests/Invoke-MSGRTests.ps1 -Live
```

No credentials are stored anywhere: the live tests use the connection you just made.

The live tests can also run in GitHub Actions (**Live tests** workflow, started by hand) using an app
registration with a federated credential, so no secret is stored in GitHub. Setup steps are at the
top of `.github/workflows/live-tests.yml`.

## Releasing a new version

1. Bump `ModuleVersion` in `MSGraphRestAPI/MSGraphRestAPI.psd1`, add a section for it at the top of
   `ReleaseNotes` in the same file (the PowerShell Gallery shows these), and push.
2. Tag the commit with the same version and push the tag:

   ```powershell
   git tag v0.3.0
   git push origin v0.3.0
   ```

The **Publish to PowerShell Gallery** workflow checks the tag matches the manifest, publishes the module
with the `PSGALLERY_API_KEY` repository secret, and creates a GitHub release.
