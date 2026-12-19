function Get-MSGRAutopilotDevice {
    <#
    .SYNOPSIS
        Gets Windows Autopilot device identities.
        Replacement for Get-MgDeviceManagementWindowsAutopilotDeviceIdentity.
    .DESCRIPTION
        Calls GET /deviceManagement/windowsAutopilotDeviceIdentities through MSGraphRequest.
        Requires the DeviceManagementServiceConfig.Read.All permission.
        The Autopilot API only supports contains() filters on a few properties, so serial number is
        filtered by Graph and the group tag is filtered locally after download.
    .PARAMETER Id
        Autopilot device identity ID. Accepts pipeline input by property name.
    .PARAMETER SerialNumber
        Serial number. Exact match by default; use '*' wildcards for partial matches ('PF3*').
    .PARAMETER GroupTag
        Group tag (order identifier). Exact match by default; '*' wildcards are allowed ('Kiosk*').
    .PARAMETER Filter
        Raw OData filter passed to Graph, e.g. "contains(model,'Surface')".
    .PARAMETER Top
        Return at most this many devices.
    .PARAMETER APIVersion
        v1.0 (default) or Beta.
    .EXAMPLE
        Get-MSGRAutopilotDevice -SerialNumber 'PF3ABCDE'

        Find an Autopilot device by serial number.
    .EXAMPLE
        Get-MSGRAutopilotDevice -GroupTag 'Kiosk'

        List Autopilot devices with a group tag.
    .EXAMPLE
        Get-MSGRAutopilotDevice | Group-Object groupTag | Select-Object Name, Count

        Count Autopilot devices per group tag.
    #>
    [CmdletBinding(DefaultParameterSetName = 'List')]
    param(
        [Parameter(Mandatory = $true, ParameterSetName = 'ById', ValueFromPipelineByPropertyName = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$Id,

        [Parameter(Position = 0, ParameterSetName = 'List')]
        [Alias('Serial')]
        [string]$SerialNumber,

        [Parameter(ParameterSetName = 'List')]
        [Alias('OrderIdentifier')]
        [string]$GroupTag,

        [Parameter(ParameterSetName = 'List')]
        [string]$Filter,

        [Parameter(ParameterSetName = 'List')]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$Top,

        [ValidateSet('v1.0', 'Beta')]
        [string]$APIVersion = 'v1.0'
    )
    process {
        $BaseResource = 'deviceManagement/windowsAutopilotDeviceIdentities'

        if ($PSCmdlet.ParameterSetName -eq 'ById') {
            Invoke-MSGRGetRequest -Resource ($BaseResource + '/' + [uri]::EscapeDataString($Id)) -APIVersion $APIVersion
            return
        }

        $Clauses = @($Filter)
        if ($SerialNumber) {
            # Use the longest wildcard-free part of the pattern for the server-side contains().
            $SerialFragment = ($SerialNumber -split '\*' | Sort-Object -Property Length -Descending | Select-Object -First 1)
            if ($SerialFragment) {
                $Clauses += "contains(serialNumber,'{0}')" -f (ConvertTo-MSGRODataString -Value $SerialFragment)
            }
        }
        $Query = @{ '$filter' = (Join-MSGRFilter -Clause $Clauses) }

        $Results = Invoke-MSGRGetRequest -Resource $BaseResource -Query $Query -APIVersion $APIVersion
        if ($SerialNumber) {
            $Results = $Results | Where-Object { $_.serialNumber -like $SerialNumber }
        }
        if ($GroupTag) {
            $Results = $Results | Where-Object { $_.groupTag -like $GroupTag }
        }
        if ($PSBoundParameters.ContainsKey('Top')) {
            $Results = $Results | Select-Object -First $Top
        }
        $Results
    }
}
