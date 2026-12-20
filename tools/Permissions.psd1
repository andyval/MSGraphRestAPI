# Microsoft Graph permissions for each command, copied from the Permissions section of each API's page on
# learn.microsoft.com (least privileged first). tools/Build-Docs.ps1 renders these into the docs pages, and
# Tests/Unit/Module.Tests.ps1 checks that every exported command has an entry.
# Each request: Request, Doc (learn.microsoft.com path under /graph/api/), optional Beta, Delegated, Personal,
# Application (each @(least, higher)), or a custom Header plus Rows (one 'a | b | c' string per row) table; optional Notes.
@{
    'Get-MSGRUser' = @(
        @{ Request = 'GET /users/{id}'; Doc = 'user-get'
           Delegated = @('User.Read', 'User.ReadWrite, User.ReadBasic.All, User.Read.All, User.ReadWrite.All, Directory.Read.All, Directory.ReadWrite.All')
           Personal = @('User.Read', 'User.ReadWrite')
           Application = @('User.Read.All', 'User.ReadWrite.All, Directory.Read.All, Directory.ReadWrite.All')
           Notes = @('*User.Read* only covers the signed-in user. To read other users, use *User.ReadBasic.All* (basic properties only) or *User.Read.All*.') }
        @{ Request = 'GET /users (-Filter, -Search)'; Doc = 'user-list'
           Delegated = @('User.ReadBasic.All', 'User.Read.All, User.ReadWrite.All, Directory.Read.All, Directory.ReadWrite.All')
           Application = @('User.Read.All', 'User.ReadWrite.All, Directory.Read.All, Directory.ReadWrite.All') }
    )
    'New-MSGRUser' = @(
        @{ Request = 'POST /users'; Doc = 'user-post-users'
           Delegated = @('User.Create', 'User.ReadWrite.All, Directory.ReadWrite.All')
           Application = @('User.Create', 'User.ReadWrite.All, Directory.ReadWrite.All')
           Notes = @('In delegated scenarios the signed-in user also needs an Entra role that can create users, such as User Administrator.') }
    )
    'Set-MSGRUser' = @(
        @{ Request = 'PATCH /users/{id}'; Doc = 'user-update'
           Delegated = @('User.ReadUpdate.All', 'User.ReadWrite.All, Directory.ReadWrite.All')
           Personal = @('User.ReadWrite', 'Not available.')
           Application = @('User.ReadUpdate.All', 'User.ReadWrite.All, Directory.ReadWrite.All')
           Notes = @(
               '`-Password`: *User-PasswordProfile.ReadWrite.All* is the least privileged permission to update **passwordProfile**.'
               '`-MobilePhone`: *User-Phone.ReadWrite.All* is the least privileged permission to update **mobilePhone** and **businessPhones**.'
               '`-AccountEnabled`: *User.EnableDisableAccount.All* + *User.Read.All* is the least privileged combination to update **accountEnabled**.'
               'Changing an administrator''s password, phone or enabled state in delegated scenarios needs a higher role, such as Privileged Authentication Administrator.'
           ) }
        @{ Request = 'POST /users/{id}/revokeSignInSessions (-RevokeSessions)'; Doc = 'user-revokesigninsessions'
           Delegated = @('User.RevokeSessions.All', 'AgentIdUser.ReadWrite.All, AgentIdUser.ReadWrite.IdentityParentedBy, Directory.ReadWrite.All, User.ReadWrite.All')
           Application = @('User.RevokeSessions.All', 'Not available.') }
    )
    'Remove-MSGRUser' = @(
        @{ Request = 'DELETE /users/{id}'; Doc = 'user-delete'
           Delegated = @('User.ReadWrite.All', 'Not available.')
           Application = @('User.ReadWrite.All', 'Not available.')
           Notes = @(
               'In delegated scenarios the signed-in user needs the User Administrator or Privileged Authentication Administrator role.'
               'To delete users who hold privileged admin roles in delegated scenarios, the app needs *Directory.AccessAsUser.All* and the signed-in user a higher admin role.'
           ) }
    )
    'Get-MSGRGroup' = @(
        @{ Request = 'GET /groups/{id}'; Doc = 'group-get'
           Delegated = @('Group-NestingSupport.ReadWrite.All', 'Directory.Read.All, Directory.ReadWrite.All, Group-PreferredDataLocation.ReadWrite.All, Group-XTenantIdentitySync.Read.All, Group.ManageProtection.All, Group.Read.All, Group.ReadBasic.All, Group.ReadWrite.All, GroupMember.Read.All')
           Application = @('Group-NestingSupport.ReadWrite.All', 'Directory.Read.All, Directory.ReadWrite.All, Group-PreferredDataLocation.ReadWrite.All, Group-XTenantIdentitySync.Read.All, Group.ManageProtection.All, Group.Read.All, Group.ReadBasic.All, Group.ReadWrite.All, GroupMember.Read.All') }
        @{ Request = 'GET /groups (-DisplayName, -Filter, -Search)'; Doc = 'group-list'
           Delegated = @('Group-NestingSupport.ReadWrite.All', 'Group.ReadBasic.All, Directory.Read.All, Directory.ReadWrite.All, Group-PreferredDataLocation.ReadWrite.All, Group.ManageProtection.All, Group.Read.All, Group.ReadWrite.All, GroupMember.Read.All')
           Application = @('Group-NestingSupport.ReadWrite.All', 'Group.ReadBasic.All, Directory.Read.All, Directory.ReadWrite.All, Group-PreferredDataLocation.ReadWrite.All, Group.ManageProtection.All, Group.Read.All, Group.ReadWrite.All, GroupMember.Read.All')
           Notes = @('Microsoft lists *Group-NestingSupport.ReadWrite.All* first. For read-only use, *Group.ReadBasic.All* or *GroupMember.Read.All* is enough to look groups up.') }
    )
    'Get-MSGRGroupMember' = @(
        @{ Request = 'GET /groups/{id}/members'; Doc = 'group-list-members'
           Delegated = @('GroupMember.ReadBasic.All', 'Directory.Read.All, Group.Read.All, Group.ReadBasic.All, Group.ReadWrite.All, GroupMember.Read.All, GroupMember.ReadWrite.All')
           Application = @('GroupMember.ReadBasic.All', 'Directory.Read.All, Group.Read.All, Group.ReadBasic.All, Group.ReadWrite.All, GroupMember.Read.All, GroupMember.ReadWrite.All')
           Notes = @('Members of groups with hidden membership are only returned in delegated scenarios to a user with a role such as User Administrator or Exchange Administrator.') }
        @{ Request = 'GET /groups/{id}/transitiveMembers (-Transitive)'; Doc = 'group-list-transitivemembers'
           Delegated = @('GroupMember.ReadBasic.All', 'Directory.Read.All, Group.Read.All, Group.ReadBasic.All, Group.ReadWrite.All, GroupMember.Read.All, GroupMember.ReadWrite.All')
           Application = @('GroupMember.ReadBasic.All', 'Directory.Read.All, Group.Read.All, Group.ReadBasic.All, Group.ReadWrite.All, GroupMember.Read.All, GroupMember.ReadWrite.All') }
    )
    'Add-MSGRGroupMember' = @(
        @{ Request = 'POST /groups/{id}/members/$ref'; Doc = 'group-post-members'
           Header = @('Member type', 'Delegated (work or school account)', 'Application')
           Rows = @(
               'User | GroupMember.ReadWrite.All | GroupMember.ReadWrite.All'
               'Group | GroupMember.ReadWrite.All | GroupMember.ReadWrite.All'
               'Device | GroupMember.ReadWrite.All and Device.Read.All | GroupMember.ReadWrite.All and Device.ReadWrite.All'
               'Service principal | GroupMember.ReadWrite.All and Application.ReadWrite.All | GroupMember.ReadWrite.All and Application.ReadWrite.All'
               'Organizational contact | GroupMember.ReadWrite.All and OrgContact.Read.All | GroupMember.ReadWrite.All and OrgContact.Read.All'
           )
           Notes = @(
               'Personal Microsoft accounts are not supported.'
               'In delegated scenarios the signed-in user also needs a role such as Groups Administrator, Identity Governance Administrator or User Administrator (these roles do not cover role-assignable groups).'
           ) }
    )
    'Remove-MSGRGroupMember' = @(
        @{ Request = 'DELETE /groups/{id}/members/{memberId}/$ref'; Doc = 'group-delete-members'
           Delegated = @('GroupMember.ReadWrite.All', 'Directory.ReadWrite.All, Group.ReadWrite.All')
           Application = @('GroupMember.ReadWrite.All', 'Directory.ReadWrite.All, Group.ReadWrite.All')
           Notes = @('In delegated scenarios the signed-in user also needs a role such as Groups Administrator, Identity Governance Administrator or User Administrator (these roles do not cover role-assignable groups).') }
    )
    'Get-MSGREntraDevice' = @(
        @{ Request = 'GET /devices/{id}'; Doc = 'device-get'
           Delegated = @('Device.Read.All', 'Directory.Read.All, Directory.ReadWrite.All')
           Application = @('Device.Read.All', 'Device.ReadWrite.All, Directory.Read.All, Directory.ReadWrite.All') }
        @{ Request = 'GET /devices (-DisplayName, -DeviceId, -Filter, -Search)'; Doc = 'device-list'
           Delegated = @('Device.Read.All', 'Directory.Read.All, Directory.ReadWrite.All')
           Application = @('Device.Read.All', 'Device.ReadWrite.All, Directory.Read.All, Directory.ReadWrite.All') }
    )
    'Remove-MSGREntraDevice' = @(
        @{ Request = 'DELETE /devices/{id}'; Doc = 'device-delete'
           Delegated = @('Directory.AccessAsUser.All', 'Not available.')
           Application = @('Device.ReadWrite.All', 'Not available.')
           Notes = @(
               'In delegated scenarios the signed-in user also needs the Intune Administrator, Windows 365 Administrator or Cloud Device Administrator role.'
               '`-DisplayName` first looks the device up with GET /devices (see [Get-MSGREntraDevice](get-msgrentradevice#permissions)); *Device.ReadWrite.All* covers that.'
           ) }
    )
    'Get-MSGRIntuneDevice' = @(
        @{ Request = 'GET /deviceManagement/managedDevices'; Doc = 'intune-devices-manageddevice-list'
           Delegated = @('DeviceManagementManagedDevices.Read.All', 'DeviceManagementManagedDevices.ReadWrite.All')
           Application = @('DeviceManagementManagedDevices.Read.All', 'DeviceManagementManagedDevices.ReadWrite.All')
           Notes = @('GET /deviceManagement/managedDevices/{id} (-ManagedDeviceId) needs the same permissions.') }
    )
    'Remove-MSGRIntuneDevice' = @(
        @{ Request = 'DELETE /deviceManagement/managedDevices/{id}'; Doc = 'intune-devices-manageddevice-delete'
           Delegated = @('DeviceManagementManagedDevices.ReadWrite.All', 'Not available.')
           Application = @('DeviceManagementManagedDevices.ReadWrite.All', 'Not available.')
           Notes = @('Lookups by name, serial number or Entra deviceId are covered by the same permission.') }
    )
    'Get-MSGRAutopilotDevice' = @(
        @{ Request = 'GET /deviceManagement/windowsAutopilotDeviceIdentities'; Doc = 'intune-enrollment-windowsautopilotdeviceidentity-list'
           Delegated = @('DeviceManagementServiceConfig.Read.All', 'DeviceManagementServiceConfig.ReadWrite.All')
           Application = @('DeviceManagementServiceConfig.Read.All', 'DeviceManagementServiceConfig.ReadWrite.All')
           Notes = @('GET /deviceManagement/windowsAutopilotDeviceIdentities/{id} (-Id) needs the same permissions.') }
    )
    'Import-MSGRAutopilotDevice' = @(
        @{ Request = 'POST /deviceManagement/importedWindowsAutopilotDeviceIdentities'; Doc = 'intune-enrollment-importedwindowsautopilotdeviceidentity-create'
           Delegated = @('DeviceManagementServiceConfig.ReadWrite.All', 'Not available.')
           Application = @('DeviceManagementServiceConfig.ReadWrite.All', 'Not available.')
           Notes = @('`-Wait` and `-WaitForProfile` also read the import status and the Autopilot record; *DeviceManagementServiceConfig.ReadWrite.All* covers those.') }
    )
    'Get-MSGRAutopilotImportStatus' = @(
        @{ Request = 'GET /deviceManagement/importedWindowsAutopilotDeviceIdentities'; Doc = 'intune-enrollment-importedwindowsautopilotdeviceidentity-list'
           Delegated = @('DeviceManagementServiceConfig.Read.All', 'DeviceManagementServiceConfig.ReadWrite.All')
           Application = @('DeviceManagementServiceConfig.Read.All', 'DeviceManagementServiceConfig.ReadWrite.All')
           Notes = @('GET /deviceManagement/importedWindowsAutopilotDeviceIdentities/{id} (-Id) needs the same permissions.') }
    )
    'Get-MSGRAutopilotProfileStatus' = @(
        @{ Request = 'GET beta /deviceManagement/windowsAutopilotDeviceIdentities'; Doc = 'intune-enrollment-windowsautopilotdeviceidentity-list'; Beta = $true
           Delegated = @('DeviceManagementServiceConfig.Read.All', 'DeviceManagementServiceConfig.ReadWrite.All')
           Application = @('DeviceManagementServiceConfig.Read.All', 'DeviceManagementServiceConfig.ReadWrite.All') }
    )
    'Remove-MSGRAutopilotDevice' = @(
        @{ Request = 'DELETE /deviceManagement/windowsAutopilotDeviceIdentities/{id}'; Doc = 'intune-enrollment-windowsautopilotdeviceidentity-delete'
           Delegated = @('DeviceManagementServiceConfig.ReadWrite.All', 'Not available.')
           Application = @('DeviceManagementServiceConfig.ReadWrite.All', 'Not available.')
           Notes = @('Lookups by serial number are covered by the same permission.') }
    )
}
