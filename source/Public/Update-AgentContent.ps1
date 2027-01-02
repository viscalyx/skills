<#
    .SYNOPSIS
        Update a saved selection.

    .DESCRIPTION
        Apply the selected release to the exact item names in a selection file.
        New group members are excluded. Review missing items and new dependencies
        before the command writes changes.

    .PARAMETER ManifestPath
        Path to the selection file. The default is .viscalyx/skills.json in your home directory.

    .PARAMETER Agent
        Override the saved agents for this run.

    .PARAMETER Scope
        Update the project or the current user's profile. The default is Project.

    .PARAMETER Destination
        Project root. The default is the current directory.

    .PARAMETER Guidance
        Check a project or profile AGENTS.md file, print the guidance, or skip it.
        The default is Skip.

    .PARAMETER Version
        Use the specified published version.

    .PARAMETER Preview
        Select the most recent preview release.

    .PARAMETER Force
        Replace files without prompts. Skip missing selections and keep them
        in the manifest. WhatIf still applies.

    .INPUTS
        None.

    .OUTPUTS
        None.

    .EXAMPLE
        Update-AgentContent

        Review updates for saved items in the current project.

    .EXAMPLE
        Update-AgentContent -ManifestPath ./skills.json -Destination ./app -Version 1.2.3 -Force -WhatIf

        Show changes for a shared selection and a specific release.

    .EXAMPLE
        Update-AgentContent -Scope CurrentUser -Agent Codex -Preview -Guidance CurrentUser

        Review a preview release and the guidance in your profile.
#>
function Update-AgentContent
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSShouldProcess', '', Justification = 'Invoke-AgentInstallation checks each file, Save-AgentSelection checks the manifest and Add-AgentGuidance checks AGENTS.md.')]
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
    [OutputType()]
    param
    (
        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $ManifestPath = (Join-Path -Path $HOME -ChildPath '.viscalyx/skills.json'),

        [Parameter()]
        [ValidateSet('Codex', 'GitHubCopilot', 'ClaudeCode')]
        [System.String[]]
        $Agent,

        [Parameter()]
        [ValidateSet('Project', 'CurrentUser')]
        [System.String]
        $Scope = 'Project',

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [System.String]
        $Destination = $PWD.Path,

        [Parameter()]
        [ValidateSet('Project', 'CurrentUser', 'Print', 'Skip')]
        [System.String]
        $Guidance = 'Skip',

        [Parameter()]
        [System.String]
        $Version,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Preview,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Force
    )

    $changes = @{
        Force = $Force
        ErrorAction = 'Stop'
    }

    foreach ($parameter in @('Confirm', 'WhatIf'))
    {
        if ($PSBoundParameters.ContainsKey($parameter))
        {
            $changes[$parameter] = $PSBoundParameters[$parameter]
        }
    }

    try
    {
        $exists = Test-Path -LiteralPath $ManifestPath -PathType Leaf -ErrorAction 'Stop'
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }

    if (-not $exists)
    {
        $message = $script:localizedData.Update_AgentContent_Missing -f $ManifestPath
        $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new(
            [System.Exception]::new($message), 'AgentSelectionNotFound', 'ObjectNotFound', $ManifestPath
        ))
    }

    try
    {
        $selection = Import-AgentSelection -ManifestPath $ManifestPath -ErrorAction 'Stop'

        if (-not $selection.Items.Count)
        {
            Write-Warning -Message $script:localizedData.Update_AgentContent_Empty
            return
        }

        $originalCount = $selection.Items.Count
        $release = Get-AgentRelease -Version $Version -Preview:$Preview -ErrorAction 'Stop'
        $installation = @{
            Release = $release
            Selection = $selection
            Scope = $Scope
            Destination = $Destination
            Agent = $Agent
            Update = $true
        }

        Invoke-AgentInstallation @installation @changes

        if ($selection.Items.Count -ne $originalCount)
        {
            Save-AgentSelection -Selection $selection -ManifestPath $ManifestPath @changes
        }

        if ($Guidance -ne 'Skip')
        {
            Add-AgentGuidance -Scope $Guidance -Destination $Destination @changes
        }
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }
}
