function ConvertTo-MSGRSearchString {
    <#
    .SYNOPSIS
        Builds a Graph $search value.
    .DESCRIPTION
        'john' becomes '"displayName:john" OR "mail:john"' (for the properties given).
        A value that already contains ':' (e.g. 'displayName:john' or '"mail:john"') is passed
        through, with quotes added if they are missing.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Value,

        [Parameter(Mandatory = $true)]
        [string[]]$DefaultProperty
    )
    $Value = $Value.Trim()
    if ($Value.Contains(':')) {
        if ($Value.StartsWith('"')) { return $Value }
        return '"' + $Value.Replace('"', '') + '"'
    }
    $Clean = $Value.Replace('"', '')
    return ($DefaultProperty | ForEach-Object { '"{0}:{1}"' -f $_, $Clean }) -join ' OR '
}
