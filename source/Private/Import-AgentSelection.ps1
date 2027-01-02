<#
    .SYNOPSIS
        Read a saved selection.

    .DESCRIPTION
        Validate the schema and the lists before using any saved preferences.

    .PARAMETER ManifestPath
        Path to the saved selection file.

    .INPUTS
        None.

    .OUTPUTS
        `System.Management.Automation.PSCustomObject`

        The saved selection.

    .EXAMPLE
        Import-AgentSelection -ManifestPath './skills.json'
#>
function Import-AgentSelection
{
    [CmdletBinding()]
    [OutputType([System.Management.Automation.PSCustomObject])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $ManifestPath
    )

    try
    {
        $json = Get-Content -LiteralPath $ManifestPath -Raw -Encoding UTF8 -ErrorAction 'Stop'
        $selection = ConvertFrom-Json -InputObject $json -ErrorAction 'Stop'
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }

    $valid = $selection -is [System.Management.Automation.PSCustomObject] -and
        $selection.PSObject.Properties['SchemaVersion'] -and
        ($selection.SchemaVersion -is [System.Int32] -or $selection.SchemaVersion -is [System.Int64]) -and
        $selection.SchemaVersion -eq 2

    foreach ($field in @('Items', 'ExplicitItems', 'Groups', 'Exclusions', 'Agents'))
    {
        if (-not $valid -or -not $selection.PSObject.Properties[$field] -or $selection.$field -isnot [System.Array])
        {
            $valid = $false
            break
        }

        foreach ($entry in $selection.$field)
        {
            if ($entry -isnot [System.String] -or [System.String]::IsNullOrWhiteSpace($entry) -or
                ($field -eq 'Agents' -and $entry -notin @('Codex', 'GitHubCopilot', 'ClaudeCode')))
            {
                $valid = $false
                break
            }
        }
    }

    if (-not $valid -or -not $selection.Agents.Count)
    {
        $message = $script:localizedData.Import_AgentSelection_Invalid -f $ManifestPath
        $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new(
            [System.Exception]::new($message), 'InvalidAgentSelection', 'InvalidData', $ManifestPath
        ))
    }

    return $selection
}
