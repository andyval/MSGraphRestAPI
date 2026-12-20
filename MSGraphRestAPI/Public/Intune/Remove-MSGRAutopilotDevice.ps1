function Remove-MSGRAutopilotDevice {
    <#
    .SYNOPSIS
        Deregisters devices from Windows Autopilot.
        Replacement for Remove-MgDeviceManagementWindowsAutopilotDeviceIdentity.
    .DESCRIPTION
        Calls DELETE /deviceManagement/windowsAutopilotDeviceIdentities/{id} through MSGraphRequest.
        Devices can be given by serial number, by Autopilot ID, or piped in from Get-MSGRAutopilotDevice.
        This removes the Autopilot registration only. The Intune device and the Entra device object are
        not touched; remove those separately if needed. If Graph refuses because the device is still
        in use (for example still enrolled), the result shows Graph's reason.
        Deregistration is processed in the background, so the device can take a few minutes to disappear
        from Get-MSGRAutopilotDevice.
        Because this cannot be undone (the device would need its hardware hash imported again), it asks
        for confirmation by default. Use -Confirm:$false in scripts, and -WhatIf to preview.
        Returns one result per device: SerialNumber, Id, Status (Removed, NotFound or Failed) and Error.
        Requires the DeviceManagementServiceConfig.ReadWrite.All permission.
    .PARAMETER SerialNumber
        Serial number (exact) of each device to deregister. Accepts pipeline input by property name,
        including CSVs with a 'Device Serial Number' column.
    .PARAMETER Id
        Autopilot device identity ID. Accepts pipeline input by property name, so objects from
        Get-MSGRAutopilotDevice can be piped in.
    .PARAMETER APIVersion
        v1.0 (default) or Beta.
    .EXAMPLE
        Remove-MSGRAutopilotDevice -SerialNumber 'PF3ABCDE'

        Deregister one device by serial number, after confirming.
    .EXAMPLE
        Get-MSGRAutopilotDevice -GroupTag 'Retired' | Remove-MSGRAutopilotDevice -WhatIf

        Show which devices with a group tag would be deregistered, without removing them.
    .EXAMPLE
        Import-Csv .\retired.csv | Remove-MSGRAutopilotDevice -Confirm:$false

        Deregister every serial in a CSV without prompting.
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High', DefaultParameterSetName = 'ById')]
    param(
        [Parameter(Mandatory = $true, Position = 0, ParameterSetName = 'BySerial', ValueFromPipelineByPropertyName = $true)]
        [Alias('Serial', 'Device Serial Number')]
        [ValidateNotNullOrEmpty()]
        [string[]]$SerialNumber,

        [Parameter(Mandatory = $true, ParameterSetName = 'ById', ValueFromPipelineByPropertyName = $true)]
        [ValidateNotNullOrEmpty()]
        [string[]]$Id,

        [ValidateSet('v1.0', 'Beta')]
        [string]$APIVersion = 'v1.0'
    )
    begin {
        if (-not (Test-MSGRConnection)) {
            throw 'Not connected to Microsoft Graph. Run Connect-MSGraphRequest first.'
        }
        $BaseResource = 'deviceManagement/windowsAutopilotDeviceIdentities'
    }
    process {
        # Work out the Autopilot IDs to delete, keeping the serial number for the result and prompt.
        $Targets = New-Object -TypeName 'System.Collections.Generic.List[object]'
        if ($PSCmdlet.ParameterSetName -eq 'BySerial') {
            foreach ($Serial in $SerialNumber) {
                $Serial = $Serial.Trim()
                $Devices = @(Get-MSGRAutopilotDevice -SerialNumber $Serial -APIVersion $APIVersion)
                if ($Devices.Count -eq 0) {
                    Write-Warning -Message "No Autopilot device found with serial '$Serial'."
                    [PSCustomObject]@{ PSTypeName = 'MSGraphRestAPI.AutopilotRemoval'; SerialNumber = $Serial; Id = $null; Status = 'NotFound'; Error = $null }
                    continue
                }
                foreach ($Device in $Devices) { $Targets.Add([PSCustomObject]@{ SerialNumber = $Device.serialNumber; Id = $Device.id }) }
            }
        }
        else {
            # Objects piped from Get-MSGRAutopilotDevice also carry serialNumber; use it in messages when present.
            $PipedSerial = if ($_ -and $_.PSObject.Properties['serialNumber']) { $_.serialNumber } else { $null }
            foreach ($DeviceId in $Id) { $Targets.Add([PSCustomObject]@{ SerialNumber = $PipedSerial; Id = $DeviceId }) }
        }

        foreach ($Target in $Targets) {
            $Label = if ($Target.SerialNumber) { "serial $($Target.SerialNumber) (ID $($Target.Id))" } else { "ID $($Target.Id)" }
            if (-not $PSCmdlet.ShouldProcess($Label, 'Deregister from Windows Autopilot')) { continue }

            $Status = 'Removed'
            $ErrorText = $null
            try {
                $null = Invoke-MSGraphOperation -Delete -Resource ($BaseResource + '/' + [uri]::EscapeDataString($Target.Id)) -APIVersion $APIVersion -ErrorAction Stop
            }
            catch {
                $ErrorText = $_.Exception.Message
                if ($ErrorText -match 'ResourceNotFound|not found|does not exist') {
                    $Status = 'NotFound'
                    $ErrorText = $null
                }
                else {
                    $Status = 'Failed'
                    Write-Error -Message "Could not deregister $Label from Autopilot: $ErrorText"
                }
            }
            [PSCustomObject]@{
                PSTypeName   = 'MSGraphRestAPI.AutopilotRemoval'
                SerialNumber = $Target.SerialNumber
                Id           = $Target.Id
                Status       = $Status
                Error        = $ErrorText
            }
        }
    }
}
