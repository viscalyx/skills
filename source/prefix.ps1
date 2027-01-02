<#
    .SYNOPSIS
        Initialize the module's release settings.

    .DESCRIPTION
        Load the module messages and the guidance included in this package.

    .EXAMPLE
        Import-Module -Name Viscalyx.Skills

    .INPUTS
        None.

    .OUTPUTS
        None.
#>

$localization = @{
    BindingVariable = 'script:localizedData'
    BaseDirectory   = $PSScriptRoot
    FileName        = 'Viscalyx.Skills.strings.psd1'
    UICulture       = 'en-US'
    ErrorAction     = 'Stop'
}

Import-LocalizedData @localization

$script:BootstrapTag = $null
$script:ReleaseBaseUri = 'https://github.com/viscalyx/skills/releases'
$script:AgentGuidance = ''
$guidancePath = Join-Path -Path $PSScriptRoot -ChildPath 'AgentGuidance.md'

if (Test-Path -LiteralPath $guidancePath -PathType Leaf)
{
    $script:AgentGuidance = Get-Content -LiteralPath $guidancePath -Raw -Encoding UTF8 -ErrorAction 'Stop'
}
