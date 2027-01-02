<#
    .SYNOPSIS
        Review installer choices without changing destination files.

    .DESCRIPTION
        Navigate content, agent, guidance and preference views. Edit the
        in-memory selection and return installation options on confirmation.
        Escape outside a filter cancels without returning an answer.

    .PARAMETER Catalog
        The current release catalog.

    .PARAMETER Selection
        Preferences to edit in this session.

    .PARAMETER Parameters
        Explicit installer arguments that determine which steps to show.

    .PARAMETER ManifestPath
        Destination for saved preferences.

    .INPUTS
        None.

    .OUTPUTS
        `System.Management.Automation.PSCustomObject`

        Guidance and save choices, or no output on cancellation.

    .EXAMPLE
        Read-AgentMenu -Catalog $catalog -Selection $selection -Parameters @{} -ManifestPath './skills.json'
#>
function Read-AgentMenu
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
        [System.Collections.IDictionary]
        $Parameters,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ManifestPath
    )

    $labels = @{
        Content = $script:localizedData.Read_AgentMenu_Content
        Agents = $script:localizedData.Read_AgentMenu_Agents
        Guidance = $script:localizedData.Read_AgentMenu_Guidance
        Save = $script:localizedData.Read_AgentMenu_Save
        SavePath = $script:localizedData.Read_AgentMenu_SavePath
        Yes = $script:localizedData.Read_AgentMenu_Yes
        No = $script:localizedData.Read_AgentMenu_No
        Skip = $script:localizedData.Read_AgentMenu_Skip
        Project = $script:localizedData.Read_AgentMenu_Project
        CurrentUser = $script:localizedData.Read_AgentMenu_CurrentUser
        Print = $script:localizedData.Read_AgentMenu_Print
        Skill = $script:localizedData.Read_AgentMenu_Skill
        Instruction = $script:localizedData.Read_AgentMenu_Instruction
        Helper = $script:localizedData.Read_AgentMenu_Helper
        Requires = $script:localizedData.Read_AgentMenu_Requires
        RequiredBy = $script:localizedData.Read_AgentMenu_RequiredBy
        Groups = $script:localizedData.Read_AgentMenu_Groups
        Related = $script:localizedData.Read_AgentMenu_Related
        Counts = $script:localizedData.Read_AgentMenu_Counts
        Required = $script:localizedData.Read_AgentMenu_Required
        Step = $script:localizedData.Read_AgentMenu_Step
        Filter = $script:localizedData.Read_AgentMenu_Filter
        Empty = $script:localizedData.Read_AgentMenu_Empty
        AgentRequired = $script:localizedData.Read_AgentMenu_AgentRequired
        Navigate = $script:localizedData.Read_AgentMenu_Navigate
        Open = $script:localizedData.Read_AgentMenu_Open
        Parent = $script:localizedData.Read_AgentMenu_Parent
        Toggle = $script:localizedData.Read_AgentMenu_Toggle
        All = $script:localizedData.Read_AgentMenu_All
        Search = $script:localizedData.Read_AgentMenu_Search
        Previous = $script:localizedData.Read_AgentMenu_Previous
        Continue = $script:localizedData.Read_AgentMenu_Continue
        Install = $script:localizedData.Read_AgentMenu_Install
        Cancel = $script:localizedData.Read_AgentMenu_Cancel
        Clear = $script:localizedData.Read_AgentMenu_Clear
        Apply = $script:localizedData.Read_AgentMenu_Apply
        Details = $script:localizedData.Read_AgentMenu_Details
        Number = $script:localizedData.Read_AgentMenu_Number
        NumberInstall = $script:localizedData.Read_AgentMenu_NumberInstall
        NumberOpen = $script:localizedData.Read_AgentMenu_NumberOpen
        NumberAll = $script:localizedData.Read_AgentMenu_NumberAll
        NumberPrevious = $script:localizedData.Read_AgentMenu_NumberPrevious
        Input = $script:localizedData.Read_AgentMenu_Input
        Follow = $script:localizedData.Read_AgentMenu_Follow
        Individual = $script:localizedData.Read_AgentMenu_Individual
        Reason = $script:localizedData.Read_AgentMenu_Reason
        NumberOpenGroup = $script:localizedData.Read_AgentMenu_NumberOpenGroup
    }

    # Keep diagnostic identifiers out of the checklist and its shortcut bar.
    foreach ($key in @($labels.Keys))
    {
        $labels[$key] = $labels[$key] -replace ' \(RAM\d+\)$', ''
    }

    $steps = @('Content')
    $answers = @{
        Guidance = 'Skip'
        Save = 'No'
    }

    if (-not $Parameters.ContainsKey('Agent'))
    {
        $steps += 'Agents'
    }

    if ($Parameters.ContainsKey('Guidance'))
    {
        $answers.Guidance = $Parameters['Guidance']
    }
    else
    {
        $steps += 'Guidance'
    }

    if (-not $Parameters.ContainsKey('SaveSelection'))
    {
        $steps += 'Save'
    }
    elseif ($Parameters['SaveSelection'])
    {
        $answers.Save = 'Yes'
    }

    $menu = @{
        Selection = $Selection
        Labels = $labels
        Steps = $steps
        ManifestPath = $ManifestPath
        Index = 0
        Path = @()
        Cursor = 0
        Offset = 0
        Filter = ''
        Search = $false
        Message = ''
        Options = @{
            Agents = @('Codex', 'GitHubCopilot', 'ClaudeCode')
            Guidance = @('Skip', 'Project', 'CurrentUser', 'Print')
            Save = @('No', 'Yes')
        }
        Items = @{}
        Groups = [ordered] @{}
        Members = @{}
    }

    foreach ($item in $Catalog.Items)
    {
        $menu.Items[$item.Name] = $item
    }

    foreach ($group in $Catalog.Groups)
    {
        $menu.Groups[$group.Name] = $group
        $menu.Members[$group.Name] = @($Catalog.Items.Where({ $group.Name -in $_.Groups }))
    }

    $history = @{}
    $parents = [System.Collections.Generic.Stack[System.Object]]::new()
    $positions = @{}
    $screen = $false
    $escape = [char] 27
    $restore = "$escape[0m$escape[?25h$escape[?1049l"
    try
    {
        $menu.Resolved = Resolve-AgentSelection -Catalog $Catalog -Selection $Selection -ErrorAction 'Stop'
        $keyboard = $PSVersionTable.PSVersion.Major -ge 7 -and $Host.Name -eq 'ConsoleHost' -and
            $Host.UI.SupportsVirtualTerminal -and $env:TERM -ne 'dumb' -and
            -not [System.Console]::IsInputRedirected -and -not [System.Console]::IsOutputRedirected
        while ($true)
        {
            $step = $steps[$menu.Index]
            $rows = @(Get-AgentMenuView -Menu $menu -Step $step -Path $menu.Path -Filter $menu.Filter -ErrorAction 'Stop')
            $menu.Cursor = [System.Math]::Max(0, [System.Math]::Min($menu.Cursor, $rows.Count - 1))
            $layout = @{
                Menu = $menu
                Rows = $rows
                Width = 80
                ErrorAction = 'Stop'
            }

            if ($keyboard)
            {
                $width = [System.Console]::WindowWidth - 1
                $height = [System.Console]::WindowHeight - 1
                $keyboard = $width -ge 60 -and $height -ge 17
                if ($keyboard)
                {
                    $layout.Width = $width
                    $layout.Height = $height
                    $plainText = $PSVersionTable.PSVersion -ge [System.Version] '7.2' -and
                        $PSStyle.OutputRendering -eq 'PlainText'
                    $layout.Color = -not ($plainText -or (Test-Path -LiteralPath 'Env:NO_COLOR'))
                    if (-not $screen)
                    {
                        $screen = $true
                        $Host.UI.Write("$escape[?1049h$escape[?25l")
                    }
                }
            }

            $frame = @(Format-AgentMenu @layout)
            if ($keyboard)
            {
                $body = $frame -join ("$escape[K" + [System.Environment]::NewLine)
                $Host.UI.Write("$escape[H$body$escape[J")
            }
            else
            {
                if ($screen)
                {
                    $Host.UI.Write($restore)
                    $screen = $false
                    $menu.Search = $false
                }

                Write-Information -MessageData ($frame -join [System.Environment]::NewLine) -InformationAction Continue
            }

            $action = Read-AgentMenuKey -Menu $menu -Count $rows.Count -Keyboard:$keyboard -ErrorAction 'Stop'
            $row = $rows[$menu.Cursor]
            $menu.Message = ''
            if ($action -notin 'PageUp', 'PageDown')
            {
                $menu.Offset = 0
            }

            switch ($action)
            {
                'Cancel'
                {
                    return
                }
                'Escape'
                {
                    if (-not ($menu.Search -or $menu.Filter))
                    {
                        return
                    }

                    $menu.Search = $false
                    $menu.Filter = ''
                    $menu.Cursor = 0
                }
                'Search'
                {
                    if ($step -eq 'Content')
                    {
                        $menu.Search = $true
                    }
                }
                'PageUp'
                {
                    $menu.Offset--
                }
                'PageDown'
                {
                    $menu.Offset++
                }
                'DownArrow'
                {
                    $menu.Cursor++
                }
                'UpArrow'
                {
                    $menu.Cursor--
                }
                'RightArrow'
                {
                    if ($row.Expandable -and $row.Name -notin $menu.Path)
                    {
                        $parents.Push(@{
                            Cursor = $menu.Cursor
                            Filter = $menu.Filter
                            Path = $menu.Path
                        })
                        $menu.Path += $row.Name
                        $menu.Cursor = 0
                        $menu.Filter = ''
                    }
                }
                'LeftArrow'
                {
                    if ($menu.Path.Count -and $parents.Count)
                    {
                        $parent = $parents.Pop()
                        $menu.Path = $parent.Path
                        $menu.Cursor = $parent.Cursor
                        $menu.Filter = $parent.Filter
                    }
                }
                { $_ -in 'Spacebar', 'A' }
                {
                    if (-not $row)
                    {
                        break
                    }

                    if ($step -eq 'Agents' -and $action -eq 'Spacebar')
                    {
                        if ($row.Name -in $Selection.Agents)
                        {
                            $Selection.Agents = @($Selection.Agents -ne $row.Name)
                        }
                        else
                        {
                            $Selection.Agents += $row.Name
                        }
                    }
                    elseif ($step -eq 'Content')
                    {
                        $edit = @{
                            Name = $row.Name
                            Selection = $Selection
                            History = $history
                            ErrorAction = 'Stop'
                        }

                        if ($action -eq 'A')
                        {
                            if ($menu.Path.Count -gt 1)
                            {
                                break
                            }

                            $edit.All = $true
                            if ($menu.Path)
                            {
                                $edit.Name = $menu.Path[0]
                            }
                        }

                        if (-not $menu.Path -or $edit.All)
                        {
                            $edit.Members = @($menu.Members[$edit.Name].Name)
                        }
                        else
                        {
                            $edit.RequiredBy = $menu.Resolved.RequiredBy
                        }

                        Edit-AgentSelection @edit
                        $menu.Resolved = Resolve-AgentSelection -Catalog $Catalog -Selection $Selection -ErrorAction 'Stop'
                    }
                }
                { $_ -in 'Enter', 'Backspace' }
                {
                    $next = $menu.Index - 1
                    if ($action -eq 'Enter')
                    {
                        if ($step -eq 'Agents' -and -not $Selection.Agents.Count)
                        {
                            $menu.Message = $labels.AgentRequired
                            break
                        }

                        if ($answers.ContainsKey($step))
                        {
                            $answers[$step] = $row.Name
                        }

                        $next = $menu.Index + 1
                        if ($next -eq $steps.Count)
                        {
                            return [PSCustomObject] @{
                                Guidance = $answers.Guidance
                                SaveSelection = $answers.Save -eq 'Yes'
                            }
                        }
                    }

                    if ($next -ge 0)
                    {
                        $positions[$step] = @{
                            Cursor = $menu.Cursor
                            Filter = $menu.Filter
                            Path = $menu.Path
                        }

                        $menu.Index = $next
                        $position = $positions[$steps[$next]]
                        $menu.Cursor = [int] $position.Cursor
                        $menu.Filter = [string] $position.Filter
                        $menu.Path = @()
                        if ($position)
                        {
                            $menu.Path = $position.Path
                        }
                    }
                }
            }
        }
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }
    finally
    {
        if ($screen)
        {
            $Host.UI.Write($restore)
        }
    }
}
