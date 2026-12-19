function Invoke-MSGRGetRequest {
    <#
    .SYNOPSIS
        Shared GET wrapper around MSGraphRequest's Invoke-MSGraphOperation.
    .DESCRIPTION
        Builds a URL-encoded query string from a hashtable of OData options ($filter, $select,
        $search, $top, $orderby, $expand), optionally turns on "advanced query" mode
        (ConsistencyLevel: eventual + $count=true, needed for $search and some filters),
        and returns the results. Paging and throttling are handled by Invoke-MSGraphOperation.
    .PARAMETER Resource
        Path after the version segment, e.g. 'users' or 'deviceManagement/managedDevices'.
    .PARAMETER Query
        Hashtable of OData options. Keys may be given with or without the leading '$'.
    .PARAMETER AdvancedQuery
        Adds the ConsistencyLevel: eventual header and $count=true for this request only.
    .PARAMETER APIVersion
        'v1.0' (default) or 'Beta'.
    .PARAMETER First
        Stop output after this many objects.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$Resource,

        [hashtable]$Query = @{},

        [switch]$AdvancedQuery,

        [ValidateSet('v1.0', 'Beta')]
        [string]$APIVersion = 'v1.0',

        [ValidateRange(1, [int]::MaxValue)]
        [int]$First
    )

    if (-not (Test-MSGRConnection)) {
        throw 'Not connected to Microsoft Graph. Run Connect-MSGraphRequest first.'
    }

    $QueryParts = New-Object -TypeName 'System.Collections.Generic.List[string]'
    foreach ($Key in $Query.Keys) {
        $Value = $Query[$Key]
        if ($null -eq $Value -or [string]::IsNullOrWhiteSpace([string]$Value)) { continue }
        if ($Value -is [array]) { $Value = $Value -join ',' }
        $Name = if ($Key.StartsWith('$')) { $Key } else { '$' + $Key }
        $QueryParts.Add(('{0}={1}' -f $Name, [uri]::EscapeDataString([string]$Value)))
    }
    if ($AdvancedQuery -and -not $Query.ContainsKey('$count')) {
        $QueryParts.Add('$count=true')
    }

    $Uri = $Resource.TrimStart('/')
    if ($QueryParts.Count -gt 0) {
        $Separator = if ($Uri.Contains('?')) { '&' } else { '?' }
        $Uri = $Uri + $Separator + ($QueryParts -join '&')
    }

    $AddedConsistencyHeader = $false
    if ($AdvancedQuery) {
        try {
            Add-AuthenticationHeaderItem -Name 'ConsistencyLevel' -Value 'eventual' -ErrorAction Stop
            $AddedConsistencyHeader = $true
        }
        catch {
            # The header is already present (added by the caller); leave it as it is.
            Write-Verbose -Message 'ConsistencyLevel header already present.'
        }
    }

    try {
        Write-Verbose -Message "GET $APIVersion/$Uri"
        $Results = Invoke-MSGraphOperation -Get -Resource $Uri -APIVersion $APIVersion
        # When a collection is empty, Invoke-MSGraphOperation returns the response wrapper itself
        # ({ "@odata.context": ..., "value": [] }) as if it were a result. Drop it.
        $Results = @($Results | Where-Object {
                -not ($_.PSObject.Properties['@odata.context'] -and $_.PSObject.Properties['value'] -and @($_.value).Count -eq 0)
            })
        if ($PSBoundParameters.ContainsKey('First')) {
            $Results | Select-Object -First $First
        }
        else {
            $Results
        }
    }
    finally {
        if ($AddedConsistencyHeader) {
            Remove-AuthenticationHeaderItem -Name 'ConsistencyLevel'
        }
    }
}
