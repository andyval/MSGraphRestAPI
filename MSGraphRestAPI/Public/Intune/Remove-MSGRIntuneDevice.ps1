function Remove-MSGRIntuneDevice {
    <#
    .SYNOPSIS
        Deletes devices from Intune. Replacement for Remove-MgDeviceManagementManagedDevice.
    .DESCRIPTION
        Calls DELETE /deviceManagement/managedDevices/{id} through MSGraphRequest.
        This removes the device record from Intune. It does not wipe or retire the device; if the
        device is still enrolled it will check in and come back. The Autopilot registration and the
        Entra device object are not touched (see Remove-MSGRAutopilotDevice and Remove-MSGREntraDevice).
        Devices can be given by Intune ID, exact device name, serial number, or piped in from
        Get-MSGRIntuneDevice. Objects piped from Get-MSGREntraDevice are matched by their Entra deviceId.
        Name and serial lookups that match more than one device remove each match, with a separate
        confirmation for each. Wildcards are not accepted; to remove many devices, pipe them in from
        Get-MSGRIntuneDevice so you can check the list first.
        Asks for confirmation by default. Use -Confirm:$false in scripts, and -WhatIf to preview.
        Returns one result per device: DeviceName, SerialNumber, Id, Status (Removed, NotFound or Failed) and Error.
        Requires the DeviceManagementManagedDevices.ReadWrite.All permission.
    .PARAMETER ManagedDeviceId
        Intune device ID. Accepts pipeline input by property name (id).
    .PARAMETER DeviceName
        Exact device name.
    .PARAMETER SerialNumber
        Exact serial number.
    .PARAMETER AzureADDeviceId
        The Entra deviceId of the device. Objects piped from Get-MSGREntraDevice are
        matched this way automatically.
    .PARAMETER APIVersion
        v1.0 (default) or Beta.
    .EXAMPLE
        Remove-MSGRIntuneDevice -DeviceName 'LAPTOP-12345'

        Delete a device from Intune by name, after confirming.
    .EXAMPLE
        Get-MSGRIntuneDevice -Filter "lastSyncDateTime le 2026-06-01T00:00:00Z" | Remove-MSGRIntuneDevice -WhatIf

        Show which stale devices would be deleted, without deleting them.
    .EXAMPLE
        Remove-MSGRIntuneDevice -SerialNumber 'PF3ABCDE' -Confirm:$false

        Delete a device by serial number without prompting.
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High', DefaultParameterSetName = 'ById')]
    param(
        [Parameter(Mandatory = $true, ParameterSetName = 'ById', ValueFromPipelineByPropertyName = $true)]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$ManagedDeviceId,

        [Parameter(Mandatory = $true, Position = 0, ParameterSetName = 'ByName')]
        [ValidateNotNullOrEmpty()]
        [string]$DeviceName,

        [Parameter(Mandatory = $true, ParameterSetName = 'BySerial')]
        [Alias('Serial')]
        [ValidateNotNullOrEmpty()]
        [string]$SerialNumber,

        [Parameter(Mandatory = $true, ParameterSetName = 'ByAzureADDeviceId')]
        [ValidateNotNullOrEmpty()]
        [string]$AzureADDeviceId,

        [ValidateSet('v1.0', 'Beta')]
        [string]$APIVersion = 'v1.0'
    )
    begin {
        if (-not (Test-MSGRConnection)) {
            throw 'Not connected to Microsoft Graph. Run Connect-MSGraphRequest first.'
        }
    }
    process {
        # Only trust $_ when input really came down the pipeline; otherwise it can leak in from the caller's scope.
        $Piped = if ($MyInvocation.ExpectingInput) { $_ } else { $null }
        $SetName = $PSCmdlet.ParameterSetName
        # An Entra device object piped in has an 'id' that is NOT an Intune ID; match it by deviceId instead.
        if ($SetName -eq 'ById' -and $Piped -and $Piped.PSObject.Properties['deviceId'] -and -not $Piped.PSObject.Properties['deviceName']) {
            $SetName = 'ByAzureADDeviceId'
            $AzureADDeviceId = $Piped.deviceId
        }

        foreach ($Value in @($DeviceName, $SerialNumber)) {
            if ($Value -and $Value.Contains('*')) {
                throw "Wildcards are not allowed here. Pipe devices from Get-MSGRIntuneDevice instead, so you can check the list first."
            }
        }

        $Devices = switch ($SetName) {
            'ById' {
                if ($Piped -and $Piped.PSObject.Properties['deviceName']) { $Piped }
                else { [PSCustomObject]@{ id = $ManagedDeviceId; deviceName = $null; serialNumber = $null } }
            }
            'ByName' { Get-MSGRIntuneDevice -DeviceName $DeviceName -Property id, deviceName, serialNumber -APIVersion $APIVersion }
            'BySerial' { Get-MSGRIntuneDevice -SerialNumber $SerialNumber -Property id, deviceName, serialNumber -APIVersion $APIVersion }
            'ByAzureADDeviceId' { Get-MSGRIntuneDevice -AzureADDeviceId $AzureADDeviceId -Property id, deviceName, serialNumber -APIVersion $APIVersion }
        }
        $Devices = @($Devices)

        if ($Devices.Count -eq 0) {
            $Key = switch ($SetName) { 'ByName' { "name '$DeviceName'" } 'BySerial' { "serial '$SerialNumber'" } default { "Entra device ID '$AzureADDeviceId'" } }
            Write-Warning -Message "No Intune device found with $Key."
            [PSCustomObject]@{ PSTypeName = 'MSGraphRestAPI.DeviceRemoval'; DeviceName = $DeviceName; SerialNumber = $SerialNumber; Id = $null; Status = 'NotFound'; Error = $null }
            return
        }

        foreach ($Device in $Devices) {
            $Label = if ($Device.deviceName) { "Intune device $($Device.deviceName) (serial $($Device.serialNumber), ID $($Device.id))" } else { "Intune device ID $($Device.id)" }
            if (-not $PSCmdlet.ShouldProcess($Label, 'Delete from Intune')) { continue }

            $Outcome = Invoke-MSGRDeleteRequest -Resource ('deviceManagement/managedDevices/' + [uri]::EscapeDataString($Device.id)) -Label $Label -APIVersion $APIVersion
            [PSCustomObject]@{
                PSTypeName   = 'MSGraphRestAPI.DeviceRemoval'
                DeviceName   = $Device.deviceName
                SerialNumber = $Device.serialNumber
                Id           = $Device.id
                Status       = $Outcome.Status
                Error        = $Outcome.Error
            }
        }
    }
}
