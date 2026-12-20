function Import-MSGRAutopilotDevice {
    <#
    .SYNOPSIS
        Imports a device into Windows Autopilot from its serial number and hardware hash.
    .DESCRIPTION
        Calls POST /deviceManagement/importedWindowsAutopilotDeviceIdentities through MSGraphRequest, once per device.
        Accepts pipeline input from Import-Csv, so the CSV made by Get-WindowsAutopilotInfo
        (columns 'Device Serial Number', 'Windows Product ID', 'Hardware Hash', 'Group Tag' and
        'Assigned User') can be piped in as it is.
        Returns the import status of each device. Use -Wait to keep checking until every import is
        complete or has failed, or check later with Get-MSGRAutopilotImportStatus.
        Requires the DeviceManagementServiceConfig.ReadWrite.All permission.
        Also available as Add-MSGRAutopilotDevice, to pair with Get-MSGRAutopilotDevice and Remove-MSGRAutopilotDevice.
    .PARAMETER SerialNumber
        Serial number of the device.
    .PARAMETER HardwareHash
        The device's hardware hash (base64), as collected by Get-WindowsAutopilotInfo.
    .PARAMETER GroupTag
        Optional group tag (order identifier) to set on the device.
    .PARAMETER AssignedUserPrincipalName
        Optional UPN of the user to assign to the device.
    .PARAMETER ProductKey
        Optional Windows product key or product ID.
    .PARAMETER Wait
        Keep checking every 30 seconds until every import is complete or has failed.
    .PARAMETER WaitForProfile
        After the import completes, also wait until each device has its Autopilot deployment profile
        assigned (for example by a dynamic group based on the group tag). Implies -Wait. Returns one
        combined object per device with both the import and the profile status.
    .PARAMETER TimeoutMinutes
        How long -Wait keeps checking for the import to finish. Default 30.
    .PARAMETER ProfileTimeoutMinutes
        How long -WaitForProfile keeps checking for the profile after the import finishes. Default 60.
    .PARAMETER APIVersion
        v1.0 (default) or Beta.
    .EXAMPLE
        Import-MSGRAutopilotDevice -SerialNumber 'PF3ABCDE' -HardwareHash $Hash -GroupTag 'Kiosk'

        Import one device with a group tag.
    .EXAMPLE
        Import-Csv .\hashes.csv | Import-MSGRAutopilotDevice -Wait

        Import every device in a Get-WindowsAutopilotInfo CSV and wait for the results.
    .EXAMPLE
        Import-MSGRAutopilotDevice -SerialNumber 'PF3ABCDE' -HardwareHash $Hash -GroupTag 'Kiosk' -WaitForProfile

        Import a device and wait until its group tag gets it an Autopilot profile.
    .EXAMPLE
        Import-Csv .\hashes.csv | Import-MSGRAutopilotDevice -GroupTag 'Shared' -WhatIf

        Show what would be imported, with one group tag for all devices, without importing.
    #>
    [CmdletBinding(SupportsShouldProcess = $true)]
    [Alias('Add-MSGRAutopilotDevice')]
    param(
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true)]
        [Alias('Serial', 'Device Serial Number')]
        [ValidateNotNullOrEmpty()]
        [string]$SerialNumber,

        [Parameter(Mandatory = $true, Position = 1, ValueFromPipelineByPropertyName = $true)]
        [Alias('Hash', 'Hardware Hash', 'HardwareIdentifier')]
        [ValidateNotNullOrEmpty()]
        [string]$HardwareHash,

        [Parameter(ValueFromPipelineByPropertyName = $true)]
        [Alias('Group Tag', 'OrderIdentifier')]
        [AllowEmptyString()]
        [string]$GroupTag,

        [Parameter(ValueFromPipelineByPropertyName = $true)]
        [Alias('Assigned User', 'AssignedUser')]
        [AllowEmptyString()]
        [string]$AssignedUserPrincipalName,

        [Parameter(ValueFromPipelineByPropertyName = $true)]
        [Alias('Windows Product ID')]
        [AllowEmptyString()]
        [string]$ProductKey,

        [switch]$Wait,

        [switch]$WaitForProfile,

        [ValidateRange(1, 240)]
        [int]$TimeoutMinutes = 30,

        [ValidateRange(1, 720)]
        [int]$ProfileTimeoutMinutes = 60,

        [ValidateSet('v1.0', 'Beta')]
        [string]$APIVersion = 'v1.0'
    )
    begin {
        if (-not (Test-MSGRConnection)) {
            throw 'Not connected to Microsoft Graph. Run Connect-MSGraphRequest first.'
        }
        $Resource = 'deviceManagement/importedWindowsAutopilotDeviceIdentities'
        $Imported = New-Object -TypeName 'System.Collections.Generic.List[object]'
        if ($WaitForProfile) { $Wait = [switch]$true }
    }
    process {
        $Hash = $HardwareHash.Trim()
        try {
            $null = [System.Convert]::FromBase64String($Hash)
        }
        catch {
            Write-Error -Message "Hardware hash for serial '$SerialNumber' is not valid base64. Skipping this device."
            return
        }

        $Body = [ordered]@{
            '@odata.type'      = '#microsoft.graph.importedWindowsAutopilotDeviceIdentity'
            serialNumber       = $SerialNumber.Trim()
            hardwareIdentifier = $Hash
            groupTag           = $(if ($GroupTag) { $GroupTag.Trim() } else { '' })
            productKey         = $(if ($ProductKey) { $ProductKey.Trim() } else { '' })
            state              = [ordered]@{
                '@odata.type'        = 'microsoft.graph.importedWindowsAutopilotDeviceIdentityState'
                deviceImportStatus   = 'pending'
                deviceRegistrationId = ''
                deviceErrorCode      = 0
                deviceErrorName      = ''
            }
        }
        if ($AssignedUserPrincipalName) {
            $Body.assignedUserPrincipalName = $AssignedUserPrincipalName.Trim()
        }

        $Target = if ($GroupTag) { "Serial $SerialNumber (group tag '$GroupTag')" } else { "Serial $SerialNumber" }
        if (-not $PSCmdlet.ShouldProcess($Target, 'Import into Windows Autopilot')) { return }

        try {
            $Json = $Body | ConvertTo-Json -Depth 5 -Compress
            $Result = Invoke-MSGraphOperation -Post -Resource $Resource -Body $Json -APIVersion $APIVersion -ErrorAction Stop
            $Record = @($Result)[0]
            $Imported.Add($Record)
            if (-not $Wait) {
                $Record | ConvertTo-MSGRAutopilotImportStatus
            }
        }
        catch {
            Write-Error -Message "Import of serial '$SerialNumber' failed: $($_.Exception.Message)"
        }
    }
    end {
        if (-not $Wait -or $Imported.Count -eq 0) { return }

        $Deadline = (Get-Date).AddMinutes($TimeoutMinutes)
        $Pending = @($Imported | ForEach-Object { $_.id })
        $Finished = [ordered]@{}
        while ($Pending.Count -gt 0 -and (Get-Date) -lt $Deadline) {
            Write-Progress -Activity 'Waiting for Autopilot import' -Status "$($Finished.Count) of $($Imported.Count) done"
            Start-Sleep -Seconds 30
            foreach ($ImportId in $Pending) {
                $Status = Get-MSGRAutopilotImportStatus -Id $ImportId -APIVersion $APIVersion
                if ($Status -and $Status.ImportStatus -in @('complete', 'error')) {
                    $Finished[$ImportId] = $Status
                    if (-not $WaitForProfile) { $Status }
                }
            }
            $Pending = @($Pending | Where-Object { -not $Finished.Contains($_) })
        }
        Write-Progress -Activity 'Waiting for Autopilot import' -Completed
        foreach ($ImportId in $Pending) {
            Write-Warning -Message "Import $ImportId was still not finished after $TimeoutMinutes minutes. Check it later with Get-MSGRAutopilotImportStatus -Id $ImportId."
            $Status = Get-MSGRAutopilotImportStatus -Id $ImportId -APIVersion $APIVersion
            $Finished[$ImportId] = $Status
            if (-not $WaitForProfile) { $Status }
        }
        if (-not $WaitForProfile) { return }

        # Wait for profile assignment on the devices that imported successfully.
        $CompletedSerials = @($Finished.Values | Where-Object { $_.ImportStatus -eq 'complete' } | ForEach-Object { $_.SerialNumber })
        $Profiles = @{}
        if ($CompletedSerials.Count -gt 0) {
            $CompletedSerials | Get-MSGRAutopilotProfileStatus -Wait -TimeoutMinutes $ProfileTimeoutMinutes | ForEach-Object { $Profiles[$_.SerialNumber] = $_ }
        }
        foreach ($Import in $Finished.Values) {
            $ProfileInfo = $Profiles[$Import.SerialNumber]
            [PSCustomObject]@{
                PSTypeName              = 'MSGraphRestAPI.AutopilotImportResult'
                SerialNumber            = $Import.SerialNumber
                GroupTag                = $Import.GroupTag
                ImportStatus            = $Import.ImportStatus
                ImportError             = $(if ($Import.ImportStatus -eq 'error') { '{0} ({1})' -f $Import.ErrorName, $Import.ErrorCode } else { $null })
                ProfileStatus           = $(if ($ProfileInfo) { $ProfileInfo.ProfileStatus } else { $null })
                ProfileAssigned         = [bool]($ProfileInfo -and $ProfileInfo.ProfileAssigned)
                ProfileName             = $(if ($ProfileInfo) { $ProfileInfo.ProfileName } else { $null })
                ProfileAssignedDateTime = $(if ($ProfileInfo) { $ProfileInfo.ProfileAssignedDateTime } else { $null })
                ImportRecordId          = $Import.Id
                AutopilotDeviceId       = $(if ($ProfileInfo) { $ProfileInfo.Id } else { $null })
            }
        }
    }
}
