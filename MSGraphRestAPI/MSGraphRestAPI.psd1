@{
    RootModule           = 'MSGraphRestAPI.psm1'
    ModuleVersion        = '0.4.0'
    GUID                 = '72a86c1b-9094-49a6-8be1-ace8ac8baba6'
    Author               = 'Andy'
    Description          = 'Common Microsoft Graph commands (Entra users, groups, devices, Intune and Autopilot devices) built on plain REST calls through MSGraphRequest, without the Microsoft.Graph SDK.'
    PowerShellVersion    = '5.1'
    CompatiblePSEditions = @('Desktop', 'Core')
    RequiredModules      = @(
        @{ ModuleName = 'MSGraphRequest'; ModuleVersion = '2.0.0' }
    )
    FunctionsToExport    = @(
        'Get-MSGRUser'
        'New-MSGRUser'
        'Set-MSGRUser'
        'Remove-MSGRUser'
        'Get-MSGRGroup'
        'Get-MSGRGroupMember'
        'Add-MSGRGroupMember'
        'Remove-MSGRGroupMember'
        'Get-MSGREntraDevice'
        'Remove-MSGREntraDevice'
        'Get-MSGRIntuneDevice'
        'Remove-MSGRIntuneDevice'
        'Get-MSGRAutopilotDevice'
        'Get-MSGRAutopilotImportStatus'
        'Import-MSGRAutopilotDevice'
        'Get-MSGRAutopilotProfileStatus'
        'Remove-MSGRAutopilotDevice'
    )
    CmdletsToExport      = @()
    VariablesToExport    = @()
    AliasesToExport      = @('Add-MSGRAutopilotDevice')
    PrivateData          = @{
        PSData = @{
            Tags         = @('MSGraph', 'Graph', 'REST', 'EntraID', 'AzureAD', 'Intune', 'Autopilot', 'PSEdition_Desktop', 'PSEdition_Core', 'Windows')
            ProjectUri   = 'https://github.com/andyval/MSGraphRestAPI'
            LicenseUri   = 'https://github.com/andyval/MSGraphRestAPI/blob/main/LICENSE'
            ReleaseNotes = @'
0.4.0
- New: New-MSGRUser creates users, one at a time or from a CSV. Generates a strong initial password when none is given (returned once in InitialPassword) and requires a change at first sign-in.
- New: Set-MSGRUser updates user properties, blocks or allows sign-in, resets passwords and revokes sign-in sessions (-RevokeSessions) for offboarding. Supports -WhatIf.
- New: Remove-MSGRUser deletes users by ID, UPN or pipeline. Asks for confirmation by default; deleted users can be restored in Entra for 30 days.
- New: Add-MSGRGroupMember adds users, devices, groups or service principals to a group. Accepts pipeline input from the Get-MSGR* commands, supports -WhatIf, and reports members that are already in the group instead of failing.
- New: Remove-MSGRGroupMember removes members from a group (the objects themselves are not deleted). Accepts pipeline input, supports -WhatIf and -Confirm, and reports members that were not in the group instead of failing.
- New: Remove-MSGRAutopilotDevice deregisters devices from Windows Autopilot by serial number, ID or pipeline. Asks for confirmation by default; supports -WhatIf.
- New: Remove-MSGRIntuneDevice deletes devices from Intune by ID, name, serial number or pipeline (including Entra devices piped in, matched by deviceId). Asks for confirmation by default; supports -WhatIf.
- New: Remove-MSGREntraDevice deletes Entra ID device objects by object ID, deviceId, name or pipeline (including Intune devices piped in, matched by azureADDeviceId). Asks for confirmation by default; supports -WhatIf.
- New: Add-MSGRAutopilotDevice alias for Import-MSGRAutopilotDevice, so Autopilot has matching Get/Add/Remove commands.

0.3.1
- Fixed: commands returned one blank object when a lookup had no results (for example Get-MSGRAutopilotImportStatus with no import records).

0.3.0
- First Gallery release: Get-MSGRUser, Get-MSGRGroup, Get-MSGRGroupMember, Get-MSGREntraDevice, Get-MSGRIntuneDevice, Get-MSGRAutopilotDevice, Import-MSGRAutopilotDevice, Get-MSGRAutopilotImportStatus, Get-MSGRAutopilotProfileStatus.

Full history: https://github.com/andyval/MSGraphRestAPI/releases
'@
        }
    }
}
