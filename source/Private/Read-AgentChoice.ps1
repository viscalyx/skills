<#
    .SYNOPSIS
        Choose how to handle a missing item.

    .DESCRIPTION
        Use the host choice prompt to select one action for an update.

    .PARAMETER Prompt
        The question to display to the user.

    .PARAMETER Choices
        Names that the user can select.

    .INPUTS
        None.

    .OUTPUTS
        `System.String`

        Each selected name.

    .EXAMPLE
        Read-AgentChoice -Prompt 'Missing item' -Choices '&Skip', '&Install', '&Remove'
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
        $Choices
    )

    try
    {
        $options = [System.Management.Automation.Host.ChoiceDescription[]] $Choices
        $userInterface = (Get-Host -ErrorAction 'Stop').UI
        $answer = $userInterface.PromptForChoice('Viscalyx.Skills', $Prompt, $options, 0)
        return $Choices[$answer].Replace('&', '')
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }
}
