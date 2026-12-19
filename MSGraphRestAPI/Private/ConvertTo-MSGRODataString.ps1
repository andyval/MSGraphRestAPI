function ConvertTo-MSGRODataString {
    <#
    .SYNOPSIS
        Escapes a value for use inside single quotes in an OData $filter, e.g. O'Brien -> O''Brien.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string]$Value
    )
    return $Value.Replace("'", "''")
}
