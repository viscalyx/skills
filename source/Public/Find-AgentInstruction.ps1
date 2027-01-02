<#
    .SYNOPSIS
        List published instructions.

    .DESCRIPTION
        Search the release catalog by name or description without downloading the archive.

    .PARAMETER Name
        Filter by name. Wildcards are accepted.

    .PARAMETER Search
        Find text in a name or description.

    .PARAMETER Group
        Limit the results to a group.

    .PARAMETER Version
        Select a published release by version, with or without the v prefix.

    .PARAMETER Preview
        Select the most recently published preview release.

    .INPUTS
        None.

    .OUTPUTS
        `System.Management.Automation.PSObject`

        List published instructions.

    .EXAMPLE
        Find-AgentInstruction -Name '*powershell*'

    .EXAMPLE
        Find-AgentInstruction -Search test -Preview

    .EXAMPLE
        Find-AgentInstruction -Group general -Version 1.0.0
#>
function Find-AgentInstruction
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
        $Group,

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
            if ($item.Type -eq 'Instruction' -and
                (-not $Group -or $Group -in $item.Groups) -and
                $item.Name -like $Name -and
                (-not $Search -or "$($item.Name) $($item.Description)" -match [regex]::Escape($Search)))
            {
                $item
            }
        }
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }
}
