<#
    .SYNOPSIS
        Apply a selection to its target agents.

    .DESCRIPTION
        Verify the complete selection before any destination change. Process required
        items first and skip their consumers if a required change is declined.

    .PARAMETER Release
        The release with its verified catalog and checksums.

    .PARAMETER Selection
        Selection preferences for this operation.

    .PARAMETER Scope
        Choose the project or the current user profile.

    .PARAMETER Destination
        Root directory of the target project.

    .PARAMETER Agent
        Override the saved target agents for this operation.

    .PARAMETER NewItem
        New members of selected groups that have no previous installation.

    .PARAMETER Update
        Check for missing items and request confirmation for new dependencies.

    .PARAMETER Force
        Suppress ordinary prompts. WhatIf and explicit confirmation still apply.

    .INPUTS
        None.

    .OUTPUTS
        None.

    .EXAMPLE
        Invoke-AgentInstallation -Release $release -Selection $selection -Scope Project -Destination . -Force
#>
function Invoke-AgentInstallation
{
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSObject]
        $Release,

        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSObject]
        $Selection,

        [Parameter(Mandatory = $true)]
        [System.String]
        $Scope,

        [Parameter(Mandatory = $true)]
        [System.String]
        $Destination,

        [Parameter()]
        [System.String[]]
        $Agent,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Update,

        [Parameter()]
        [System.String[]]
        $NewItem,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Force
    )

    if (-not $Agent)
    {
        $Agent = $Selection.Agents
    }

    $parameters = @{
        Catalog = $Release.Catalog
        Selection = $Selection
        Agent = $Agent
        Scope = $Scope
        Destination = $Destination
        NewItem = $NewItem
        Update = $Update
        Force = $Force
    }

    try
    {
        $plan = @(Get-AgentInstallationPlan @parameters -ErrorAction 'Stop')

        if (-not $plan.Count)
        {
            return
        }

        $archive = Get-AgentArchive -Release $Release -ErrorAction 'Stop'
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }

    $failure = $null

    try
    {
        foreach ($entry in $plan)
        {
            if ($entry.Skip)
            {
                continue
            }

            if ($entry.Required)
            {
                $message = $script:localizedData.Invoke_AgentInstallation_Dependency -f $entry.Item.Name, $entry.Agent
                Write-Information -MessageData $message -InformationAction Continue
            }

            foreach ($file in $entry.Files)
            {
                $path = Join-Path -Path $archive -ChildPath $file.Source.Path -ErrorAction 'Stop'
                $file.Content = [System.Byte[]] (Get-AgentFileBytes -Path $path -Agent $entry.Agent -ErrorAction 'Stop')
                Write-Information -MessageData $file.Path -InformationAction Continue
            }
        }
    }
    catch
    {
        $failure = $_
    }

    try
    {
        Remove-Item -LiteralPath $archive -Force -Recurse -Confirm:$false -WhatIf:$false -ErrorAction 'Stop'
    }
    catch
    {
        if (-not $failure)
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }

        $message = $script:localizedData.Invoke_AgentInstallation_Cleanup -f $failure, $_
        $details = [System.Management.Automation.ErrorDetails]::new($message)

        if ($failure.ErrorDetails)
        {
            $details.RecommendedAction = $failure.ErrorDetails.RecommendedAction
        }

        $failure.ErrorDetails = $details
    }

    if ($failure)
    {
        $PSCmdlet.ThrowTerminatingError($failure)
    }

    $accepted = @{}
    $blocked = @{}
    $preference = $ConfirmPreference

    foreach ($entry in $plan)
    {
        $key = '{0}/{1}' -f $entry.Agent, $entry.Item.Name

        if ($entry.Skip)
        {
            $blocked[$key] = $true
            continue
        }

        $dependency = $entry.Item.Dependencies | Where-Object -FilterScript { $blocked["$($entry.Agent)/$_"] }

        if ($dependency)
        {
            $blocked[$key] = $true
            Write-Warning -Message ($script:localizedData.Invoke_AgentInstallation_Blocked -f $entry.Item.Name, ($dependency -join ', '))
            continue
        }

        foreach ($file in $entry.Files)
        {
            if ($accepted.ContainsKey($file.Path))
            {
                if (-not $accepted[$file.Path])
                {
                    $blocked[$key] = $true
                    break
                }

                continue
            }

            try
            {
                $replace = Test-Path -LiteralPath $file.Path -PathType Leaf -ErrorAction 'Stop'

                if ($replace)
                {
                    $previous = [System.IO.File]::ReadAllBytes($file.Path)

                    if ([System.Linq.Enumerable]::SequenceEqual($previous, $file.Content))
                    {
                        $accepted[$file.Path] = $true
                        continue
                    }

                    $text = [System.Text.Encoding]::UTF8.GetString($file.Content)
                    Show-AgentDifference -Path $file.Path -Content $text -ErrorAction 'Stop'
                }
            }
            catch
            {
                $PSCmdlet.ThrowTerminatingError($_)
            }

            $ConfirmPreference = $preference

            if ($Force.IsPresent -and -not $PSBoundParameters['Confirm'])
            {
                $ConfirmPreference = 'None'
            }
            elseif (-not $PSBoundParameters.ContainsKey('Confirm') -and
                ($replace -or ($Update -and $entry.Required -and $entry.Missing)))
            {
                $ConfirmPreference = 'Low'
            }

            $description = $script:localizedData.Invoke_AgentInstallation_Description -f $entry.Item.Name, $file.Path
            $confirmation = $script:localizedData.Invoke_AgentInstallation_Confirmation -f $entry.Item.Name, $file.Path
            $caption = $script:localizedData.Invoke_AgentInstallation_Caption

            if ($PSCmdlet.ShouldProcess($description, $confirmation, $caption))
            {
                try
                {
                    $null = [System.IO.Directory]::CreateDirectory([System.IO.Path]::GetDirectoryName($file.Path))
                    [System.IO.File]::WriteAllBytes($file.Path, $file.Content)
                    $accepted[$file.Path] = $true
                }
                catch
                {
                    $PSCmdlet.ThrowTerminatingError($_)
                }
            }
            elseif (-not $WhatIfPreference)
            {
                $accepted[$file.Path] = $false
                $blocked[$key] = $true
                break
            }
        }
    }
}
