[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Save-AgentSelection' {
    Context 'When a previous selection exists' {
        BeforeAll {
            $mockPath = Join-Path -Path $TestDrive -ChildPath 'selection.json'
            [System.IO.File]::WriteAllText($mockPath, '{}')
            Mock -CommandName Show-AgentDifference
        }

        It 'Should show the difference and preserve the original file with Force and WhatIf' {
            InModuleScope -Parameters @{ MockPath = $mockPath } -ScriptBlock {
                $mockSelection = [PSCustomObject] @{ SchemaVersion = 2 }

                Set-StrictMode -Version 1.0
                Save-AgentSelection -ManifestPath $mockPath -Selection $mockSelection -Force -WhatIf
            }

            [System.IO.File]::ReadAllText($mockPath) | Should-Be '{}'
            Should-Invoke -CommandName Show-AgentDifference -Exactly -Times 1 -Scope It
        }
    }

    Context 'When a selection is saved twice' {
        BeforeAll {
            $mockPath = Join-Path -Path $TestDrive -ChildPath 'nested/selection.json'
            Mock -CommandName Show-AgentDifference
        }

        It 'Should create the parent directory and avoid replacing an unchanged file' {
            InModuleScope -Parameters @{ MockPath = $mockPath } -ScriptBlock {
                $mockSelection = [PSCustomObject] @{
                    SchemaVersion = 2
                    Groups = @('general')
                    ExplicitItems = @()
                    Items = @('plan')
                    Agents = @('Codex')
                    Exclusions = @('review')
                }

                Set-StrictMode -Version 1.0
                Save-AgentSelection -ManifestPath $mockPath -Selection $mockSelection -Force

                Set-StrictMode -Version 1.0
                Save-AgentSelection -ManifestPath $mockPath -Selection $mockSelection -Force
            }

            $mockSaved = Get-Content -LiteralPath $mockPath -Raw | ConvertFrom-Json
            $mockSaved.SchemaVersion | Should-Be 2
            Should-BeCollection -Actual $mockSaved.Items -Expected @('plan')
            Should-BeCollection -Actual $mockSaved.Groups -Expected @('general')
            Should-BeCollection -Actual $mockSaved.Agents -Expected @('Codex')
            Should-BeCollection -Actual $mockSaved.Exclusions -Expected @('review')
            Should-NotInvoke -CommandName Show-AgentDifference
        }
    }
}
