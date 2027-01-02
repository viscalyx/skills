<#
    .SYNOPSIS
        Return the path to a verified temporary directory.

    .DESCRIPTION
        Verify the archive and each file before the caller can install any content.

    .PARAMETER Release
        Supply the result of Get-AgentRelease.

    .INPUTS
        None.

    .OUTPUTS
        `System.String`

        Return the path to a verified temporary directory.

    .EXAMPLE
        Get-AgentArchive -Release $release
#>
function Get-AgentArchive
{
    [CmdletBinding()]
    [OutputType([System.String])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSObject]
        $Release
    )

    $directory = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath ([System.Guid]::NewGuid().ToString())
    try
    {
        $null = [System.IO.Directory]::CreateDirectory($directory)
        $archive = Join-Path -Path $directory -ChildPath 'skills.zip'
        $client = [System.Net.WebClient]::new()
        try
        {
            $client.Headers['User-Agent'] = 'Viscalyx.Skills'
            $client.DownloadFile("$($Release.BaseUri)/skills.zip", $archive)
        }
        finally
        {
            $client.Dispose()
        }

        $hash = Get-FileHash -LiteralPath $archive -Algorithm SHA256 -ErrorAction Stop
        if ($hash.Hash -ne $Release.Checksums['skills.zip'])
        {
            $message = $script:localizedData.Get_AgentRelease_Invalid -f 'skills.zip'
            throw [System.IO.InvalidDataException]::new($message)
        }

        Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction Stop
        $package = [System.IO.Compression.ZipFile]::OpenRead($archive)
        try
        {
            $unsafePath = '[:\\]|(^|/)\.{0,2}(/|$)'
            foreach ($item in $Release.Catalog.Items)
            {
                foreach ($file in $item.Files)
                {
                    $relativePath = $file.Path
                    if ($relativePath -notmatch '^(skills|instructions|scripts|agents)/' -or
                        $relativePath -match $unsafePath)
                    {
                        throw ($script:localizedData.Get_AgentRelease_Invalid -f $relativePath)
                    }

                    $entry = $package.GetEntry($relativePath)
                    if ($null -eq $entry -or $entry.Length -ne $file.Size)
                    {
                        throw ($script:localizedData.Get_AgentRelease_Invalid -f $relativePath)
                    }

                    $target = Join-Path -Path $directory -ChildPath $relativePath
                    $null = [System.IO.Directory]::CreateDirectory([System.IO.Path]::GetDirectoryName($target))
                    [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $target)
                    $hash = Get-FileHash -LiteralPath $target -Algorithm SHA256 -ErrorAction Stop
                    if ($hash.Hash -ne $file.SHA256)
                    {
                        throw ($script:localizedData.Get_AgentRelease_Invalid -f $relativePath)
                    }
                }
            }
        }
        finally
        {
            $package.Dispose()
        }

        return $directory
    }
    catch
    {
        $failure = $_
        if ([System.IO.Directory]::Exists($directory))
        {
            Remove-Item -LiteralPath $directory -Recurse -Force -WhatIf:$false -Confirm:$false -ErrorAction Continue
        }

        $PSCmdlet.ThrowTerminatingError($failure)
    }
}
