<#
.SYNOPSIS
    Regenerates the per-command pages in docs/commands from each function's comment-based help.
.DESCRIPTION
    Run this after changing a command's help or parameters, then commit the docs folder.
    GitHub Pages rebuilds the site on push.
.EXAMPLE
    ./tools/Build-Docs.ps1
#>
[CmdletBinding()]
param(
    [string]$ModulePath = (Join-Path -Path $PSScriptRoot -ChildPath '../MSGraphRestAPI/MSGraphRestAPI.psd1'),
    [string]$OutputPath = (Join-Path -Path $PSScriptRoot -ChildPath '../docs/commands')
)

$Module = Import-Module -Name $ModulePath -Force -PassThru -ErrorAction Stop
$CommonParameters = [System.Management.Automation.PSCmdlet]::CommonParameters + [System.Management.Automation.PSCmdlet]::OptionalCommonParameters

# Area of each command, used for ordering in the sidebar.
$Order = @('Get-MSGRUser', 'New-MSGRUser', 'Set-MSGRUser', 'Remove-MSGRUser', 'Get-MSGRGroup', 'Get-MSGRGroupMember', 'Add-MSGRGroupMember', 'Remove-MSGRGroupMember', 'Get-MSGREntraDevice', 'Remove-MSGREntraDevice', 'Get-MSGRIntuneDevice', 'Remove-MSGRIntuneDevice', 'Get-MSGRAutopilotDevice', 'Import-MSGRAutopilotDevice', 'Get-MSGRAutopilotImportStatus', 'Get-MSGRAutopilotProfileStatus', 'Remove-MSGRAutopilotDevice')
$Commands = $Module.ExportedFunctions.Values | Sort-Object -Property { $i = $Order.IndexOf($_.Name); if ($i -lt 0) { 999 } else { $i } }, Name

function ConvertTo-MarkdownCell([string]$Text) {
    if (-not $Text) { return '' }
    return (($Text -replace '\r?\n', ' ') -replace '\|', '\|').Trim()
}

New-Item -Path $OutputPath -ItemType Directory -Force | Out-Null
$NavOrder = 1
foreach ($Command in $Commands) {
    $Help = Get-Help -Name $Command.Name -Full
    $Synopsis = ($Help.Synopsis | Out-String).Trim()
    $Description = (($Help.Description | ForEach-Object { $_.Text }) -join "`n").Trim()

    $Lines = New-Object -TypeName 'System.Collections.Generic.List[string]'
    $Lines.Add('---')
    $Lines.Add("title: $($Command.Name)")
    $Lines.Add('parent: Commands')
    $Lines.Add("nav_order: $NavOrder")
    $Lines.Add('---')
    $Lines.Add('')
    $Lines.Add("# $($Command.Name)")
    $Lines.Add('{: .no_toc }')
    $Lines.Add('')
    $Lines.Add($Synopsis)
    $Lines.Add('{: .fs-6 .fw-300 }')
    $Lines.Add('')
    $Aliases = @(Get-Alias -Definition $Command.Name -ErrorAction SilentlyContinue | Where-Object { $_.Source -eq $Module.Name } | ForEach-Object { $_.Name })
    if ($Aliases.Count -gt 0) {
        $Lines.Add(('Also available as {0}.' -f (($Aliases | ForEach-Object { "``$_``" }) -join ', ')))
        $Lines.Add('')
    }
    $Lines.Add('<details open markdown="block">')
    $Lines.Add('  <summary>')
    $Lines.Add('    On this page')
    $Lines.Add('  </summary>')
    $Lines.Add('  {: .text-delta }')
    $Lines.Add('1. TOC')
    $Lines.Add('{:toc}')
    $Lines.Add('</details>')
    $Lines.Add('')
    $Lines.Add('## Syntax')
    $Lines.Add('')
    $Lines.Add('```powershell')
    foreach ($Set in $Command.ParameterSets) {
        $Lines.Add(("{0} {1}" -f $Command.Name, $Set.ToString()).Trim())
        $Lines.Add('')
    }
    if ($Lines[$Lines.Count - 1] -eq '') { $Lines.RemoveAt($Lines.Count - 1) }
    $Lines.Add('```')
    $Lines.Add('')
    if ($Description) {
        $Lines.Add('## Description')
        $Lines.Add('')
        $Lines.Add($Description)
        $Lines.Add('')
    }

    $Lines.Add('## Parameters')
    $Lines.Add('')
    $Lines.Add('| Parameter | Type | Required | Pipeline | Aliases | Description |')
    $Lines.Add('| --- | --- | --- | --- | --- | --- |')
    foreach ($Parameter in $Command.Parameters.Values | Where-Object { $_.Name -notin $CommonParameters }) {
        $Attributes = @($Parameter.Attributes | Where-Object { $_ -is [System.Management.Automation.ParameterAttribute] })
        $Required = if ($Attributes | Where-Object { $_.Mandatory }) {
            if (@($Attributes | Where-Object { -not $_.Mandatory }).Count -gt 0) { 'In some sets' } else { 'Yes' }
        } else { 'No' }
        $Pipeline = @()
        if ($Attributes | Where-Object { $_.ValueFromPipeline }) { $Pipeline += 'Value' }
        if ($Attributes | Where-Object { $_.ValueFromPipelineByPropertyName }) { $Pipeline += 'By property name' }
        $ValidateSet = $Parameter.Attributes | Where-Object { $_ -is [System.Management.Automation.ValidateSetAttribute] }
        $ParamHelp = $Help.parameters.parameter | Where-Object { $_.name -eq $Parameter.Name }
        $Text = ConvertTo-MarkdownCell (($ParamHelp.description | ForEach-Object { $_.Text }) -join ' ')
        if ($ValidateSet) { $Text = ("$Text Allowed values: " + (($ValidateSet.ValidValues | ForEach-Object { "``$_``" }) -join ', ') + '.').Trim() }
        $Type = $Parameter.ParameterType.Name
        if ($Type -eq 'SwitchParameter') { $Type = 'Switch' }
        $Aliases = ($Parameter.Aliases | ForEach-Object { "``$_``" }) -join ', '
        $Lines.Add(('| `-{0}` | {1} | {2} | {3} | {4} | {5} |' -f $Parameter.Name, $Type, $Required, ($Pipeline -join ', '), $Aliases, $Text))
    }
    $Lines.Add('')

    $Examples = @($Help.examples.example)
    if ($Examples.Count -gt 0 -and $Examples[0]) {
        $Lines.Add('## Examples')
        $Lines.Add('')
        $Number = 1
        foreach ($Example in $Examples) {
            $Code = ($Example.code | Out-String).Trim()
            $Remarks = (($Example.remarks | ForEach-Object { $_.Text }) -join "`n").Trim()
            # The first line under the code in .EXAMPLE is a short title; any further lines are notes.
            $RemarkLines = @($Remarks -split '\r?\n' | Where-Object { $_.Trim() })
            $Title = if ($RemarkLines.Count -gt 0) { $RemarkLines[0].Trim().TrimEnd('.') } else { $null }
            $Heading = if ($Title) { "Example ${Number}: $Title" } else { "Example $Number" }
            $Lines.Add("### $Heading")
            $Lines.Add('')
            $Lines.Add('```powershell')
            $Lines.Add($Code)
            $Lines.Add('```')
            if ($RemarkLines.Count -gt 1) { $Lines.Add(''); $Lines.Add((($RemarkLines | Select-Object -Skip 1) -join "`n").Trim()) }
            $Lines.Add('')
            $Number++
        }
    }

    $File = Join-Path -Path $OutputPath -ChildPath ("{0}.md" -f $Command.Name.ToLowerInvariant())
    [System.IO.File]::WriteAllText($File, (($Lines -join "`n").TrimEnd() + "`n"))
    Write-Verbose -Message "Wrote $File"
    $NavOrder++
}
"Generated $($NavOrder - 1) command pages in $OutputPath"
