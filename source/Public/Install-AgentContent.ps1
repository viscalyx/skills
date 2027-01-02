<#
    .SYNOPSIS
        Install skills, instructions and their required files.

    .DESCRIPTION
        Review the selection and destinations before installation. If you omit the
        item and group names, the command uses your saved selection or the general
        group. Each installation includes the current members of selected groups.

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

    .PARAMETER IncludeRecommendations
        Include recommended items. Specify -IncludeRecommendations:$false to skip the
        offer. With -Force the default is to omit recommendations.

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
        Install-AgentContent -Interactive -Preview -IncludeRecommendations -Guidance Print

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
        [System.Management.Automation.SwitchParameter]
        $IncludeRecommendations,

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
            $itemNames = $saved.Items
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
        $choices = $catalog.Items.Name

        if ($All)
        {
            $itemNames = $choices
        }

        if (-not $Force)
        {
            foreach ($entry in $catalog.Groups)
            {
                Write-Information -MessageData ('{0} - {1}' -f $entry.Name, $entry.Description) -InformationAction Continue
            }

            $prompt = $script:localizedData.Install_AgentContent_Groups
            $groups = @(Read-AgentChoice -Prompt $prompt -Choices $catalog.Groups.Name -Default $groups -ErrorAction 'Stop')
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

            $members = $catalog.Items | Where-Object -FilterScript { $groupName -in $_.Groups }
            $itemNames += @($members.Name)
        }

        $selected = @($itemNames | Where-Object -FilterScript { $_ -and $_ -notin $exclusions })

        if (-not $Force)
        {
            foreach ($item in $catalog.Items)
            {
                $marker = '[ ]'
                if ($item.Name -in $selected)
                {
                    $marker = '[x]'
                }

                $line = '{0} {1} - {2}' -f $marker, $item.Name, $item.Description
                Write-Information -MessageData $line -InformationAction Continue
            }

            $prompt = $script:localizedData.Install_AgentContent_Add
            $additions = @(Read-AgentChoice -Prompt $prompt -Choices $choices -ErrorAction 'Stop')
            $itemNames += $additions
            $exclusions = @($exclusions | Where-Object -FilterScript { $_ -and $_ -notin $additions })
            $prompt = $script:localizedData.Install_AgentContent_Exclude
            $exclusions = @(Read-AgentChoice -Prompt $prompt -Choices $choices -Default $exclusions -ErrorAction 'Stop')
            $selected = @($itemNames | Where-Object -FilterScript { $_ -and $_ -notin $exclusions })
            $agents = @('Codex', 'GitHubCopilot', 'ClaudeCode')
            $prompt = $script:localizedData.Install_AgentContent_Agents
            $Agent = @(Read-AgentChoice -Prompt $prompt -Choices $agents -Default $Agent -Required -ErrorAction 'Stop')
        }

        if (-not $selected.Count)
        {
            Write-Warning -Message $script:localizedData.Install_AgentContent_Empty
            return
        }

        $selected = @($selected | Sort-Object -Unique)
        $items = @(Resolve-AgentDependency -Catalog $catalog -Name $selected -ErrorAction 'Stop')
        $optional = @($items.Recommendations | Where-Object -FilterScript { $_ -and $_ -notin $items.Name -and $_ -notin $exclusions })

        if ($optional.Count)
        {
            if ($IncludeRecommendations)
            {
                $selected += $optional
            }
            elseif (-not $Force -and -not $PSBoundParameters.ContainsKey('IncludeRecommendations'))
            {
                $prompt = $script:localizedData.Install_AgentContent_Optional -f ($optional -join ', ')
                $selected += @(Read-AgentChoice -Prompt $prompt -Choices $optional -ErrorAction 'Stop')
            }
        }

        $selection = [PSCustomObject] @{
            SchemaVersion = 1
            Groups = @($groups | Where-Object -FilterScript { $_ } | Sort-Object -Unique)
            Items = @($selected | Sort-Object -Unique)
            Exclusions = @($exclusions | Where-Object -FilterScript { $_ } | Sort-Object -Unique)
            Agents = @($Agent | Sort-Object -Unique)
        }

        if (-not $Force -and -not $PSBoundParameters.ContainsKey('Guidance'))
        {
            $options = @('&Skip', '&Project', '&CurrentUser', 'P&rint')
            $prompt = $script:localizedData.Install_AgentContent_Guidance
            $Guidance = Read-AgentChoice -Prompt $prompt -Choices $options -Single -ErrorAction 'Stop'
        }

        $installation = @{
            Release = $release
            Selection = $selection
            Scope = $Scope
            Destination = $Destination
        }

        Invoke-AgentInstallation @installation @changes

        if (-not $Force -and -not $PSBoundParameters.ContainsKey('SaveSelection'))
        {
            $prompt = $script:localizedData.Install_AgentContent_Save -f $ManifestPath
            $answer = Read-AgentChoice -Prompt $prompt -Choices '&No', '&Yes' -Single -ErrorAction 'Stop'
            $SaveSelection = $answer -eq 'Yes'
        }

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
