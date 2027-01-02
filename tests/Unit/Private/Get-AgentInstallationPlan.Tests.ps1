[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Get-AgentInstallationPlan' {
    Context 'When a saved item is missing and another is installed' {
        BeforeAll {
            $mockSelection = [PSCustomObject] @{
                Items = @('absent', 'present')
                Groups = @('general')
                Exclusions = @()
            }
        }

        It 'Should skip the missing item, warn and preserve the selection under Force' {
            $mockParameters = @{
                MockSelection = $mockSelection
                MockRoot = $TestDrive
            }

            $mockResult = InModuleScope -Parameters $mockParameters -ScriptBlock {
                $mockCatalog = [PSCustomObject] @{
                    Items = @(
                        [PSCustomObject] @{
                            Name = 'absent'
                            Type = 'Skill'
                            Dependencies = @()
                            Files = @(@{ Path = 'skills/absent/SKILL.md' })
                        }
                        [PSCustomObject] @{
                            Name = 'present'
                            Type = 'Skill'
                            Dependencies = @()
                            Files = @(@{ Path = 'skills/present/SKILL.md' })
                        }
                    )
                }

                $mockPath = Join-Path -Path $mockRoot -ChildPath '.agents/skills/present/SKILL.md'
                $null = New-Item -Path $mockPath -ItemType File -Force
                $mockPlan = @{
                    Selection = $mockSelection
                    Catalog = $mockCatalog
                    Agent = 'Codex'
                    Destination = $mockRoot
                    Scope = 'Project'
                }

                Set-StrictMode -Version 1.0
                Get-AgentInstallationPlan @mockPlan -Update -Force 3>&1
            }

            $mockResult.Count | Should-Be 2
            Should-HaveType -Actual $mockResult[0] -Expected ([System.Management.Automation.WarningRecord])
            $mockResult[0].Message | Should-MatchString 'absent'
            $mockResult[1].Item.Name | Should-Be 'present'
            Should-BeCollection -Actual $mockSelection.Items -Expected @('absent', 'present')
        }
    }

    Context 'When the user removes a missing group member' {
        BeforeAll {
            $mockSelection = [PSCustomObject] @{
                Items = @('absent')
                ExplicitItems = @()
                Groups = @('general')
                Exclusions = @('other')
            }

            Mock -CommandName Read-AgentChoice -MockWith { 'Remove' }
        }

        It 'Should exclude it from later installations of that group' {
            $mockParameters = @{
                MockSelection = $mockSelection
                MockRoot = $TestDrive
            }

            $mockPlan = InModuleScope -Parameters $mockParameters -ScriptBlock {
                $mockCatalog = [PSCustomObject] @{
                    Items = @(
                        [PSCustomObject] @{
                            Name = 'absent'
                            Type = 'Skill'
                            Groups = @('general')
                            Files = @(@{ Path = 'skills/absent/SKILL.md' })
                            Dependencies = @()
                        }
                    )
                }

                $mockArguments = @{
                    Selection = $mockSelection
                    Catalog = $mockCatalog
                    Agent = 'Codex'
                    Destination = $mockRoot
                    Scope = 'Project'
                }

                Set-StrictMode -Version 1.0
                Get-AgentInstallationPlan @mockArguments -Update
            }

            $mockPlan | Should-BeNull
            $mockSelection.Items.Count | Should-Be 0
            Should-BeCollection -Actual $mockSelection.Exclusions -Expected @('other', 'absent')
            Should-Invoke -CommandName Read-AgentChoice -Exactly -Times 1 -Scope It
        }
    }

    Context 'When the target does not support a user instruction' {
        It 'Should warn without requesting a destination file' {
            $mockOutput = InModuleScope -Parameters @{ MockRoot = $TestDrive } -ScriptBlock {
                $mockCatalog = [PSCustomObject] @{
                    Items = @(
                        [PSCustomObject] @{
                            Name = 'rules'
                            Type = 'Instruction'
                            Files = @(@{ Path = 'instructions/rules.instructions.md' })
                            Dependencies = @()
                        }
                    )
                }

                $mockArguments = @{
                    Selection = [PSCustomObject] @{ Items = @('rules'); Exclusions = @() }
                    Catalog = $mockCatalog
                    Agent = 'Codex'
                    Destination = $mockRoot
                    Scope = 'CurrentUser'
                }

                Set-StrictMode -Version 1.0
                Get-AgentInstallationPlan @mockArguments -Force 3>&1
            }

            Should-HaveType -Actual $mockOutput -Expected ([System.Management.Automation.WarningRecord])
            $mockOutput.Message | Should-MatchString 'rules'
        }
    }
}
