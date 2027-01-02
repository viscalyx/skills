<#
    .SYNOPSIS
        Map catalog items to their destination files.

    .DESCRIPTION
        Review missing saved items before an update. Resolve the dependency
        graph for the remaining items and omit unused dependencies.

    .PARAMETER Catalog
        Catalog from the selected release.

    .PARAMETER Selection
        Selection preferences. A request to remove a missing item changes this object.

    .PARAMETER Agent
        Target agents for this operation.

    .PARAMETER Scope
        The project or the current user's profile.

    .PARAMETER Destination
        Root directory of the target project.

    .PARAMETER NewItem
        New members of selected groups that have no previous installation.

    .PARAMETER Update
        Check for missing saved items.

    .PARAMETER Force
        Warn and skip missing saved items without prompting.

    .INPUTS
        None.

    .OUTPUTS
        `System.Management.Automation.PSCustomObject`

        Items in dependency order with their file destinations.

    .EXAMPLE
        Get-AgentInstallationPlan -Catalog $catalog -Selection $selection -Agent Codex -Scope Project -Destination .
#>
function Get-AgentInstallationPlan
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

        [Parameter(Mandatory = $true)]
        [System.String[]]
        $Agent,

        [Parameter(Mandatory = $true)]
        [System.String]
        $Scope,

        [Parameter(Mandatory = $true)]
        [System.String]
        $Destination,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Update,

        [Parameter()]
        [System.String[]]
        $NewItem,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Force
    )

    try
    {
        $names = @($Selection.Items | Where-Object -FilterScript { $_ -notin $Selection.Exclusions } | Sort-Object -Unique)

        if (-not $names.Count)
        {
            return
        }

        $items = @(Resolve-AgentDependency -Catalog $Catalog -Name $names -ErrorAction 'Stop')
        $plans = @{}
        $decisions = @{}

        foreach ($target in $Agent)
        {
            $plans[$target] = @{}
            $parameters = @{
                Scope = $Scope
                Destination = $Destination
                Agent = $target
                ErrorAction = 'Stop'
            }

            foreach ($item in $items)
            {
                $files = foreach ($file in $item.Files)
                {
                    $path = Resolve-AgentDestination -Path $file.Path @parameters

                    if (-not $path)
                    {
                        $message = $script:localizedData.Get_AgentInstallationPlan_Unsupported -f $item.Name, $target, $Scope
                        Write-Warning -Message $message
                        break
                    }

                    [PSCustomObject] @{
                        Path = $path
                        Source = $file
                        Content = $null
                    }
                }

                if (-not $files)
                {
                    continue
                }

                $entry = @($files)[0]

                if ($item.Type -eq 'Skill')
                {
                    $entry = $files | Where-Object -FilterScript { $_.Source.Path -match '/SKILL\.md$' }
                }

                $missing = -not (Test-Path -LiteralPath $entry.Path -PathType Leaf -ErrorAction 'Stop')
                $skip = $false

                if ($Update -and $missing -and $item.Name -in $names -and $item.Name -notin $NewItem)
                {
                    if (-not $decisions.ContainsKey($entry.Path))
                    {
                        if ($Force)
                        {
                            $message = $script:localizedData.Get_AgentInstallationPlan_Missing -f $item.Name, $entry.Path
                            Write-Warning -Message $message
                            $decisions[$entry.Path] = 'Skip'
                        }
                        else
                        {
                            $question = $script:localizedData.Get_AgentInstallationPlan_Question -f $item.Name, $entry.Path
                            $options = @('&Skip', '&Install', '&Remove')
                            $decisions[$entry.Path] = Read-AgentChoice -Prompt $question -Choices $options -ErrorAction 'Stop'
                        }
                    }

                    $skip = $decisions[$entry.Path] -ne 'Install'

                    if ($decisions[$entry.Path] -eq 'Remove' -and $item.Name -in $Selection.Items)
                    {
                        $Selection.Items = @($Selection.Items -ne $item.Name)
                        $Selection.ExplicitItems = @($Selection.ExplicitItems -ne $item.Name)

                        if ($item.Groups | Where-Object -FilterScript { $_ -in $Selection.Groups })
                        {
                            $Selection.Exclusions += $item.Name
                        }
                    }
                }

                $plans[$target][$item.Name] = [PSCustomObject] @{
                    Agent = $target
                    Item = $item
                    Files = @($files)
                    Missing = $missing
                    Skip = $skip
                    Required = $item.Name -notin $names
                }
            }
        }

        foreach ($target in $Agent)
        {
            $plan = $plans[$target]
            $roots = @($Selection.Items | Where-Object -FilterScript { $plan[$_] -and -not $plan[$_].Skip })

            if (-not $roots.Count)
            {
                continue
            }

            $included = Resolve-AgentDependency -Catalog $Catalog -Name $roots -ErrorAction 'Stop'

            foreach ($item in $included)
            {
                if ($plan[$item.Name])
                {
                    $plan[$item.Name]
                }
            }
        }
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }
}
