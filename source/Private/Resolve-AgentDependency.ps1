<#
    .SYNOPSIS
        Order items for installation.

    .DESCRIPTION
        Resolve required items once and return each dependency before its consumers.

    .PARAMETER Catalog
        The verified catalog for the selected release.

    .PARAMETER Name
        Names of items selected for installation.

    .INPUTS
        None.

    .OUTPUTS
        `System.Management.Automation.PSCustomObject`

        Each catalog item in installation order.

    .EXAMPLE
        Resolve-AgentDependency -Catalog $release.Catalog -Name 'pester-unit-tests'
#>
function Resolve-AgentDependency
{
    [CmdletBinding()]
    [OutputType([System.Management.Automation.PSCustomObject])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSObject]
        $Catalog,

        [Parameter(Mandatory = $true)]
        [System.String[]]
        $Name
    )

    $items = @{}

    foreach ($item in $Catalog.Items)
    {
        $items[$item.Name] = $item
    }

    $pending = [System.Collections.Generic.List[System.String]]::new($Name)
    $ordered = [System.Collections.Generic.List[System.String]]::new()

    for ($index = 0; $index -lt $pending.Count; $index++)
    {
        $current = $pending[$index]

        if (-not $items.ContainsKey($current))
        {
            $message = $script:localizedData.Resolve_AgentDependency_Missing -f $current
            $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new(
                [System.Exception]::new($message), 'AgentItemNotFound', 'ObjectNotFound', $current
            ))
        }

        foreach ($dependency in $items[$current].Dependencies)
        {
            if ($dependency -notin $pending)
            {
                $pending.Add($dependency)
            }
        }
    }

    while ($pending.Count)
    {
        $previousCount = $pending.Count

        foreach ($current in $pending.ToArray())
        {
            $unresolved = @($items[$current].Dependencies | Where-Object -FilterScript { $_ -notin $ordered })

            if (-not $unresolved.Count)
            {
                $ordered.Add($current)
                $null = $pending.Remove($current)
            }
        }

        if ($previousCount -eq $pending.Count)
        {
            $message = $script:localizedData.Resolve_AgentDependency_Cycle -f ($pending -join ', ')
            $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new(
                [System.Exception]::new($message), 'CyclicAgentDependency', 'InvalidData', $pending
            ))
        }
    }

    foreach ($current in $ordered)
    {
        $items[$current]
    }
}
