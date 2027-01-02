<#
    .SYNOPSIS
        List files in a published release.

    .DESCRIPTION
        Read paths, file sizes and SHA-256 checksums from the verified release catalog.

    .PARAMETER Name
        Select items by name. Omit this parameter to list every file.

    .PARAMETER Version
        Select a published release by version, with or without the v prefix.

    .PARAMETER Preview
        Select the most recently published preview release.

    .INPUTS
        None.

    .OUTPUTS
        `System.Management.Automation.PSObject`

        List files in a published release.

    .EXAMPLE
        Get-AgentContent -Name grilling,pester-tests

    .EXAMPLE
        Get-AgentContent -Preview

    .EXAMPLE
        Get-AgentContent -Version 1.0.0
#>
function Get-AgentContent
{
    [CmdletBinding()]
    [OutputType([System.Management.Automation.PSObject])]
    param
    (
        [Parameter()]
        [System.String[]]
        $Name,

        [Parameter()]
        [System.String]
        $Version,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Preview
    )

    try
    {
        $release = Get-AgentRelease -Version $Version -Preview:$Preview -ErrorAction Stop
        foreach ($item in $release.Catalog.Items)
        {
            if (-not $Name -or $item.Name -in $Name)
            {
                foreach ($file in $item.Files)
                {
                    [PSCustomObject] @{
                        Name    = $item.Name
                        Type    = $item.Type
                        Path    = $file.Path
                        Size    = $file.Size
                        SHA256  = $file.SHA256
                        Version = $release.Catalog.Version
                    }
                }
            }
        }
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }
}
