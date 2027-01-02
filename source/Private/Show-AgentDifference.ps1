<#
    .SYNOPSIS
        Preview a replacement.

    .DESCRIPTION
        Display the changed range of two text files with the old and new lines.

    .PARAMETER Path
        Absolute path of the file that will change.

    .PARAMETER Content
        New text to compare with the current file.

    .INPUTS
        None.

    .OUTPUTS
        None.

    .EXAMPLE
        Show-AgentDifference -Path '/project/skills.json' -Content $json
#>
function Show-AgentDifference
{
    [CmdletBinding()]
    [OutputType()]
    param
    (
        [Parameter(Mandatory = $true)]
        [System.String]
        $Path,

        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [System.String]
        $Content
    )

    try
    {
        $current = [System.IO.File]::ReadAllText($Path)
    }
    catch
    {
        $PSCmdlet.ThrowTerminatingError($_)
    }

    $before = $current -split '\r?\n'
    $after = $Content -split '\r?\n'
    $first = 0
    $oldEnd = $before.Count
    $newEnd = $after.Count

    while ($first -lt $oldEnd -and $first -lt $newEnd -and $before[$first] -ceq $after[$first])
    {
        $first++
    }

    while ($oldEnd -gt $first -and $newEnd -gt $first -and $before[$oldEnd - 1] -ceq $after[$newEnd - 1])
    {
        $oldEnd--
        $newEnd--
    }

    $header = $script:localizedData.Show_AgentDifference_Header -f $Path, ($first + 1)
    Write-Information -MessageData $header -InformationAction Continue

    if ($first -eq $oldEnd -and $first -eq $newEnd)
    {
        Write-Information -MessageData $script:localizedData.Show_AgentDifference_Encoding -InformationAction Continue
    }

    for ($index = $first; $index -lt $oldEnd; $index++)
    {
        Write-Information -MessageData ('- ' + $before[$index]) -InformationAction Continue
    }

    for ($index = $first; $index -lt $newEnd; $index++)
    {
        Write-Information -MessageData ('+ ' + $after[$index]) -InformationAction Continue
    }
}
