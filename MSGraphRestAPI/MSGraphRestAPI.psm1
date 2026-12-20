<#
.SYNOPSIS
    Loader for the MSGraphRestAPI module.
.DESCRIPTION
    Dot-sources every function under Private and Public (including subfolders such as
    Public\Users, Public\Groups, Public\Devices and Public\Intune) and exports the public ones.
#>
$PrivateFunctions = @(Get-ChildItem -Path (Join-Path -Path $PSScriptRoot -ChildPath 'Private') -Filter '*.ps1' -Recurse -ErrorAction SilentlyContinue)
$PublicFunctions = @(Get-ChildItem -Path (Join-Path -Path $PSScriptRoot -ChildPath 'Public') -Filter '*.ps1' -Recurse -ErrorAction SilentlyContinue)

foreach ($FunctionFile in @($PrivateFunctions + $PublicFunctions)) {
    try {
        . $FunctionFile.FullName
    }
    catch {
        Write-Error -Message "Failed to import function '$($FunctionFile.FullName)': $($_.Exception.Message)"
    }
}

Export-ModuleMember -Function $PublicFunctions.BaseName -Alias '*'
