[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Install-AgentContent' {
    Context 'When the user selects only the Pester unit test skill' {
        It 'Should preview without writes and install all required files on request' {
            $project = "$TestDrive/library"
            $parameters = @{
                Name = 'pester-unit-tests'
                Version = $releaseVersion
                Destination = $project
                Agent = 'Codex'
                Force = $true
                ManifestPath = "$project/selection.json"
                SaveSelection = $true
                ErrorAction = 'Stop'
            }

            Install-AgentContent @parameters -WhatIf
            Test-Path -LiteralPath $project | Should-BeFalse

            Install-AgentContent @parameters
            $skills = "$project/.agents/skills"
            Test-Path -LiteralPath "$skills/pester-tests/SKILL.md" | Should-BeTrue
            Test-Path -LiteralPath "$skills/pester-unit-tests/scripts/Measure-PesterCallCount.ps1" | Should-BeTrue
            Test-Path -LiteralPath "$skills/create-dsc-resource" | Should-BeFalse
            Test-Path -LiteralPath "$project/selection.json" | Should-BeTrue
        }
    }

    Context 'When the downloaded archive has changed' {
        It 'Should stop before creating the destination' {
            Add-Content -LiteralPath "$releasePath/skills.zip" -Value 'damaged'
            $project = "$TestDrive/damaged"

            $null = {
                Install-AgentContent -Name grilling -Destination $project -Version $releaseVersion -Force -ErrorAction Stop
            } | Should-Throw -ExceptionType ([System.IO.InvalidDataException])

            Test-Path -LiteralPath $project | Should-BeFalse
        }
    }
}
