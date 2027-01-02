<#
    .SYNOPSIS
        Offer the approved instruction selection guidance.

    .DESCRIPTION
        Print the proposed section or append it once to the specified AGENTS.md file.

    .PARAMETER Scope
        Select the project, Codex profile, printed text or no action.

    .PARAMETER Destination
        Use this directory as the project root.

    .PARAMETER Force
        Suppress the ordinary prompt for an explicitly selected destination.

    .INPUTS
        None.

    .OUTPUTS
        None.

    .EXAMPLE
        Add-AgentGuidance -Scope Print

    .EXAMPLE
        Add-AgentGuidance -Scope Project -Destination ./app

    .EXAMPLE
        Add-AgentGuidance -Scope CurrentUser -WhatIf
#>
function Add-AgentGuidance
{
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true)]
        [ValidateSet('Project', 'CurrentUser', 'Print', 'Skip')]
        [System.String]
        $Scope,

        [Parameter()]
        [System.String]
        $Destination = (Get-Location).Path,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Force
    )

    if ($Scope -eq 'Skip')
    {
        return
    }

    $section = $script:AgentGuidance.Trim()
    if ($Scope -eq 'Print')
    {
        Write-Information -MessageData $section -InformationAction Continue
        return
    }

    if ($Force -and -not $PSBoundParameters['Confirm'])
    {
        $ConfirmPreference = 'None'
    }

    try
    {
        if ($Scope -eq 'CurrentUser')
        {
            $Destination = $env:CODEX_HOME
            if (-not $Destination)
            {
                $Destination = Join-Path -Path $HOME -ChildPath '.codex'
            }
        }

        $root = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destination)
        $path = Join-Path -Path $root -ChildPath 'AGENTS.md'
        $current = ''
        if (Test-Path -LiteralPath $path -PathType Leaf -ErrorAction Stop)
        {
            $current = [System.IO.File]::ReadAllText($path)
        }

        if ($current.Replace("`r`n", "`n").Contains($section.Replace("`r`n", "`n")))
        {
            return
        }

        Write-Information -MessageData $section -InformationAction Continue
        if ($current -match '(?im)^#+\s+Instruction selection\s*$|Get-ApplicableInstruction\.ps1|\.github/instructions')
        {
            Write-Warning -Message ($script:localizedData.Add_AgentGuidance_Manual -f $path)
            return
        }

        $descriptionMessage = $script:localizedData.Add_AgentGuidance_Description -f $path
        $confirmationMessage = $script:localizedData.Add_AgentGuidance_Question -f $path
        $captionMessage = $script:localizedData.Add_AgentGuidance_Caption
        if ($PSCmdlet.ShouldProcess($descriptionMessage, $confirmationMessage, $captionMessage))
        {
            $null = [System.IO.Directory]::CreateDirectory($root)
            if ($current)
            {
                $section = "`n`n$section"
            }

            [System.IO.File]::AppendAllText($path, "$section`n", [System.Text.UTF8Encoding]::new($false))
        }
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }
}
