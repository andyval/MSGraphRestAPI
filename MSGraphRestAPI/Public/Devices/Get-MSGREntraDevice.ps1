function Get-MSGREntraDevice {
    <#
    .SYNOPSIS
        Gets Entra ID (Azure AD) device objects. Replacement for Get-MgDevice.
    .DESCRIPTION
        Calls GET /devices or GET /devices/{id} through MSGraphRequest.
        Requires the Device.Read.All permission.
        Note: Entra has two IDs per device. -Id is the directory object ID; -DeviceId is the
        device ID that Intune shows as "Azure AD Device ID".
    .PARAMETER Id
        Directory object ID. Accepts pipeline input by property name.
    .PARAMETER DeviceId
        The device's deviceId (Intune's azureADDeviceId).
    .PARAMETER DisplayName
        Exact device name, or a name ending in '*' to match the start ('LAPTOP-*').
    .PARAMETER OperatingSystem
        e.g. Windows, iOS, Android, MacMDM.
    .PARAMETER Search
        Finds devices whose name contains this text.
    .PARAMETER Filter
        Raw OData filter, e.g. "accountEnabled eq false" or "trustType eq 'AzureAd'".
    .PARAMETER Property
        Properties to return ($select).
    .PARAMETER Top
        Return at most this many devices.
    .PARAMETER AdvancedQuery
        Sends ConsistencyLevel: eventual with the filter (for endsWith, ne, not and similar).
    .PARAMETER APIVersion
        v1.0 (default) or Beta.
    .EXAMPLE
        Get-MSGREntraDevice -DisplayName 'LAPTOP-12345'

        Get an Entra device by its exact name.
    .EXAMPLE
        Get-MSGREntraDevice -DeviceId (Get-MSGRIntuneDevice -DeviceName 'LAPTOP-12345').azureADDeviceId

        Get the Entra device that matches an Intune device.
    .EXAMPLE
        Get-MSGREntraDevice -OperatingSystem Windows -Filter "accountEnabled eq false"

        List disabled Windows devices.
    #>
    [CmdletBinding(DefaultParameterSetName = 'List')]
    param(
        [Parameter(Mandatory = $true, ParameterSetName = 'ById', ValueFromPipelineByPropertyName = $true)]
        [Alias('ObjectId')]
        [ValidateNotNullOrEmpty()]
        [string]$Id,

        [Parameter(Mandatory = $true, ParameterSetName = 'ByDeviceId')]
        [Alias('AzureADDeviceId')]
        [ValidateNotNullOrEmpty()]
        [string]$DeviceId,

        [Parameter(Position = 0, ParameterSetName = 'List')]
        [Alias('Name', 'DeviceName')]
        [string]$DisplayName,

        [Parameter(ParameterSetName = 'List')]
        [string]$OperatingSystem,

        [Parameter(ParameterSetName = 'List')]
        [string]$Search,

        [Parameter(ParameterSetName = 'List')]
        [string]$Filter,

        [Alias('Select')]
        [string[]]$Property,

        [Parameter(ParameterSetName = 'List')]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$Top,

        [Parameter(ParameterSetName = 'List')]
        [switch]$AdvancedQuery,

        [ValidateSet('v1.0', 'Beta')]
        [string]$APIVersion = 'v1.0'
    )
    process {
        $Query = @{ '$select' = $Property }
        $Request = @{ APIVersion = $APIVersion; Resource = 'devices' }

        switch ($PSCmdlet.ParameterSetName) {
            'ById' {
                $Request.Resource = 'devices/' + [uri]::EscapeDataString($Id)
            }
            'ByDeviceId' {
                $Query['$filter'] = "deviceId eq '{0}'" -f (ConvertTo-MSGRODataString -Value $DeviceId)
            }
            'List' {
                $NameClause = if ($DisplayName) { ConvertTo-MSGRNameFilter -Property 'displayName' -Value $DisplayName }
                $OsClause = if ($OperatingSystem) { "operatingSystem eq '{0}'" -f (ConvertTo-MSGRODataString -Value $OperatingSystem) }
                $Query['$filter'] = Join-MSGRFilter -Clause @($NameClause, $OsClause, $Filter)
                if ($Search) {
                    $Query['$search'] = ConvertTo-MSGRSearchString -Value $Search -DefaultProperty 'displayName'
                    $Request.AdvancedQuery = $true
                }
                # Filtering on operatingSystem is an advanced query in Entra.
                if ($AdvancedQuery -or $OperatingSystem) { $Request.AdvancedQuery = $true }
                if ($PSBoundParameters.ContainsKey('Top')) {
                    $Query['$top'] = [math]::Min($Top, 999)
                    $Request.First = $Top
                }
            }
        }
        $Request.Query = $Query
        Invoke-MSGRGetRequest @Request
    }
}
