<#
    .SYNOPSIS
        Expand group and individual choices for a release.

    .DESCRIPTION
        Refresh the selection's root names and return the included items and
        the reasons that dependencies cannot be removed.

    .PARAMETER Catalog
        The current release catalog.

    .PARAMETER Selection
        Preferences with separate group names, explicit items and exclusions.

    .PARAMETER PreviousItem
        Previously selected roots to compare with this release.

    .INPUTS
        None.

    .OUTPUTS
        `System.Management.Automation.PSCustomObject`

        Items in dependency order and a map of direct dependants.

    .EXAMPLE
        Resolve-AgentSelection -Catalog $catalog -Selection $selection

    .EXAMPLE
        Resolve-AgentSelection -Catalog $catalog -Selection $selection -PreviousItem $saved.Items
#>
function Resolve-AgentSelection
{
    [CmdletBinding()]
    [OutputType([System.Management.Automation.PSCustomObject])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSObject]
        $Catalog,

        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSObject]
        $Selection,

        [Parameter()]
        [System.String[]]
        $PreviousItem
    )

    $members = foreach ($item in $Catalog.Items)
    {
        foreach ($group in $item.Groups)
        {
            if ($group -in $Selection.Groups)
            {
                $item.Name
                break
            }
        }
    }

    $names = @($Selection.ExplicitItems) + @($members)
    $roots = $names | Where-Object -FilterScript { $_ -and $_ -notin $Selection.Exclusions }
    $Selection.Items = @($roots | Sort-Object -Unique)
    $included = @()
    if ($Selection.Items.Count)
    {
        try
        {
            $included = @(Resolve-AgentDependency -Catalog $Catalog -Name $Selection.Items -ErrorAction 'Stop')
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }
    }

    foreach ($previous in $PreviousItem)
    {
        if ($previous -notin $included.Name -and $previous -notin $Selection.Exclusions)
        {
            Write-Warning -Message ($script:localizedData.Resolve_AgentSelection_Left -f $previous)
        }
    }

    $requiredBy = @{}
    foreach ($item in $included)
    {
        foreach ($dependency in $item.Dependencies)
        {
            $requiredBy[$dependency] += @($item.Name)
        }
    }

    return [PSCustomObject] @{
        Included = $included
        RequiredBy = $requiredBy
    }
}
