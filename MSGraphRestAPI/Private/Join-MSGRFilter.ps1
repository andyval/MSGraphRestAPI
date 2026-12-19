function Join-MSGRFilter {
    <#
    .SYNOPSIS
        Joins several OData filter clauses with ' and ', skipping empty ones.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [AllowNull()]
        [AllowEmptyString()]
        [string[]]$Clause
    )
    $Parts = @($Clause | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
    if ($Parts.Count -eq 0) { return $null }
    if ($Parts.Count -eq 1) { return $Parts[0] }
    return ($Parts | ForEach-Object { "($_)" }) -join ' and '
}
