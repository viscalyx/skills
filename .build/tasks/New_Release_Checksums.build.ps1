<#
    .SYNOPSIS
        Create the checksum file for a release.

    .DESCRIPTION
        Read the package, bootstrap script, catalog and archive from this build.
        Use the package version from the built module manifest.

    .EXAMPLE
        ./build.ps1 -Tasks New_Release_Checksums

        Regenerate the checksums after the pack task.

    .INPUTS
        None.

    .OUTPUTS
        None.
#>

# Synopsis: Record the SHA-256 digests of the four release assets.
task New_Release_Checksums {
    . Set-SamplerTaskVariable

    $assets = @(
        'bootstrap.ps1'
        "$ProjectName.$ModuleVersion.nupkg"
        'catalog.json'
        'skills.zip'
    )

    $checksums = foreach ($asset in $assets)
    {
        $path = Join-Path -Path $OutputDirectory -ChildPath $asset
        $digest = Get-FileHash -LiteralPath $path -Algorithm SHA256 -ErrorAction 'Stop'

        '{0}  {1}' -f $digest.Hash.ToLowerInvariant(), $asset
    }

    Set-Content -Path "$OutputDirectory/SHA256SUMS" -Value $checksums -Encoding ASCII -ErrorAction 'Stop'
}
