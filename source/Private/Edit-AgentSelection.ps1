<#
    .SYNOPSIS
        Toggle an item or group in a selection.

    .DESCRIPTION
        Keep temporary group choices separate from saved preferences.
        Shared items remain selected through other groups.

    .PARAMETER Selection
        Preferences to change in memory.

    .PARAMETER History
        Group selections suspended in this menu session.

    .PARAMETER Name
        Name of the item or group.

    .PARAMETER Members
        Names that belong to a group. Omit for an individual item.

    .PARAMETER All
        Select the complete group and clear its exclusions.

    .PARAMETER RequiredBy
        Items that lock a dependency.

    .INPUTS
        None.

    .OUTPUTS
        None.

    .EXAMPLE
        Edit-AgentSelection -Selection $selection -History $history -Name tdd -RequiredBy $locks

    .EXAMPLE
        Edit-AgentSelection -Selection $selection -History $history -Name general -Members $members

    .EXAMPLE
        Edit-AgentSelection -Selection $selection -History $history -Name general -Members $members -All
#>
function Edit-AgentSelection
{
    [CmdletBinding(DefaultParameterSetName = 'Item')]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSObject]
        $Selection,

        [Parameter(Mandatory = $true)]
        [System.Collections.Hashtable]
        $History,

        [Parameter(Mandatory = $true)]
        [System.String]
        $Name,

        [Parameter(Mandatory = $true, ParameterSetName = 'Group')]
        [AllowEmptyCollection()]
        [System.String[]]
        $Members,

        [Parameter(ParameterSetName = 'Group')]
        [System.Management.Automation.SwitchParameter]
        $All,

        [Parameter(Mandatory = $true, ParameterSetName = 'Item')]
        [System.Collections.Hashtable]
        $RequiredBy
    )

    if (-not $PSBoundParameters.ContainsKey('Members'))
    {
        if ($RequiredBy[$Name])
        {
            return
        }

        # A later individual decision supersedes all suspended selections.
        foreach ($saved in $History.Values)
        {
            $saved.Items = @($saved.Items -ne $Name)
        }

        if ($Name -in $Selection.Items)
        {
            $Selection.ExplicitItems = @($Selection.ExplicitItems -ne $Name)
            $Selection.Exclusions += @($Name)
        }
        else
        {
            $Selection.Exclusions = @($Selection.Exclusions -ne $Name)
            $Selection.ExplicitItems += @($Name)
        }

        return
    }

    $active = $Name -in $Selection.Groups
    $individual = @($Selection.ExplicitItems | Where-Object -FilterScript { $_ -in $Members })
    if ($All -or (-not $active -and -not $individual.Count -and -not $History.ContainsKey($Name)))
    {
        $History.Remove($Name)
        if (-not $active)
        {
            $Selection.Groups += @($Name)
        }

        $Selection.Exclusions = @($Selection.Exclusions | Where-Object -FilterScript { $_ -notin $Members })
    }
    elseif ($History.ContainsKey($Name))
    {
        $saved = $History[$Name]
        if ($saved.Active)
        {
            $Selection.Groups += @($Name)
        }

        $Selection.ExplicitItems += @($saved.Items | Where-Object -FilterScript { $_ -notin $Selection.Exclusions })
        $History.Remove($Name)
    }
    else
    {
        $History[$Name] = @{
            Active = $active
            Items = $individual
        }

        $Selection.Groups = @($Selection.Groups -ne $Name)
        $Selection.ExplicitItems = @($Selection.ExplicitItems | Where-Object -FilterScript { $_ -notin $Members })
    }
}
