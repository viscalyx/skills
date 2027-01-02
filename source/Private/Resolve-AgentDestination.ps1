<#
    .SYNOPSIS
        Find an absolute destination for a release file.

    .DESCRIPTION
        Map each archive path to a directory supported by the selected agent and scope.

    .PARAMETER Path
        Use a path relative to the release root.

    .PARAMETER Agent
        Select the agent that reads the files.

    .PARAMETER Scope
        Use the project directory or the current user profile.

    .PARAMETER Destination
        Use this directory as the project root.

    .INPUTS
        None.

    .OUTPUTS
        `System.String`

        Find an absolute destination for a release file.

    .EXAMPLE
        Resolve-AgentDestination -Path skills/grilling/SKILL.md -Agent ClaudeCode

    .EXAMPLE
        Resolve-AgentDestination -Path instructions/example.instructions.md -Scope Project
#>
function Resolve-AgentDestination
{
    [CmdletBinding()]
    [OutputType([System.String])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [Parameter()]
        [ValidateSet('Codex', 'ClaudeCode', 'GitHubCopilot')]
        [System.String]
        $Agent = 'Codex',

        [Parameter()]
        [ValidateSet('Project', 'CurrentUser')]
        [System.String]
        $Scope = 'Project',

        [Parameter()]
        [System.String]
        $Destination = (Get-Location).Path
    )

    $unsafePath = '[:\\]|(^|/)\.{0,2}(/|$)'
    if ($Path -notmatch '^(skills|instructions|scripts)/' -or $Path -match $unsafePath)
    {
        $message = $script:localizedData.Get_AgentRelease_Invalid -f $Path
        $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new(
            [System.Exception]::new($message), 'InvalidAgentPath', 'InvalidData', $Path
        ))
    }

    $root = $Destination
    if ($Scope -eq 'CurrentUser')
    {
        $root = $HOME
    }

    $folder = '.github'
    if ($Path -like 'skills/*')
    {
        if ($Agent -eq 'ClaudeCode')
        {
            $folder = '.claude'
        }
        elseif ($Agent -eq 'Codex' -or $Scope -eq 'CurrentUser')
        {
            $folder = '.agents'
        }
    }
    elseif ($Agent -eq 'ClaudeCode' -and $Path -like 'instructions/*')
    {
        $folder = '.claude'
        $Path = $Path -replace '^instructions/', 'rules/'
    }
    elseif ($Scope -eq 'CurrentUser' -or $Agent -eq 'ClaudeCode')
    {
        if ($Agent -ne 'GitHubCopilot' -or $Path -like 'scripts/*')
        {
            return
        }

        $folder = '.copilot'
    }

    try
    {
        $resolvedRoot = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($root)
        return [System.IO.Path]::Combine($resolvedRoot, $folder, $Path)
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }
}
