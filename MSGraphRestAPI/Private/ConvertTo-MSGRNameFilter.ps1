function ConvertTo-MSGRNameFilter {
    <#
    .SYNOPSIS
        Turns a name into an OData clause: 'Sales' -> eq, 'Sales*' -> startswith.
    .DESCRIPTION
        Graph does not support leading or middle wildcards in $filter, so only a single trailing
        '*' is accepted. Use the -Search parameter of the calling command for "contains" lookups.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Property,

        [Parameter(Mandatory = $true)]
        [string]$Value
    )
    $TrimmedValue = $Value.TrimEnd('*')
    if ($TrimmedValue.Contains('*')) {
        throw "Only a trailing '*' wildcard is supported in '$Value'. Use -Search to match text anywhere in the name."
    }
    $Escaped = ConvertTo-MSGRODataString -Value $TrimmedValue
    if ($Value.EndsWith('*')) {
        return "startswith($Property,'$Escaped')"
    }
    return "$Property eq '$Escaped'"
}
