<#
    .SYNOPSIS
        Check that every specified file exists.

    .DESCRIPTION
        Check literal paths and return one result for the entire input. Use verbose output to see missing files.

    .PARAMETER Path
        Supply one or more local file paths.

    .INPUTS
        `System.String` paths or objects with a Path property.

    .OUTPUTS
        `System.Boolean`

        Check that every specified file exists.

    .EXAMPLE
        Test-LocalAgentContent -Path ./AGENTS.md,./README.md -Verbose
#>
function Test-LocalAgentContent
{
    [CmdletBinding()]
    [OutputType([System.Boolean])]
    param
    (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidateNotNullOrEmpty()]
        [System.String[]]
        $Path
    )

    begin
    {
        $allExist = $true
        $received = $false
    }

    process
    {
        foreach ($file in $Path)
        {
            $received = $true
            try
            {
                if (-not (Test-Path -LiteralPath $file -PathType Leaf -ErrorAction Stop))
                {
                    $allExist = $false
                    Write-Verbose -Message ($script:localizedData.Test_LocalAgentContent_Missing -f $file)
                }
            }
            catch
            {
                $allExist = $false
                $PSCmdlet.WriteError($_)
            }
        }
    }

    end
    {
        return $received -and $allExist
    }
}
