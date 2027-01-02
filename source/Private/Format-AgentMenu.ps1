<#
    .SYNOPSIS
        Render one frame of the installer menu.

    .DESCRIPTION
        Keep a scrolling list above a fixed description and shortcut area.
        Use plain numbered lines for line-oriented hosts.

    .PARAMETER Menu
        Current menu state and labels.

    .PARAMETER Rows
        Choices in the current view.

    .PARAMETER Width
        Available columns for the menu.

    .PARAMETER Height
        Available terminal rows. Zero selects numbered output.

    .PARAMETER Color
        Use terminal colors and inverse video.

    .INPUTS
        None.

    .OUTPUTS
        `System.String`

        Lines of the current frame.

    .EXAMPLE
        Format-AgentMenu -Menu $menu -Rows $rows -Width 80 -Height 24 -Color

    .EXAMPLE
        Format-AgentMenu -Menu $menu -Rows $rows -Width 80
#>
function Format-AgentMenu
{
    [CmdletBinding()]
    [OutputType([System.String])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Collections.Hashtable]
        $Menu,

        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [System.Object[]]
        $Rows,

        [Parameter(Mandatory = $true)]
        [System.Int32]
        $Width,

        [Parameter()]
        [System.Int32]
        $Height,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Color
    )

    $labels = $Menu.Labels
    $step = $Menu.Steps[$Menu.Index]
    $last = $Menu.Index -eq $Menu.Steps.Count - 1
    $current = $Menu.Cursor
    $choice = $Rows[$current]
    $included = $Menu.Resolved.Included
    $summary = $labels.Counts -f $included.Where({ $_.Type -eq 'Skill' }).Count,
        $included.Where({ $_.Type -eq 'Instruction' }).Count, $included.Where({ $_.Type -eq 'Helper' }).Count
    $summary += ' | ' + ($labels.Required -f $Menu.Resolved.RequiredBy.Count)
    $position = $labels.Step -f ($Menu.Index + 1), $Menu.Steps.Count
    $heading = @('Viscalyx.Skills', $labels[$step]) + $Menu.Path -join ' > '
    $status = $Menu.Message
    if ($Menu.Search -or $Menu.Filter)
    {
        $status = '{0}  {1}' -f $labels.Filter, $Menu.Filter
    }

    $section = ''
    $selectedLine = 0
    $lines = [System.Collections.Generic.List[System.String]]::new()
    $escape = [char] 27
    $reset = "$escape[0m"
    $colors = @{
        '[x]' = 32
        '[-]' = 33
    }
    for ($index = 0; $index -lt $Rows.Count; $index++)
    {
        $row = $Rows[$index]
        if ($row.Section -ne $section)
        {
            $section = $row.Section
            $lines.Add($section)
        }

        $prefix = '  '
        $marker = $row.Marker
        if ($index -eq $current)
        {
            $selectedLine = $lines.Count
            $prefix = '> '
            if ($marker -eq '( )')
            {
                $marker = '(*)'
            }
        }

        if (-not $Height)
        {
            $prefix += '{0,2}. ' -f ($index + 1)
        }

        $line = "$prefix$marker $($row.Title)"
        if ($row.Expandable)
        {
            $line += ' >'
        }

        if ($Height -and $line.Length -gt $Width)
        {
            $line = $line.Substring(0, $Width - 3) + '...'
        }

        if ($Color)
        {
            if ($index -eq $current)
            {
                $line = "$escape[7m" + $line.PadRight($Width) + $reset
            }
            elseif ($marker -eq '[*]')
            {
                $line = "$escape[90m$line$reset"
            }
            elseif ($colors[$marker])
            {
                $line = $line.Replace($marker, "$escape[$($colors[$marker])m$marker$reset")
            }

            $line = $line.Replace(' >', " $escape[36m>$reset")
        }

        $lines.Add($line)
    }

    if (-not $Rows.Count)
    {
        $lines.Add($labels.Empty)
    }

    $info = @(foreach ($detail in $choice.Details)
    {
        $text = ($detail -replace '\s+', ' ').Trim()
        while ($text.Length -gt $Width)
        {
            $split = $text.LastIndexOf(' ', $Width)
            if ($split -lt 1)
            {
                $split = $Width
            }

            $text.Substring(0, $split)
            $text = $text.Substring($split).TrimStart()
        }

        $text
    })

    if (-not $Height)
    {
        $heading
        $status
        foreach ($text in $lines)
        {
            $text
        }

        foreach ($text in $info)
        {
            $text
        }

        $summary
        $position
        if ($step -eq 'Content')
        {
            $labels.NumberOpen
            if (-not $Menu.Path)
            {
                $labels.NumberAll
            }
            elseif ($Menu.Path.Count -eq 1)
            {
                $labels.NumberOpenGroup
            }
        }

        if ($Menu.Index)
        {
            $labels.NumberPrevious
        }

        if ($last)
        {
            $labels.NumberInstall
        }
        else
        {
            $labels.Number
        }

        return
    }

    $keys = @($labels.Navigate)
    if ($Menu.Search)
    {
        $keys += $labels.Apply, $labels.Clear
    }
    else
    {
        if ($choice.Expandable)
        {
            $keys += $labels.Open
        }

        if ($Menu.Path)
        {
            $keys += $labels.Parent
        }

        if ($step -in 'Content', 'Agents')
        {
            $keys += $labels.Toggle
        }

        if ($step -eq 'Content')
        {
            if ($Menu.Path.Count -le 1)
            {
                $keys += $labels.All
            }

            $keys += $labels.Search
        }

        if ($Menu.Index)
        {
            $keys += $labels.Previous
        }

        if ($last)
        {
            $keys += $labels.Install
        }
        else
        {
            $keys += $labels.Continue
        }

        if ($Menu.Filter)
        {
            $keys += $labels.Clear
        }
        else
        {
            $keys += $labels.Cancel
        }
    }

    $infoSize = [System.Math]::Min(8, [System.Math]::Max(3, [int] ($Height / 4)))
    if ($info.Count -gt $infoSize)
    {
        $keys += $labels.Details
    }

    $footer = @()
    $line = ''
    foreach ($key in $keys)
    {
        if ($line.Length + $key.Length + 3 -gt $Width)
        {
            $footer += $line
            $line = ''
        }

        $line = "$line   $key".TrimStart()
    }

    $footer += $line
    $space = $Height - $infoSize - $footer.Count - 6
    $start = [System.Math]::Max(0, [System.Math]::Min($selectedLine - [int] ($space / 2), $lines.Count - $space))
    $offset = [System.Math]::Max(0, [System.Math]::Min($Menu.Offset, $info.Count - $infoSize))
    $Menu.Offset = $offset
    $border = '-' * $Width
    if ($heading.Length -gt $Width)
    {
        $heading = '...' + $heading.Substring($heading.Length - $Width + 3)
    }

    $heading
    $status.Substring(0, [System.Math]::Min($Width, $status.Length))
    for ($index = $start; $index -lt $start + $space; $index++)
    {
        if ($index -lt $lines.Count)
        {
            $lines[$index]
        }
        else
        {
            ''
        }
    }

    $border
    for ($index = $offset; $index -lt $offset + $infoSize; $index++)
    {
        [System.String] $info[$index]
    }

    $border
    $summary
    $position
    foreach ($line in $footer)
    {
        if ($Color)
        {
            "$escape[90m" + ($line -replace '(^|   )(\S+)', ('$1' + "$escape[36m" + '$2' + "$escape[90m")) + $reset
        }
        else
        {
            $line
        }
    }
}
