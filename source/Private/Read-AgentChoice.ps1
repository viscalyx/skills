<#
    .SYNOPSIS
        Review a list of selections.

    .DESCRIPTION
        Offer a comma-separated choice with defaults and check each name.

    .PARAMETER Prompt
        The question to display to the user.

    .PARAMETER Choices
        Names that the user can select.

    .PARAMETER Default
        Values to keep if the user presses Enter.

    .PARAMETER Required
        Require at least one choice.

    .PARAMETER Single
        Show a menu for one choice. The first entry is the default.

    .INPUTS
        None.

    .OUTPUTS
        `System.String`

        Each selected name.

    .EXAMPLE
        Read-AgentChoice -Prompt 'Choose agents' -Choices 'Codex','ClaudeCode' -Default 'Codex' -Required

    .EXAMPLE
        Read-AgentChoice -Prompt 'Save selection?' -Choices '&No','&Yes' -Single
#>
function Read-AgentChoice
{
    [CmdletBinding()]
    [OutputType([System.String])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Prompt,

        [Parameter(Mandatory = $true)]
        [System.String[]]
        $Choices,

        [Parameter()]
        [System.String[]]
        $Default,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Required,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Single
    )

    if ($Single)
    {
        try
        {
            $options = [System.Management.Automation.Host.ChoiceDescription[]] $Choices
            $answer = $Host.UI.PromptForChoice('Viscalyx.Skills', $Prompt, $options, 0)
            return $Choices[$answer].Replace('&', '')
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }
    }

    $question = $script:localizedData.Read_AgentChoice_Prompt -f $Prompt, ($Default -join ', ')

    do
    {
        try
        {
            $answer = Read-Host -Prompt $question -ErrorAction 'Stop'
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }

        if ($answer -eq '-' -and -not $Required)
        {
            return
        }

        $names = $Default

        if (-not [System.String]::IsNullOrWhiteSpace($answer))
        {
            $names = $answer.Trim() -split '\s*,\s*'
        }

        $names = @($names | Where-Object -FilterScript { $_ })
        $invalid = @($names | Where-Object -FilterScript { $_ -notin $Choices })

        if (-not $invalid.Count -and ($names.Count -or -not $Required))
        {
            return $names | Sort-Object -Unique
        }

        Write-Warning -Message ($script:localizedData.Read_AgentChoice_Invalid -f ($Choices -join ', '))
    }
    while ($true)
}
