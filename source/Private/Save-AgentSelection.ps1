<#
    .SYNOPSIS
        Save selection preferences.

    .DESCRIPTION
        Write the selection as UTF-8 JSON. Omit installation history and release details.

    .PARAMETER Selection
        Selected names, groups, exclusions and agents.

    .PARAMETER ManifestPath
        Path to the selection file to create or replace.

    .PARAMETER Force
        Replace a previous selection without the ordinary prompt.

    .INPUTS
        None.

    .OUTPUTS
        None.

    .EXAMPLE
        Save-AgentSelection -Selection $selection -ManifestPath './skills.json' -Force
#>
function Save-AgentSelection
{
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.PSObject]
        $Selection,

        [Parameter(Mandatory = $true)]
        [System.String]
        $ManifestPath,

        [Parameter()]
        [System.Management.Automation.SwitchParameter]
        $Force
    )

    try
    {
        $path = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($ManifestPath)
        $json = ConvertTo-Json -InputObject $Selection -Depth 4 -ErrorAction 'Stop'

        if ([System.IO.File]::Exists($path))
        {
            if ([System.IO.File]::ReadAllText($path) -ceq $json)
            {
                return
            }

            Show-AgentDifference -Path $path -Content $json -ErrorAction 'Stop'

            if (-not $PSBoundParameters.ContainsKey('Confirm'))
            {
                $ConfirmPreference = 'Low'
            }
        }
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }

    if ($Force.IsPresent -and -not $PSBoundParameters['Confirm'])
    {
        $ConfirmPreference = 'None'
    }

    $description = $script:localizedData.Save_AgentSelection_Description -f $path
    $confirmation = $script:localizedData.Save_AgentSelection_Confirmation -f $path
    $caption = $script:localizedData.Save_AgentSelection_Caption

    if ($PSCmdlet.ShouldProcess($description, $confirmation, $caption))
    {
        try
        {
            $null = [System.IO.Directory]::CreateDirectory([System.IO.Path]::GetDirectoryName($path))
            [System.IO.File]::WriteAllText($path, $json, [System.Text.UTF8Encoding]::new($false))
        }
        catch
        {
            $PSCmdlet.ThrowTerminatingError($_)
        }
    }
}
