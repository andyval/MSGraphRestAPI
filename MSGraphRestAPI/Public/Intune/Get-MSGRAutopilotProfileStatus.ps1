function Get-MSGRAutopilotProfileStatus {
    <#
    .SYNOPSIS
        Shows whether Windows Autopilot devices have a deployment profile assigned, and can wait until they do.
    .DESCRIPTION
        Reads /deviceManagement/windowsAutopilotDeviceIdentities from the Graph beta endpoint, which is the only
        version that reports profile assignment. Returns SerialNumber, GroupTag, ProfileStatus, ProfileAssigned,
        ProfileAssignedDateTime and, for lookups by serial number or ID, ProfileName.
        ProfileStatus is one of: notAssigned, pending, assignedInSync, assignedOutOfSync,
        assignedUnkownSyncState (Microsoft's spelling), failed or unknown. ProfileAssigned is $true for any
        of the assigned* values.
        With -Wait, the command keeps checking every 30 seconds until every device has a profile, the
        assignment fails, or the timeout passes. A device that was only just imported can take a few
        minutes to appear; -Wait treats that as still pending.
        Requires the DeviceManagementServiceConfig.Read.All permission.
    .PARAMETER SerialNumber
        Serial number (exact). Accepts pipeline input, including CSVs with a 'Device Serial Number' column
        and objects from Import-MSGRAutopilotDevice or Get-MSGRAutopilotDevice.
    .PARAMETER Id
        Autopilot device identity ID.
    .PARAMETER GroupTag
        Only return devices with this group tag. '*' wildcards are allowed.
    .PARAMETER NotAssigned
        Only return devices that do not have a profile yet.
    .PARAMETER IncludeProfileName
        Look up the assigned profile's name when listing all devices (one extra request per device).
        Lookups by serial number or ID always include it.
    .PARAMETER Wait
        Keep checking until every device given has a profile assigned or has failed.
    .PARAMETER TimeoutMinutes
        How long -Wait keeps checking. Default 60.
    .PARAMETER IntervalSeconds
        How often -Wait checks. Default 30.
    .EXAMPLE
        Get-MSGRAutopilotProfileStatus -SerialNumber 'PF3ABCDE'

        Check whether a device has its Autopilot profile.
    .EXAMPLE
        Get-MSGRAutopilotProfileStatus -SerialNumber 'PF3ABCDE' -Wait

        Wait until a device's profile is assigned.
    .EXAMPLE
        Import-Csv .\hashes.csv | Get-MSGRAutopilotProfileStatus -Wait -TimeoutMinutes 90

        Wait for profiles on every device in a hardware hash CSV.
    .EXAMPLE
        Get-MSGRAutopilotProfileStatus -GroupTag 'Kiosk' -NotAssigned

        List devices with a group tag that are still missing a profile.
    #>
    [CmdletBinding(DefaultParameterSetName = 'List')]
    param(
        [Parameter(Mandatory = $true, Position = 0, ParameterSetName = 'BySerial', ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [Alias('Serial', 'Device Serial Number')]
        [ValidateNotNullOrEmpty()]
        [string]$SerialNumber,

        [Parameter(Mandatory = $true, ParameterSetName = 'ById')]
        [ValidateNotNullOrEmpty()]
        [string]$Id,

        [Parameter(ParameterSetName = 'List')]
        [string]$GroupTag,

        [switch]$NotAssigned,

        [Parameter(ParameterSetName = 'List')]
        [switch]$IncludeProfileName,

        [Parameter(ParameterSetName = 'BySerial')]
        [Parameter(ParameterSetName = 'ById')]
        [switch]$Wait,

        [ValidateRange(1, 720)]
        [int]$TimeoutMinutes = 60,

        [ValidateRange(10, 600)]
        [int]$IntervalSeconds = 30
    )
    begin {
        $Targets = New-Object -TypeName 'System.Collections.Generic.List[hashtable]'
    }
    process {
        switch ($PSCmdlet.ParameterSetName) {
            'BySerial' { $Targets.Add(@{ SerialNumber = $SerialNumber.Trim(); IncludeProfileName = $true }) }
            'ById' { $Targets.Add(@{ Id = $Id; IncludeProfileName = $true }) }
        }
    }
    end {
        if ($PSCmdlet.ParameterSetName -eq 'List') {
            $Results = Get-MSGRAutopilotProfileRecord -IncludeProfileName:$IncludeProfileName
            if ($GroupTag) { $Results = $Results | Where-Object { $_.GroupTag -like $GroupTag } }
            if ($NotAssigned) { $Results = $Results | Where-Object { -not $_.ProfileAssigned } }
            $Results
            return
        }

        if (-not $Wait) {
            foreach ($Target in $Targets) {
                $Result = @(Get-MSGRAutopilotProfileRecord @Target)
                if ($Result.Count -eq 0) {
                    $Name = if ($Target.SerialNumber) { "serial '$($Target.SerialNumber)'" } else { "ID '$($Target.Id)'" }
                    Write-Warning -Message "No Autopilot device found with $Name. If it was just imported it can take a few minutes to appear."
                    continue
                }
                if ($NotAssigned) { $Result = $Result | Where-Object { -not $_.ProfileAssigned } }
                $Result
            }
            return
        }

        # -Wait: keep checking the unfinished devices until each is assigned or failed.
        $Deadline = (Get-Date).AddMinutes($TimeoutMinutes)
        $Pending = @($Targets)
        $Total = $Pending.Count
        $Last = @{}
        while ($true) {
            $StillPending = @()
            foreach ($Target in $Pending) {
                $Key = if ($Target.SerialNumber) { $Target.SerialNumber } else { $Target.Id }
                $Result = @(Get-MSGRAutopilotProfileRecord @Target)
                if ($Result.Count -gt 0) { $Last[$Key] = $Result }
                if ($Result.Count -gt 0 -and @($Result | Where-Object { $_.ProfileAssigned -or $_.ProfileStatus -eq 'failed' }).Count -eq $Result.Count) {
                    $Result
                }
                else {
                    $StillPending += $Target
                }
            }
            $Pending = $StillPending
            if ($Pending.Count -eq 0 -or (Get-Date) -ge $Deadline) { break }
            $Done = $Total - $Pending.Count
            Write-Progress -Activity 'Waiting for Autopilot profile assignment' -Status "$Done of $Total assigned" -PercentComplete ([int](100 * $Done / $Total))
            Write-Verbose -Message "$($Pending.Count) device(s) still waiting for a profile. Checking again in $IntervalSeconds seconds."
            Start-Sleep -Seconds $IntervalSeconds
        }
        Write-Progress -Activity 'Waiting for Autopilot profile assignment' -Completed

        foreach ($Target in $Pending) {
            $Key = if ($Target.SerialNumber) { $Target.SerialNumber } else { $Target.Id }
            Write-Warning -Message "No profile assigned to '$Key' after $TimeoutMinutes minutes. Check that its group tag matches the dynamic group rule for the profile."
            if ($Last.ContainsKey($Key)) { $Last[$Key] }
        }
    }
}
