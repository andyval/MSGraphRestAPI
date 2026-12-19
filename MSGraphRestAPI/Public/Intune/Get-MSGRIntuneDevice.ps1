function Get-MSGRIntuneDevice {
    <#
    .SYNOPSIS
        Gets Intune managed devices. Replacement for Get-MgDeviceManagementManagedDevice.
    .DESCRIPTION
        Calls GET /deviceManagement/managedDevices through MSGraphRequest.
        Requires the DeviceManagementManagedDevices.Read.All permission.
        The parameters are combined with 'and', so -UserPrincipalName with -OperatingSystem returns
        that user's devices on that platform.
    .PARAMETER ManagedDeviceId
        Intune device ID. Accepts pipeline input by property name (Id).
    .PARAMETER DeviceName
        Exact device name, or a name ending in '*' to match the start ('LAPTOP-*').
    .PARAMETER SerialNumber
        Device serial number.
    .PARAMETER UserPrincipalName
        Primary user's UPN.
    .PARAMETER AzureADDeviceId
        The Entra deviceId of the device.
    .PARAMETER OperatingSystem
        e.g. Windows, iOS, Android, macOS.
    .PARAMETER Filter
        Raw OData filter, e.g. "complianceState eq 'noncompliant'".
    .PARAMETER Property
        Properties to return ($select).
    .PARAMETER Top
        Return at most this many devices.
    .PARAMETER APIVersion
        v1.0 (default) or Beta. Beta returns extra properties such as hardware details.
    .EXAMPLE
        Get-MSGRIntuneDevice -DeviceName 'LAPTOP-12345'

        Get an Intune device by its exact name.
    .EXAMPLE
        Get-MSGRIntuneDevice -SerialNumber 'PF3ABCDE'

        Find an Intune device by serial number.
    .EXAMPLE
        Get-MSGRIntuneDevice -UserPrincipalName jane.doe@contoso.com -OperatingSystem Windows

        List a user's Windows devices.
    .EXAMPLE
        Get-MSGRIntuneDevice -Filter "complianceState eq 'noncompliant'" -Property deviceName,userPrincipalName,lastSyncDateTime

        List noncompliant devices with only a few properties.
    #>
    [CmdletBinding(DefaultParameterSetName = 'List')]
    param(
        [Parameter(Mandatory = $true, ParameterSetName = 'ById', ValueFromPipelineByPropertyName = $true)]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$ManagedDeviceId,

        [Parameter(Position = 0, ParameterSetName = 'List')]
        [Alias('Name')]
        [string]$DeviceName,

        [Parameter(ParameterSetName = 'List')]
        [Alias('Serial')]
        [string]$SerialNumber,

        [Parameter(ParameterSetName = 'List')]
        [Alias('UPN')]
        [string]$UserPrincipalName,

        [Parameter(ParameterSetName = 'List')]
        [string]$AzureADDeviceId,

        [Parameter(ParameterSetName = 'List')]
        [string]$OperatingSystem,

        [Parameter(ParameterSetName = 'List')]
        [string]$Filter,

        [Alias('Select')]
        [string[]]$Property,

        [Parameter(ParameterSetName = 'List')]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$Top,

        [ValidateSet('v1.0', 'Beta')]
        [string]$APIVersion = 'v1.0'
    )
    process {
        $Query = @{ '$select' = $Property }
        $Request = @{ APIVersion = $APIVersion; Resource = 'deviceManagement/managedDevices' }

        if ($PSCmdlet.ParameterSetName -eq 'ById') {
            $Request.Resource = 'deviceManagement/managedDevices/' + [uri]::EscapeDataString($ManagedDeviceId)
        }
        else {
            $Clauses = @(
                $(if ($DeviceName) { ConvertTo-MSGRNameFilter -Property 'deviceName' -Value $DeviceName })
                $(if ($SerialNumber) { "serialNumber eq '{0}'" -f (ConvertTo-MSGRODataString -Value $SerialNumber) })
                $(if ($UserPrincipalName) { "userPrincipalName eq '{0}'" -f (ConvertTo-MSGRODataString -Value $UserPrincipalName) })
                $(if ($AzureADDeviceId) { "azureADDeviceId eq '{0}'" -f (ConvertTo-MSGRODataString -Value $AzureADDeviceId) })
                $(if ($OperatingSystem) { "operatingSystem eq '{0}'" -f (ConvertTo-MSGRODataString -Value $OperatingSystem) })
                $Filter
            )
            $Query['$filter'] = Join-MSGRFilter -Clause $Clauses
            if ($PSBoundParameters.ContainsKey('Top')) {
                $Query['$top'] = [math]::Min($Top, 1000)
                $Request.First = $Top
            }
        }
        $Request.Query = $Query
        Invoke-MSGRGetRequest @Request
    }
}
