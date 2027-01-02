<#
    .SYNOPSIS
        Resolve one published release and verify its catalog.

    .DESCRIPTION
        Read release metadata and check the catalog before returning any items.

    .PARAMETER Version
        Select a published release by version, with or without the v prefix.

    .PARAMETER Preview
        Select the most recently published preview release.

    .INPUTS
        None.

    .OUTPUTS
        `System.Management.Automation.PSObject`

        Resolve one published release and verify its catalog.

    .EXAMPLE
        Get-AgentRelease -Version 1.0.0

    .EXAMPLE
        Get-AgentRelease -Preview
#>
function Get-AgentRelease
{
    [CmdletBinding()]
    [OutputType([System.Management.Automation.PSObject])]
    param
    (
        [Parameter()]
        [System.String]
        $Version,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Preview
    )

    try
    {
        if ($Preview -and $Version)
        {
            throw $script:localizedData.Get_AgentRelease_Conflict
        }

        $tag = $script:BootstrapTag
        if (-not $tag -and $Version)
        {
            $tag = 'v' + ($Version -creplace '^v', '')
        }

        if (-not $tag)
        {
            $api = 'https://api.github.com/repos/viscalyx/skills/releases'
            if ($Preview)
            {
                $releases = Invoke-RestMethod -Uri "$api`?per_page=100" -ErrorAction Stop
                $release = $releases | Where-Object { $_.prerelease -and -not $_.draft } |
                    Sort-Object -Property published_at -Descending | Select-Object -First 1
            }
            else
            {
                $release = Invoke-RestMethod -Uri "$api/latest" -ErrorAction Stop
            }

            $tag = $release.tag_name
        }

        # A pull request build has its own GitVersion suffix in the local test fixture.
        $versionPattern = '^v\d+\.\d+\.\d+(?:-preview\d+)?$'
        if (([System.Uri] $script:ReleaseBaseUri).IsFile)
        {
            $versionPattern = '^v\d+\.\d+\.\d+(?:-[a-zA-Z0-9.-]+)?$'
        }

        if ($tag -cnotmatch $versionPattern)
        {
            throw ($script:localizedData.Get_AgentRelease_Tag -f $tag)
        }

        $baseUri = "$script:ReleaseBaseUri/download/$tag"
        $client = [System.Net.WebClient]::new()
        try
        {
            $client.Headers['User-Agent'] = 'Viscalyx.Skills'
            $sums = $client.DownloadString("$baseUri/SHA256SUMS")
            $checksums = @{}
            foreach ($line in $sums -split '\r?\n')
            {
                if ($line -match '^([a-fA-F0-9]{64})\s+\*?([^/\\]+)$')
                {
                    $checksums.Add($Matches[2], $Matches[1])
                }
            }

            if (-not $checksums['skills.zip'] -or -not $checksums['catalog.json'])
            {
                throw $script:localizedData.Get_AgentRelease_Checksums
            }

            $bytes = $client.DownloadData("$baseUri/catalog.json")
        }
        finally
        {
            $client.Dispose()
        }

        $stream = [System.IO.MemoryStream]::new($bytes)
        try
        {
            $hash = Get-FileHash -InputStream $stream -Algorithm SHA256 -ErrorAction Stop
        }
        finally
        {
            $stream.Dispose()
        }

        if ($hash.Hash -ne $checksums['catalog.json'])
        {
            throw ($script:localizedData.Get_AgentRelease_Invalid -f 'catalog.json')
        }

        $json = [System.Text.Encoding]::UTF8.GetString($bytes).TrimStart([char] 0xFEFF)
        $catalog = ConvertFrom-Json -InputObject $json -ErrorAction Stop
        if ("v$($catalog.Version)" -cne $tag -or -not $catalog.Items)
        {
            throw ($script:localizedData.Get_AgentRelease_Invalid -f $tag)
        }

        return [PSCustomObject] @{
            Tag       = $tag
            BaseUri   = $baseUri
            Catalog   = $catalog
            Checksums = $checksums
        }
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }
}
