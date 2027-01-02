<#
    .SYNOPSIS
        Translate keyboard and numbered input into menu actions.

    .DESCRIPTION
        Read one key from the console or accept a numbered command from
        a line-oriented host. Keep cursor positions zero based.

    .PARAMETER Menu
        Current view, cursor position and search state.

    .PARAMETER Count
        Number of visible choices in the filtered list.

    .PARAMETER Keyboard
        Read one key without echoing it to the console.

    .INPUTS
        None.

    .OUTPUTS
        `System.String`

        A menu action or a request to redraw.

    .EXAMPLE
        Read-AgentMenuKey -Menu $menu -Count 5 -Keyboard

    .EXAMPLE
        Read-AgentMenuKey -Menu $menu -Count 5
#>
function Read-AgentMenuKey
{
    [CmdletBinding()]
    [OutputType([System.String])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Collections.Hashtable]
        $Menu,

        [Parameter(Mandatory = $true)]
        [System.Int32]
        $Count,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Keyboard
    )

    try
    {
        if ($Keyboard)
        {
            $inputKey = [System.Console]::ReadKey($true)
            $key = $inputKey.Key.ToString()
            if ($Menu.Search)
            {
                if ($key -eq 'Backspace' -and $Menu.Filter.Length)
                {
                    $Menu.Filter = $Menu.Filter.Substring(0, $Menu.Filter.Length - 1)
                }
                elseif (-not [System.Char]::IsControl($inputKey.KeyChar))
                {
                    $Menu.Filter += $inputKey.KeyChar
                }
                elseif ($key -in 'Enter', 'DownArrow', 'UpArrow')
                {
                    $Menu.Search = $false
                }
                elseif ($key -eq 'Escape')
                {
                    return 'Escape'
                }

                $Menu.Cursor = 0
                return 'Refresh'
            }

            if ($inputKey.KeyChar -eq '/')
            {
                return 'Search'
            }

            return $key
        }

        $answer = Read-Host -Prompt $Menu.Labels.Input -ErrorAction 'Stop'
        if ($null -eq $answer)
        {
            return 'Cancel'
        }

        switch -Regex ($answer.Trim())
        {
            '^$'
            {
                return 'Enter'
            }
            '^q$'
            {
                return 'Cancel'
            }
            '^b$'
            {
                return 'Backspace'
            }
            '^<$'
            {
                return 'LeftArrow'
            }
            '^a$'
            {
                return 'A'
            }
            '^/(.*)$'
            {
                if ($Menu.Steps[$Menu.Index] -eq 'Content')
                {
                    $Menu.Filter = $Matches[1]
                    $Menu.Cursor = 0
                }

                return 'Refresh'
            }
            '^([>?a]?)([0-9]{1,6})$'
            {
                $position = [int] $Matches[2] - 1
                if ($position -ge 0 -and $position -lt $Count)
                {
                    $Menu.Cursor = $position
                    switch ($Matches[1])
                    {
                        '>'
                        {
                            return 'RightArrow'
                        }
                        '?'
                        {
                            return 'Refresh'
                        }
                        'a'
                        {
                            return 'A'
                        }
                        default
                        {
                            return 'Spacebar'
                        }
                    }
                }
            }
        }

        return 'Refresh'
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }
}
