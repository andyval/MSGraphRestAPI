function Remove-MSGREntraDevice {
    <#
    .SYNOPSIS
        Deletes device objects from Entra ID. Replacement for Remove-MgDevice.
    .DESCRIPTION
        Calls DELETE /devices/{id} (or /devices(deviceId='...')) through MSGraphRequest.
        This deletes the Entra device object, which also removes it from every group and stops the
        device from signing in to Entra ID. Deleted devices cannot be restored, so consider disabling
        a device first if you are unsure.
        Devices registered in Windows Autopilot usually have to be deregistered first
        (Remove-MSGRAutopilotDevice); otherwise Entra refuses and the result shows Graph's reason.
        Devices can be given by object ID, Entra deviceId, exact display name, or piped in from
        Get-MSGREntraDevice. Objects piped from Get-MSGRIntuneDevice are matched by their azureADDeviceId.
        Name lookups that match more than one device remove each match, with a separate confirmation for
        each. Wildcards are not accepted; pipe devices from Get-MSGREntraDevice to remove many.
        Asks for confirmation by default. Use -Confirm:$false in scripts, and -WhatIf to preview.
        Returns one result per device: DisplayName, DeviceId, Id, Status (Removed, NotFound or Failed) and Error.
        Requires Device.ReadWrite.All (application) or Directory.AccessAsUser.All (delegated). Delegated sign-in
        also needs the Intune Administrator, Windows 365 Administrator or Cloud Device Administrator role.
    .PARAMETER Id
        Directory object ID of the device. Accepts pipeline input by property name.
    .PARAMETER DeviceId
        The device's Entra deviceId (Intune's azureADDeviceId). Objects piped from Get-MSGRIntuneDevice
        are matched this way automatically.
    .PARAMETER DisplayName
        Exact device name.
    .PARAMETER APIVersion
        v1.0 (default) or Beta.
    .EXAMPLE
        Remove-MSGREntraDevice -DisplayName 'LAPTOP-12345'

        Delete an Entra device by name, after confirming.
    .EXAMPLE
        Get-MSGRIntuneDevice -SerialNumber 'PF3ABCDE' | Remove-MSGREntraDevice -WhatIf

        Show which Entra device belongs to an Intune device and would be deleted.
    .EXAMPLE
        Get-MSGREntraDevice -Filter "accountEnabled eq false" | Remove-MSGREntraDevice -Confirm:$false

        Delete every disabled device without prompting.
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High', DefaultParameterSetName = 'ById')]
    param(
        [Parameter(Mandatory = $true, ParameterSetName = 'ById', ValueFromPipelineByPropertyName = $true)]
        [Alias('ObjectId')]
        [ValidateNotNullOrEmpty()]
        [string]$Id,

        [Parameter(Mandatory = $true, ParameterSetName = 'ByDeviceId')]
        [Alias('AzureADDeviceId')]
        [ValidateNotNullOrEmpty()]
        [string]$DeviceId,

        [Parameter(Mandatory = $true, Position = 0, ParameterSetName = 'ByName')]
        [Alias('Name', 'DeviceName')]
        [ValidateNotNullOrEmpty()]
        [string]$DisplayName,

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
        # An Intune device piped in has an 'id' that is NOT an Entra object ID; use its azureADDeviceId.
        if ($SetName -eq 'ById' -and $Piped -and $Piped.PSObject.Properties['azureADDeviceId']) {
            $SetName = 'ByDeviceId'
            $DeviceId = $Piped.azureADDeviceId
            if (-not $DeviceId -or $DeviceId -eq '00000000-0000-0000-0000-000000000000') {
                Write-Warning -Message "Intune device '$($Piped.deviceName)' has no Entra device ID, so there is no Entra device to remove."
                return
            }
        }

        if ($DisplayName -and $DisplayName.Contains('*')) {
            throw 'Wildcards are not allowed here. Pipe devices from Get-MSGREntraDevice instead, so you can check the list first.'
        }

        $Targets = switch ($SetName) {
            'ById' {
                if ($Piped -and $Piped.PSObject.Properties['displayName']) { [PSCustomObject]@{ id = $Piped.id; displayName = $Piped.displayName; deviceId = $Piped.deviceId } }
                else { [PSCustomObject]@{ id = $Id; displayName = $null; deviceId = $null } }
            }
            'ByDeviceId' { [PSCustomObject]@{ id = $null; displayName = $(if ($Piped -and $Piped.PSObject.Properties['deviceName']) { $Piped.deviceName }); deviceId = $DeviceId } }
            'ByName' { Get-MSGREntraDevice -DisplayName $DisplayName -Property id, displayName, deviceId -APIVersion $APIVersion }
        }
        $Targets = @($Targets)

        if ($Targets.Count -eq 0) {
            Write-Warning -Message "No Entra device found with name '$DisplayName'."
            [PSCustomObject]@{ PSTypeName = 'MSGraphRestAPI.DeviceRemoval'; DisplayName = $DisplayName; DeviceId = $null; Id = $null; Status = 'NotFound'; Error = $null }
            return
        }

        foreach ($Target in $Targets) {
            $Resource = if ($Target.id) {
                'devices/' + [uri]::EscapeDataString($Target.id)
            }
            else {
                "devices(deviceId='{0}')" -f [uri]::EscapeDataString((ConvertTo-MSGRODataString -Value $Target.deviceId))
            }
            $Label = if ($Target.displayName) { "Entra device $($Target.displayName)" } else { 'Entra device' }
            $Label += if ($Target.id) { " (object ID $($Target.id))" } else { " (deviceId $($Target.deviceId))" }
            if (-not $PSCmdlet.ShouldProcess($Label, 'Delete from Entra ID')) { continue }

            $Outcome = Invoke-MSGRDeleteRequest -Resource $Resource -Label $Label -APIVersion $APIVersion
            [PSCustomObject]@{
                PSTypeName  = 'MSGraphRestAPI.DeviceRemoval'
                DisplayName = $Target.displayName
                DeviceId    = $Target.deviceId
                Id          = $Target.id
                Status      = $Outcome.Status
                Error       = $Outcome.Error
            }
        }
    }
}
