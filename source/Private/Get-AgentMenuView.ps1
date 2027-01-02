<#
    .SYNOPSIS
        Build the rows for one level of the installer.

    .DESCRIPTION
        Project the shared selection onto group, item and related item
        views. Each row has a marker, a section and searchable details.

    .PARAMETER Menu
        Current preferences, resolved dependencies, catalog indexes and labels.

    .PARAMETER Step
        The installation step to display.

    .PARAMETER Path
        Open group followed by any open items.

    .PARAMETER Filter
        Literal text in the name or description.

    .INPUTS
        None.

    .OUTPUTS
        `System.Management.Automation.PSCustomObject`

        A row for each matching choice.

    .EXAMPLE
        Get-AgentMenuView -Menu $menu -Step Content

    .EXAMPLE
        Get-AgentMenuView -Menu $menu -Step Content -Path powershell -Filter pester
#>
function Get-AgentMenuView
{
    [CmdletBinding()]
    [OutputType([System.Management.Automation.PSCustomObject])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Collections.Hashtable]
        $Menu,

        [Parameter(Mandatory = $true)]
        [System.String]
        $Step,

        [Parameter()]
        [System.String[]]
        $Path,

        [Parameter()]
        [System.String]
        $Filter
    )

    $labels = $Menu.Labels
    $state = $Menu.Resolved
    $sections = [ordered] @{}
    $reasons = @{}
    $groups = $Step -eq 'Content' -and -not $Path
    if ($Step -ne 'Content')
    {
        $sections[''] = $Menu.Options[$Step]
    }
    elseif ($groups)
    {
        $sections[''] = $Menu.Groups.Keys
    }
    elseif ($Path.Count -eq 1)
    {
        $members = $Menu.Members[$Path[0]]
        foreach ($type in @('Skill', 'Instruction', 'Helper'))
        {
            $sections[$labels[$type]] = @($members.Where({ $_.Type -eq $type }).Name)
        }
    }
    else
    {
        $source = $Menu.Items[$Path[-1]]
        $sections[$labels.Requires] = $source.Dependencies
        $sections[$labels.Related] = @(foreach ($link in $source.Recommendations)
        {
            $reasons[$link.Name] = $link.Reason
            $link.Name
        })
    }

    foreach ($section in $sections.GetEnumerator())
    {
        foreach ($name in $section.Value)
        {
            if (-not $name)
            {
                continue
            }

            $marker = '[ ]'
            $title = $name
            $details = @()
            $expandable = $false
            if ($groups)
            {
                $description = $Menu.Groups[$name].Description
                $members = $Menu.Members[$name]
                $count = $members.Where({ $_.Name -in $state.Included.Name }).Count
                $title = '{0}  {1}/{2}' -f $name, $count, $members.Count
                if ($count -and $count -eq $members.Count)
                {
                    $marker = '[x]'
                }
                elseif ($count)
                {
                    $marker = '[-]'
                }

                $details += $labels.Counts -f $members.Where({ $_.Type -eq 'Skill' }).Count,
                    $members.Where({ $_.Type -eq 'Instruction' }).Count, $members.Where({ $_.Type -eq 'Helper' }).Count
                if ($name -in $Menu.Selection.Groups)
                {
                    $details += $labels.Follow
                }
                else
                {
                    $details += $labels.Individual
                }

                $expandable = $true
            }
            elseif ($Step -eq 'Content')
            {
                $item = $Menu.Items[$name]
                $description = $item.Description
                if ($state.RequiredBy[$name])
                {
                    $marker = '[*]'
                    $details += '{0}  {1}' -f $labels.RequiredBy, ($state.RequiredBy[$name] -join ', ')
                }
                elseif ($name -in $state.Included.Name)
                {
                    $marker = '[x]'
                }

                if ($reasons[$name])
                {
                    $details += $labels.Reason -f $source.Name
                    $details += $reasons[$name]
                }

                if ($item.Dependencies)
                {
                    $details += '{0}  {1}' -f $labels.Requires, ($item.Dependencies -join ', ')
                }

                foreach ($link in $item.Recommendations)
                {
                    $details += '{0}  {1} - {2}' -f $labels.Related, $link.Name, $link.Reason
                }

                $details += '{0}  {1}' -f $labels.Groups, ($item.Groups -join ', ')
                $expandable = $name -notin $Path -and [System.Boolean] ($item.Dependencies -or $item.Recommendations)
            }
            elseif ($Step -eq 'Agents')
            {
                $description = $labels.Agents
                if ($name -in $Menu.Selection.Agents)
                {
                    $marker = '[x]'
                }
            }
            else
            {
                $title = $labels[$name]
                $description = $labels[$Step]
                if ($Step -eq 'Save')
                {
                    $description = $labels.SavePath -f $Menu.ManifestPath
                }

                $marker = '( )'
            }

            if ($Filter -and "$title $description".IndexOf($Filter, [System.StringComparison]::OrdinalIgnoreCase) -lt 0)
            {
                continue
            }

            [PSCustomObject] @{
                Name = $name
                Title = $title
                Marker = $marker
                Section = $section.Key
                Details = @($description) + $details
                Expandable = $expandable
            }
        }
    }
}
