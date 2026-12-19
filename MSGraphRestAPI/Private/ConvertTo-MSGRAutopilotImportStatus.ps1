function ConvertTo-MSGRAutopilotImportStatus {
    <#
    .SYNOPSIS
        Flattens an importedWindowsAutopilotDeviceIdentity into an easy-to-read status object.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, ValueFromPipeline = $true)]
        [object]$InputObject
    )
    process {
        [PSCustomObject]@{
            PSTypeName                = 'MSGraphRestAPI.AutopilotImportStatus'
            SerialNumber              = $InputObject.serialNumber
            GroupTag                  = $InputObject.groupTag
            ImportStatus              = $InputObject.state.deviceImportStatus
            ErrorCode                 = $InputObject.state.deviceErrorCode
            ErrorName                 = $InputObject.state.deviceErrorName
            DeviceRegistrationId      = $InputObject.state.deviceRegistrationId
            AssignedUserPrincipalName = $InputObject.assignedUserPrincipalName
            ImportId                  = $InputObject.importId
            Id                        = $InputObject.id
        }
    }
}
