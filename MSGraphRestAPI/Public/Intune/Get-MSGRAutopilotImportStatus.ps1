function Get-MSGRAutopilotImportStatus {
    <#
    .SYNOPSIS
        Gets the import status of Windows Autopilot devices uploaded with Import-MSGRAutopilotDevice.
    .DESCRIPTION
        Calls GET /deviceManagement/importedWindowsAutopilotDeviceIdentities through MSGraphRequest and
        returns one status object per import record: SerialNumber, GroupTag, ImportStatus
        (unknown, pending, partial, complete or error), ErrorCode, ErrorName and Id.
        Import records stay until they are removed, so a serial number can have more than one.
        Once an import is complete the device shows up in Get-MSGRAutopilotDevice, usually within a few minutes.
        Requires the DeviceManagementServiceConfig.Read.All permission.
    .PARAMETER SerialNumber
        Serial number to check. '*' wildcards are allowed. Accepts pipeline input by property name.
    .PARAMETER Id
        ID of the import record, as returned by Import-MSGRAutopilotDevice.
    .PARAMETER ImportStatus
        Only return records with this status.
    .PARAMETER APIVersion
        v1.0 (default) or Beta.
    .EXAMPLE
        Get-MSGRAutopilotImportStatus -SerialNumber 'PF3ABCDE'

        Check the import status of one device.
    .EXAMPLE
        Get-MSGRAutopilotImportStatus -ImportStatus error

        List every import that failed, with its error.
    .EXAMPLE
        Import-Csv .\hashes.csv | Get-MSGRAutopilotImportStatus

        Check the status of every device in a hardware hash CSV.
    #>
    [CmdletBinding(DefaultParameterSetName = 'List')]
    param(
        [Parameter(Position = 0, ParameterSetName = 'List', ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('Serial', 'Device Serial Number')]
        [string]$SerialNumber,

        [Parameter(Mandatory = $true, ParameterSetName = 'ById', ValueFromPipelineByPropertyName = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$Id,

        [ValidateSet('unknown', 'pending', 'partial', 'complete', 'error')]
        [string]$ImportStatus,

        [ValidateSet('v1.0', 'Beta')]
        [string]$APIVersion = 'v1.0'
    )
    begin {
        $BaseResource = 'deviceManagement/importedWindowsAutopilotDeviceIdentities'
        $AllRecords = $null
    }
    process {
        if ($PSCmdlet.ParameterSetName -eq 'ById') {
            $Records = Invoke-MSGRGetRequest -Resource ($BaseResource + '/' + [uri]::EscapeDataString($Id)) -APIVersion $APIVersion
        }
        else {
            # This collection has no reliable server-side filter, so download it once and filter locally.
            if ($null -eq $AllRecords) {
                $AllRecords = @(Invoke-MSGRGetRequest -Resource $BaseResource -APIVersion $APIVersion)
            }
            $Records = $AllRecords
            if ($SerialNumber) {
                $Records = $Records | Where-Object { $_.serialNumber -like $SerialNumber }
            }
        }
        $Status = $Records | ConvertTo-MSGRAutopilotImportStatus
        if ($ImportStatus) {
            $Status = $Status | Where-Object { $_.ImportStatus -eq $ImportStatus }
        }
        $Status
    }
}
