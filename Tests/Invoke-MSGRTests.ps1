<#
.SYNOPSIS
    Runs the MSGraphRestAPI Pester tests.
.DESCRIPTION
    By default runs the mocked unit tests, which need no sign-in and never call Microsoft Graph.
    With -Live, also runs the read-only tests against your tenant. Sign in with Connect-MSGraphRequest
    first, and create Tests/Live/Live.settings.local.json from Live.settings.example.json.
    Requires Pester 5:  Install-Module Pester -MinimumVersion 5.5 -Scope CurrentUser -SkipPublisherCheck
.EXAMPLE
    ./Tests/Invoke-MSGRTests.ps1
.EXAMPLE
    Connect-MSGraphRequest; ./Tests/Invoke-MSGRTests.ps1 -Live
#>
[CmdletBinding()]
param(
    [switch]$Live,
    [switch]$CI
)

Import-Module -Name Pester -MinimumVersion 5.5 -ErrorAction Stop

$Configuration = New-PesterConfiguration
$Configuration.Run.Path = @(Join-Path -Path $PSScriptRoot -ChildPath 'Unit')
if ($Live) { $Configuration.Run.Path = @($Configuration.Run.Path.Value + (Join-Path -Path $PSScriptRoot -ChildPath 'Live')) }
$Configuration.Output.Verbosity = 'Detailed'
if ($CI) {
    $Configuration.Run.Exit = $true
    $Configuration.TestResult.Enabled = $true
    $Configuration.TestResult.OutputFormat = 'NUnitXml'
    $Configuration.TestResult.OutputPath = Join-Path -Path $PSScriptRoot -ChildPath 'testResults.xml'
}
Invoke-Pester -Configuration $Configuration
