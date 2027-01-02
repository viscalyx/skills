<#
    .SYNOPSIS
        Run command tests against a temporary copy of the packed release.

    .DESCRIPTION
        Use the release from this build so that tests do not depend on an earlier GitHub release.

    .EXAMPLE
        Invoke-Pester -Path tests/Integration/Commands

    .INPUTS
        None.

    .OUTPUTS
        None.
#>

BeforeAll {
    $output = (Resolve-Path -LiteralPath "$PSScriptRoot/../../../output").Path
    $releaseVersion = (Get-Content -LiteralPath "$output/catalog.json" -Raw -Encoding UTF8 | ConvertFrom-Json).Version
    $releaseRoot = Join-Path -Path $TestDrive -ChildPath 'releases'
    $releasePath = Join-Path -Path $releaseRoot -ChildPath "download/v$releaseVersion"
    $null = New-Item -Path $releasePath -ItemType Directory -Force
    Copy-Item -LiteralPath "$output/catalog.json", "$output/skills.zip", "$output/SHA256SUMS" -Destination $releasePath
    $releaseUri = ([System.Uri]::new($releaseRoot)).AbsoluteUri
    $module = Import-Module -Name Viscalyx.Skills -Force -PassThru -ErrorAction Stop
    $PSDefaultParameterValues = $PSDefaultParameterValues.Clone()
    $PSDefaultParameterValues['InModuleScope:ModuleName'] = 'Viscalyx.Skills'
    InModuleScope -Parameters @{ Uri = $releaseUri } -ScriptBlock {
        $script:ReleaseBaseUri = $Uri
    }
}

AfterAll {
    if ($module)
    {
        Remove-Module -ModuleInfo $module
    }
}
