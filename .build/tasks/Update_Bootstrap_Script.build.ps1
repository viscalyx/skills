<#
    .SYNOPSIS
        Generate the standalone installer from the built module.

    .DESCRIPTION
        Copy the install command, its help and parameters, the module functions,
        messages and guidance into the template. Pin it to this release.

    .EXAMPLE
        ./build.ps1 -Tasks Update_Bootstrap_Script

        Regenerate bootstrap.ps1 after the module build.

    .INPUTS
        None.

    .OUTPUTS
        None.
#>

# Synopsis: Updates the bootstrap script before deploy
task Update_Bootstrap_Script {
    $ErrorActionPreference = 'Stop'

    # Get the values for task variables, see https://github.com/gaelcolas/Sampler#task-variables.
    . Set-SamplerTaskVariable

    Write-Build -Color 'Magenta' -Text 'Updating bootstrap script.'

    Remove-Item -Path "$OutputDirectory/bootstrap.ps1" -Force -ErrorAction 'SilentlyContinue'

    Write-Build -Color 'DarkGray' -Text "`tCopy the bootstrap script to the build output folder."
    Copy-Item -Path "$SourcePath/Scripts/bootstrap.ps1" -Destination $OutputDirectory

    Write-Build -Color 'DarkGray' -Text "`tGet the content of the bootstrap script."
    $builtBootstrapScript = Get-Content -Path "$OutputDirectory/bootstrap.ps1" -Raw

    Write-Build -Color 'DarkGray' -Text "`tSet version and date in the bootstrap script."
    $builtBootstrapScript = $builtBootstrapScript.Replace('v#.#.#', "v$ModuleVersion")
    $builtBootstrapScript = $builtBootstrapScript.Replace('yyyy-MM-dd', (Get-Date -Format 'yyyy-MM-dd'))

    Write-Build -Color 'DarkGray' -Text "`tParse the Install-AgentContent command in the built module."
    $parseErrors = $null
    $moduleAst = [System.Management.Automation.Language.Parser]::ParseFile(
        $BuiltModuleRootScriptPath, [ref] $null, [ref] $parseErrors
    )

    if ($parseErrors)
    {
        throw ($parseErrors -join [System.Environment]::NewLine)
    }

    $functions = $moduleAst.EndBlock.Statements |
        Where-Object -FilterScript {
            $_ -is [System.Management.Automation.Language.FunctionDefinitionAst]
        }

    $functionDefinition = $functions |
        Where-Object -Property Name -EQ 'Install-AgentContent'

    if (-not $functionDefinition)
    {
        throw 'Install-AgentContent is missing from the built module.'
    }

    Write-Build -Color 'DarkGray' -Text "`tSet the help and parameter block in the bootstrap script."
    $parameterBlock = $functionDefinition.Body.ParamBlock
    $parameterBlockString = ($parameterBlock.Attributes.Extent.Text -join "`n") + "`n" + $parameterBlock.Extent.Text
    $commentBasedHelp = $functionDefinition.GetHelpContent().GetCommentBlock()
    $builtBootstrapScript = $builtBootstrapScript.Replace('#placeholder help', $commentBasedHelp)
    $builtBootstrapScript = $builtBootstrapScript.Replace('#placeholder parameters', $parameterBlockString)

    Write-Build -Color 'DarkGray' -Text "`tGet the localization content."
    $localizationContent = Get-Content -Path "$SourcePath/en-US/Viscalyx.Skills.strings.psd1" -Raw

    Write-Build -Color 'DarkGray' -Text "`t`tRemove the comment-based help from the localization content."
    $regex = [System.Text.RegularExpressions.RegEx]::new(' *<#(?s).*#>\r?\n*', [System.Text.RegularExpressions.RegexOptions]::Multiline)
    $localizationContent = $regex.Replace($localizationContent, '')

    Write-Build -Color 'DarkGray' -Text "`tSet localization in the bootstrap script."
    $builtBootstrapScript = $builtBootstrapScript.Replace('#placeholder localization', "`$script:localizedData = `n$localizationContent")

    Write-Build -Color 'DarkGray' -Text "`tAdd the command Install-AgentContent to the bootstrap script."
    $builtBootstrapScript = $builtBootstrapScript.Replace('#placeholder Install-AgentContent', $functionDefinition.Extent.Text)

    Write-Build -Color 'DarkGray' -Text "`tAdd helper commands to the bootstrap script."
    $helpers = $functions |
        Where-Object -Property Name -NE 'Install-AgentContent'

    $builtBootstrapScript = $builtBootstrapScript.Replace('#placeholder functions', ($helpers.Extent.Text -join "`n"))

    # Embed the same approved guidance in the module and in the standalone script.
    $guidance = ''
    $guidancePath = Join-Path -Path $BuildRoot -ChildPath 'agents'

    if (Test-Path -LiteralPath $guidancePath -PathType Container)
    {
        $guidanceFiles = Get-ChildItem -LiteralPath $guidancePath -Filter '*.md' -File |
            Sort-Object -Property Name

        $guidance = $(foreach ($file in $guidanceFiles)
        {
            (Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8).TrimEnd()
        }) -join "`n`n"

        Set-Content -LiteralPath "$BuiltModuleBase/AgentGuidance.md" -Value $guidance -Encoding UTF8
    }

    $builtBootstrapScript = $builtBootstrapScript.Replace('#placeholder guidance', $guidance.Replace("'", "''"))

    Write-Build -Color 'DarkGray' -Text "`tNormalize line endings."
    $builtBootstrapScript = $builtBootstrapScript -replace '\r?\n', "`n"

    Write-Build -Color 'DarkGray' -Text "`tWrite the bootstrap script to the build output folder."
    Set-Content -Path "$OutputDirectory/bootstrap.ps1" -Value $builtBootstrapScript -Encoding UTF8
}
