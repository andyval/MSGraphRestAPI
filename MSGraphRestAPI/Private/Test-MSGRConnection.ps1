function Test-MSGRConnection {
    <#
    .SYNOPSIS
        Returns $true when MSGraphRequest has an authentication header (Connect-MSGraphRequest has been run).
    .DESCRIPTION
        Looks inside the MSGraphRequest module scope. If that ever stops working because MSGraphRequest
        changes its internals, this returns $true and lets Invoke-MSGraphOperation report the problem itself.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param()
    $GraphModule = Get-Module -Name 'MSGraphRequest'
    if ($null -eq $GraphModule) {
        return $false
    }
    try {
        return [bool](& $GraphModule { $null -ne $script:AuthenticationHeader })
    }
    catch {
        return $true
    }
}
