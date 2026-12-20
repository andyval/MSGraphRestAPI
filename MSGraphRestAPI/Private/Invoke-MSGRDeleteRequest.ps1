function Invoke-MSGRDeleteRequest {
    <#
    .SYNOPSIS
        Sends one DELETE through MSGraphRequest and returns Status (Removed, NotFound or Failed) and Error.
    .DESCRIPTION
        A 'not found' response is returned as NotFound without an error. Any other failure writes a
        non-terminating error (so the caller can carry on with the next item) and returns Failed.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Resource,

        [Parameter(Mandatory = $true)]
        [string]$Label,

        [ValidateSet('v1.0', 'Beta')]
        [string]$APIVersion = 'v1.0'
    )
    try {
        $null = Invoke-MSGraphOperation -Delete -Resource $Resource -APIVersion $APIVersion -ErrorAction Stop
        return [PSCustomObject]@{ Status = 'Removed'; Error = $null }
    }
    catch {
        $Message = $_.Exception.Message
        if ($Message -match 'ResourceNotFound|NotFound|not found|does not exist') {
            return [PSCustomObject]@{ Status = 'NotFound'; Error = $null }
        }
        Write-Error -Message "Could not remove ${Label}: $Message"
        return [PSCustomObject]@{ Status = 'Failed'; Error = $Message }
    }
}
