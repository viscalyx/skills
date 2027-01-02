<#
    .SYNOPSIS
        Read the bytes to install for an agent.

    .DESCRIPTION
        Convert the instruction path filter to a Claude Code paths list when necessary.

    .PARAMETER Path
        Use the extracted file path.

    .PARAMETER Agent
        Select the agent that reads the files.

    .INPUTS
        None.

    .OUTPUTS
        `System.Byte[]`

        Read the bytes to install for an agent.

    .EXAMPLE
        Get-AgentFileBytes -Path example.instructions.md -Agent ClaudeCode
#>
function Get-AgentFileBytes
{
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '', Justification = 'Returns the bytes of a single file as a byte array.')]
    [CmdletBinding()]
    [OutputType([System.Byte[]])]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [Parameter()]
        [ValidateSet('Codex', 'ClaudeCode', 'GitHubCopilot')]
        [System.String]
        $Agent = 'Codex'
    )

    try
    {
        $bytes = [System.IO.File]::ReadAllBytes($Path)
        if ($Agent -eq 'ClaudeCode' -and $Path -like '*.instructions.md')
        {
            $text = [System.Text.Encoding]::UTF8.GetString($bytes)
            $pattern = '(?m)^applyTo:[ \t]*"([^"\r\n]+)"[ \t]*(?=\r?$)'
            $match = [regex]::Match($text, $pattern)
            if (-not $match.Success)
            {
                throw ($script:localizedData.Get_AgentRelease_Invalid -f $Path)
            }

            $globs = $match.Groups[1].Value -split ',(?![^{}]*\})'
            $paths = foreach ($glob in $globs)
            {
                '  - "' + $glob.Trim() + '"'
            }

            $replacement = "paths:`n" + ($paths -join "`n")
            $bytes = [System.Text.Encoding]::UTF8.GetBytes($text.Replace($match.Value, $replacement))
        }

        $PSCmdlet.WriteObject($bytes, $false)
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }
}
