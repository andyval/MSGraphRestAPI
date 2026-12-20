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

$Permissions = Import-PowerShellDataFile -Path (Join-Path -Path $PSScriptRoot -ChildPath 'Permissions.psd1') -ErrorAction Stop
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

    $CommandPermissions = $Permissions[$Command.Name]
    if ($CommandPermissions) {
        $Lines.Add('## Permissions')
        $Lines.Add('')
        $Lines.Add('Choose the least privileged permission that works for you; use a higher one only if your app needs it for something else. These come from each API''s page on Microsoft Learn.')
        $Lines.Add('')
        foreach ($Entry in $CommandPermissions) {
            $View = if ($Entry.Beta) { 'graph-rest-beta' } else { 'graph-rest-1.0' }
            $Lines.Add(('**`{0}`** ([Microsoft Learn](https://learn.microsoft.com/graph/api/{1}?view={2}))' -f $Entry.Request, $Entry.Doc, $View))
            $Lines.Add('')
            if ($Entry.Rows) {
                $Lines.Add('| ' + ($Entry.Header -join ' | ') + ' |')
                $Lines.Add('|' + (@($Entry.Header | ForEach-Object { ' --- ' }) -join '|') + '|')
                foreach ($Row in $Entry.Rows) { $Lines.Add("| $Row |") }
            }
            else {
                $Personal = if ($Entry.Personal) { $Entry.Personal } else { @('Not supported.', 'Not supported.') }
                $Lines.Add('| Permission type | Least privileged permissions | Higher privileged permissions |')
                $Lines.Add('| --- | --- | --- |')
                $Lines.Add(('| Delegated (work or school account) | {0} | {1} |' -f $Entry.Delegated[0], $Entry.Delegated[1]))
                $Lines.Add(('| Delegated (personal Microsoft account) | {0} | {1} |' -f $Personal[0], $Personal[1]))
                $Lines.Add(('| Application | {0} | {1} |' -f $Entry.Application[0], $Entry.Application[1]))
            }
            $Lines.Add('')
            foreach ($Note in $Entry.Notes) { $Lines.Add("- $Note") }
            if ($Entry.Notes) { $Lines.Add('') }
        }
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
# One page listing the least privileged permission for every command.
$Summary = New-Object -TypeName 'System.Collections.Generic.List[string]'
$Summary.Add('---')
$Summary.Add('title: Permissions')
$Summary.Add('nav_order: 4')
$Summary.Add('---')
$Summary.Add('')
$Summary.Add('# Permissions')
$Summary.Add('')
$Summary.Add('The least privileged Microsoft Graph permission for each command, from the API pages on Microsoft Learn. Each command''s page has the full table, with higher privileged options and any Entra roles needed for delegated sign-in.')
$Summary.Add('')
$Summary.Add('Personal Microsoft accounts are not supported by any of these commands except where a command''s page says so.')
$Summary.Add('')
$Summary.Add('| Command | Request | Delegated (work or school account) | Application |')
$Summary.Add('| --- | --- | --- | --- |')
foreach ($Command in $Commands) {
    foreach ($Entry in $Permissions[$Command.Name]) {
        if ($Entry.Rows) {
            $Cells = @($Entry.Rows[0] -split '\s*\|\s*')
            $Delegated = "$($Cells[1]) (more for some member types)"
            $Application = "$($Cells[2]) (more for some member types)"
        }
        else { $Delegated = $Entry.Delegated[0]; $Application = $Entry.Application[0] }
        $Summary.Add(('| [{0}](commands/{1}#permissions) | `{2}` | {3} | {4} |' -f $Command.Name, $Command.Name.ToLowerInvariant(), $Entry.Request, $Delegated, $Application))
    }
}
[System.IO.File]::WriteAllText((Join-Path -Path $OutputPath -ChildPath '../permissions.md'), (($Summary -join "`n") + "`n"))
# llms.txt (an index for AI tools, see https://llmstxt.org) and llms-full.txt (every page in one file).
# Neither has front matter, so Jekyll copies them to the site as they are.
$DocsRoot = (Resolve-Path -Path (Join-Path -Path $OutputPath -ChildPath '..')).Path
$SiteUrl = 'https://andyval.github.io/MSGraphRestAPI'
$RawUrl = 'https://raw.githubusercontent.com/andyval/MSGraphRestAPI/main/docs'
$Pages = @('index.md', 'getting-started.md', 'permissions.md') + @($Commands | ForEach-Object { "commands/$($_.Name.ToLowerInvariant()).md" }) + @('contributing.md')
$Index = New-Object -TypeName 'System.Collections.Generic.List[string]'
$Index.Add('# MSGraphRestAPI')
$Index.Add('')
$Index.Add('> PowerShell module with common Microsoft Graph commands for Entra ID users, groups and devices, Intune devices and Windows Autopilot, built on plain REST calls through MSGraphRequest instead of the Microsoft.Graph SDK. Commands use the MSGR prefix, e.g. Get-MSGRUser.')
$Index.Add('')
$Index.Add("All pages in one file: $SiteUrl/llms-full.txt")
$Full = New-Object -TypeName 'System.Collections.Generic.List[string]'
$GuideSummary = @{
    'index.md'           = 'What the module is, the command list and a quick example.'
    'getting-started.md' = 'Installing, connecting with Connect-MSGraphRequest, and behaviour shared by every command.'
    'permissions.md'     = 'The least privileged Graph permission for every command.'
    'contributing.md'    = 'Running the Pester tests, rebuilding the docs and releasing a new version.'
}
$Section = $null
foreach ($Page in $Pages) {
    $Text = [System.IO.File]::ReadAllText((Join-Path -Path $DocsRoot -ChildPath $Page))
    $Title = if ($Text -match '(?m)^title:\s*(.+)$') { $Matches[1].Trim() } else { $Page }
    $Body = $Text -replace '(?s)\A---\r?\n.*?\r?\n---\r?\n', ''
    $Body = $Body -replace '(?m)^\{:.*\}\s*$', '' -replace '\{:[^}]*\}', ''
    $Body = $Body -replace '(?s)<details.*?</details>\s*', ''
    $Body = ($Body -replace '(\r?\n){3,}', "`n`n").Trim()
    $Group = if ($Page -like 'commands/*') { 'Commands' } elseif ($Page -eq 'contributing.md') { 'Optional' } else { 'Guides' }
    if ($Group -ne $Section) { $Index.Add(''); $Index.Add("## $Group"); $Index.Add(''); $Section = $Group }
    $Summary = if ($Page -like 'commands/*') {
        ((Get-Help -Name $Title).Synopsis -replace '\s+', ' ').Trim()
    } else { $GuideSummary[$Page] }
    $Index.Add(('- [{0}]({1}/{2}): {3}' -f $Title, $RawUrl, $Page, $Summary))
    $Full.Add("<!-- $SiteUrl/$($Page -replace '\.md$', '' -replace '^index$', '') -->")
    $Full.Add($Body)
    $Full.Add('')
}
[System.IO.File]::WriteAllText((Join-Path -Path $DocsRoot -ChildPath 'llms.txt'), (($Index -join "`n") + "`n"))
[System.IO.File]::WriteAllText((Join-Path -Path $DocsRoot -ChildPath 'llms-full.txt'), (($Full -join "`n").TrimEnd() + "`n"))

"Generated $($NavOrder - 1) command pages in $OutputPath"
