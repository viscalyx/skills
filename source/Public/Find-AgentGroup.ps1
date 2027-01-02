<#
    .SYNOPSIS
        List published groups.

    .DESCRIPTION
        Search the release catalog by name or description without downloading the archive.

    .PARAMETER Name
        Filter by name. Wildcards are accepted.

    .PARAMETER Search
        Find text in a name or description.

    .PARAMETER Version
        Select a published release by version, with or without the v prefix.

    .PARAMETER Preview
        Select the most recently published preview release.

    .INPUTS
        None.

    .OUTPUTS
        `System.Management.Automation.PSObject`

        List published groups.

    .EXAMPLE
        Find-AgentGroup -Name 'dsc*'

    .EXAMPLE
        Find-AgentGroup -Search test -Preview

    .EXAMPLE
        Find-AgentGroup -Version 1.0.0
#>
function Find-AgentGroup
{
    [CmdletBinding()]
    [OutputType([System.Management.Automation.PSObject])]
    param
    (
        [Parameter()]
        [System.String]
        $Name = '*',

        [Parameter()]
        [System.String]
        $Search,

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
        foreach ($item in $release.Catalog.Groups)
        {
            if ($item.Name -like $Name -and
                (-not $Search -or "$($item.Name) $($item.Description)" -match [regex]::Escape($Search)))
            {
                $members = $release.Catalog.Items | Where-Object { $item.Name -in $_.Groups }
                [PSCustomObject] @{
                    Name        = $item.Name
                    Description = $item.Description
                    Members     = @($members | Select-Object -ExpandProperty Name)
                }
            }
        }
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }
}
