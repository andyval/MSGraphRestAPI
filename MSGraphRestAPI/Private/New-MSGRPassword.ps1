function New-MSGRPassword {
    <#
    .SYNOPSIS
        Generates a random password that meets the Entra ID complexity rules (upper, lower, digit and symbol).
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [ValidateRange(12, 256)]
        [int]$Length = 16
    )
    # Look-alike characters (0/O, 1/l/I) are left out so a password read aloud or copied by hand still works.
    $Sets = @('ABCDEFGHJKLMNPQRSTUVWXYZ', 'abcdefghijkmnopqrstuvwxyz', '23456789', '!@#$%^&*-_=+?')
    $All = -join $Sets
    $Rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try {
        $Pick = {
            param([string]$From)
            $Byte = [byte[]]::new(4)
            $Rng.GetBytes($Byte)
            $From[[BitConverter]::ToUInt32($Byte, 0) % $From.Length]
        }
        $Chars = [System.Collections.Generic.List[char]]::new()
        foreach ($Set in $Sets) { $Chars.Add((& $Pick $Set)) }
        while ($Chars.Count -lt $Length) { $Chars.Add((& $Pick $All)) }
        # Shuffle so the guaranteed characters are not always at the start.
        for ($i = $Chars.Count - 1; $i -gt 0; $i--) {
            $Byte = [byte[]]::new(4)
            $Rng.GetBytes($Byte)
            $j = [BitConverter]::ToUInt32($Byte, 0) % ($i + 1)
            $Tmp = $Chars[$i]; $Chars[$i] = $Chars[$j]; $Chars[$j] = $Tmp
        }
        return -join $Chars
    }
    finally { $Rng.Dispose() }
}
