function Get-MSGRAutopilotProfileRecord {
    <#
    .SYNOPSIS
        Reads Autopilot devices from the beta endpoint and returns their profile assignment status.
    .DESCRIPTION
        Profile assignment fields (deploymentProfileAssignmentStatus and related) only exist on the
        beta windowsAutopilotDeviceIdentities endpoint, so this always uses Beta.
    .PARAMETER SerialNumber
        Exact serial number.
    .PARAMETER Id
        Autopilot device identity ID.
    .PARAMETER IncludeProfileName
        Also look up the name of the assigned profile (one extra request per device).
    #>
    [CmdletBinding(DefaultParameterSetName = 'All')]
    param(
        [Parameter(Mandatory = $true, ParameterSetName = 'BySerial')]
        [string]$SerialNumber,

        [Parameter(Mandatory = $true, ParameterSetName = 'ById')]
        [string]$Id,

        [switch]$IncludeProfileName
    )
    $Resource = 'deviceManagement/windowsAutopilotDeviceIdentities'
    switch ($PSCmdlet.ParameterSetName) {
        'BySerial' {
            $Query = @{ '$filter' = "contains(serialNumber,'{0}')" -f (ConvertTo-MSGRODataString -Value $SerialNumber) }
            $Devices = @(Invoke-MSGRGetRequest -Resource $Resource -Query $Query -APIVersion 'Beta' | Where-Object { $_.serialNumber -eq $SerialNumber })
        }
        'ById' {
            $Devices = @(Invoke-MSGRGetRequest -Resource ($Resource + '/' + [uri]::EscapeDataString($Id)) -APIVersion 'Beta')
        }
        default {
            $Devices = @(Invoke-MSGRGetRequest -Resource $Resource -APIVersion 'Beta')
        }
    }

    foreach ($Device in $Devices) {
        $ProfileName = $null
        $ProfileId = $null
        if ($IncludeProfileName -and $Device.deploymentProfileAssignmentStatus -like 'assigned*') {
            $Expanded = @(Invoke-MSGRGetRequest -Resource ($Resource + '/' + $Device.id) -Query @{ '$expand' = 'deploymentProfile' } -APIVersion 'Beta')[0]
            if ($Expanded.deploymentProfile) {
                $ProfileName = $Expanded.deploymentProfile.displayName
                $ProfileId = $Expanded.deploymentProfile.id
            }
        }
        [PSCustomObject]@{
            PSTypeName              = 'MSGraphRestAPI.AutopilotProfileStatus'
            SerialNumber            = $Device.serialNumber
            GroupTag                = $Device.groupTag
            ProfileStatus           = $Device.deploymentProfileAssignmentStatus
            ProfileAssigned         = [bool]($Device.deploymentProfileAssignmentStatus -like 'assigned*')
            DetailedStatus          = $Device.deploymentProfileAssignmentDetailedStatus
            ProfileAssignedDateTime = $Device.deploymentProfileAssignedDateTime
            ProfileName             = $ProfileName
            ProfileId               = $ProfileId
            EnrollmentState         = $Device.enrollmentState
            Model                   = $Device.model
            Id                      = $Device.id
        }
    }
}
