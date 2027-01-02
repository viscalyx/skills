<#
    .SYNOPSIS
        List local skill and instruction files.

    .DESCRIPTION
        Read existing files for an agent without contacting GitHub or comparing versions.

    .PARAMETER Agent
        Select the agent that reads the files.

    .PARAMETER Scope
        Use the project directory or the current user profile.

    .PARAMETER Destination
        Use this directory as the project root.

    .INPUTS
        None.

    .OUTPUTS
        `System.Management.Automation.PSObject`

        List local skill and instruction files.

    .EXAMPLE
        Get-LocalAgentContent -Agent GitHubCopilot -Destination ./app

    .EXAMPLE
        Get-LocalAgentContent -Agent ClaudeCode -Scope CurrentUser
#>
function Get-LocalAgentContent
{
    [CmdletBinding()]
    [OutputType([System.Management.Automation.PSObject])]
    param
    (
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

    try
    {
        foreach ($sample in @('skills/example', 'instructions/example.instructions.md', 'scripts/Get-ApplicableInstruction.ps1'))
        {
            $target = Resolve-AgentDestination -Path $sample -Agent $Agent -Scope $Scope -Destination $Destination
            if (-not $target)
            {
                continue
            }

            $directory = Split-Path -Path $target -Parent
            if (-not (Test-Path -LiteralPath $directory -PathType Container -ErrorAction Stop))
            {
                continue
            }

            $type = 'Skill'
            $filter = '*'
            if ($sample -like 'instructions/*')
            {
                $type = 'Instruction'
                $filter = '*.instructions.md'
            }
            elseif ($sample -like 'scripts/*')
            {
                $type = 'Helper'
                $filter = 'Get-ApplicableInstruction.ps1'
            }

            $files = Get-ChildItem -LiteralPath $directory -Filter $filter -File -Recurse:($type -eq 'Skill') -ErrorAction Stop
            foreach ($file in $files)
            {
                $name = $file.Name -replace '\.instructions\.md$', ''
                if ($type -eq 'Skill')
                {
                    $name = $file.FullName.Substring($directory.Length + 1).Split([System.IO.Path]::DirectorySeparatorChar)[0]
                }

                [PSCustomObject] @{
                    Name = $name
                    Type = $type
                    Path = $file.FullName
                    Size = $file.Length
                }
            }
        }
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }
}
