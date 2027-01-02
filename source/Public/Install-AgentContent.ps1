<#
    .SYNOPSIS
        Install skills, instructions and their required files.

    .DESCRIPTION
        Review the selection and destinations before installation. If you omit the
        item and group names, the command uses your saved selection or the general
        group. Each installation includes the current members of selected groups.
        Use the arrow keys to browse, Space to toggle and Enter to continue.
        Recommendations explain related items. Only dependencies are automatic.

    .PARAMETER Name
        Select one or more item names from the catalog.

    .PARAMETER Group
        Select all current members of one or more groups.

    .PARAMETER All
        Select all items in the release.

    .PARAMETER Exclude
        Omit these names from the selection. Required dependencies still apply.

    .PARAMETER Agent
        Select Codex, GitHubCopilot or ClaudeCode. The default is your saved
        preference or Codex.

    .PARAMETER Scope
        Install in the project or the current user's profile. The default is Project.

    .PARAMETER Destination
        Project root. The default is the current directory.

    .PARAMETER ManifestPath
        Path to the selection file. The default is .viscalyx/skills.json in your home directory.

    .PARAMETER SaveSelection
        Save groups, selected names, exclusions and agents. Specify -SaveSelection:$false
        to decline the offer to save. With -Force the default is to skip saving.

    .PARAMETER Interactive
        Ignore saved preferences. Without -Force you can review all selections.

    .PARAMETER Guidance
        Offer guidance for a project or profile AGENTS.md file, print it, or skip it.
        With -Force the default is Skip.

    .PARAMETER Version
        Use the specified published version.

    .PARAMETER Preview
        Select the most recent preview release.

    .PARAMETER Force
        Accept the selection and replace files without prompts. WhatIf still applies.

    .INPUTS
        None.

    .OUTPUTS
        None.

    .EXAMPLE
        Install-AgentContent

        Review your saved preferences or the general group.

    .EXAMPLE
        Install-AgentContent -Group dsccommunity -Name grilling -Exclude prototype -Agent Codex,ClaudeCode -SaveSelection

        Review a project selection and save it for updates.

    .EXAMPLE
        Install-AgentContent -All -Scope CurrentUser -Agent GitHubCopilot -Force -WhatIf

        Show the destinations for all items without writing files.

    .EXAMPLE
        Install-AgentContent -Interactive -Preview -Guidance Print

        Start without saved preferences and print the guidance for manual use.

    .EXAMPLE
        Install-AgentContent -Version 1.2.3 -Destination ./app -ManifestPath ./skills.json -Force

        Apply the shared selection from the specified release.
#>
function Install-AgentContent
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSShouldProcess', '', Justification = 'Invoke-AgentInstallation checks each file, Save-AgentSelection checks the manifest and Add-AgentGuidance checks AGENTS.md.')]
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium', DefaultParameterSetName = 'Selected')]
    [OutputType()]
    param
    (
        [Parameter(ParameterSetName = 'Selected')]
        [ValidateNotNullOrEmpty()]
        [System.String[]]
        $Name,

        [Parameter(ParameterSetName = 'Selected')]
        [ValidateNotNullOrEmpty()]
        [System.String[]]
        $Group,

        [Parameter(Mandatory = $true, ParameterSetName = 'All')]
        [System.Management.Automation.SwitchParameter]
        $All,

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [System.String[]]
        $Exclude,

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
        [ValidateNotNullOrEmpty()]
        [System.String]
        $ManifestPath = (Join-Path -Path $HOME -ChildPath '.viscalyx/skills.json'),

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $SaveSelection,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Interactive,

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

    $itemNames = $Name
    $groups = $Group
    $exclusions = $Exclude
    $saved = $null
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
        if (-not ($Interactive -or $All -or $itemNames -or $groups) -and
            (Test-Path -LiteralPath $ManifestPath -PathType Leaf -ErrorAction 'Stop'))
        {
            $saved = Import-AgentSelection -ManifestPath $ManifestPath -ErrorAction 'Stop'
            $itemNames = $saved.ExplicitItems
            $groups = $saved.Groups

            if (-not $PSBoundParameters.ContainsKey('Exclude'))
            {
                $exclusions = $saved.Exclusions
            }

            if (-not $Agent)
            {
                $Agent = $saved.Agents
            }
        }
        elseif (-not ($All -or $itemNames -or $groups))
        {
            $groups = @('general')
        }

        if (-not $Agent)
        {
            $Agent = @('Codex')
        }

        $release = Get-AgentRelease -Version $Version -Preview:$Preview -ErrorAction 'Stop'
        $catalog = $release.Catalog
        if ($All)
        {
            $itemNames = $catalog.Items.Name
        }

        foreach ($groupName in $groups)
        {
            if ($groupName -notin $catalog.Groups.Name)
            {
                $message = $script:localizedData.Install_AgentContent_UnknownGroup -f $groupName
                $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new(
                    [System.Exception]::new($message), 'AgentGroupNotFound', 'ObjectNotFound', $groupName
                ))
            }
        }

        $individual = $itemNames | Where-Object -FilterScript { $_ -and $_ -notin $exclusions }
        $selection = [PSCustomObject] @{
            SchemaVersion = 2
            Groups = @($groups | Sort-Object -Unique)
            ExplicitItems = @($individual | Sort-Object -Unique)
            Items = @()
            Exclusions = @($exclusions | Sort-Object -Unique)
            Agents = @($Agent | Sort-Object -Unique)
        }

        $null = Resolve-AgentSelection -Catalog $catalog -Selection $selection -PreviousItem $saved.Items -ErrorAction 'Stop'
        if (-not $Force)
        {
            $menu = @{
                Catalog = $catalog
                Selection = $selection
                Parameters = $PSBoundParameters
                ManifestPath = $ManifestPath
            }

            $answer = Read-AgentMenu @menu -ErrorAction 'Stop'
            if (-not $answer)
            {
                return
            }

            $Guidance = $answer.Guidance
            $SaveSelection = $answer.SaveSelection
        }

        if (-not $selection.Items.Count)
        {
            Write-Warning -Message $script:localizedData.Install_AgentContent_Empty
            return
        }

        $installation = @{
            Release = $release
            Selection = $selection
            Scope = $Scope
            Destination = $Destination
        }

        Invoke-AgentInstallation @installation @changes

        if ($SaveSelection)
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
