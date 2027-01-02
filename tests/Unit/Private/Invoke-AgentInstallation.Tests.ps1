[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Invoke-AgentInstallation' {
    Context 'When the plan is empty' {
        BeforeAll {
            Mock -CommandName Get-AgentInstallationPlan
            Mock -CommandName Get-AgentArchive
        }

        It 'Should skip the archive download' {
            InModuleScope -Parameters @{ MockRoot = $TestDrive } -ScriptBlock {
                $mockParameters = @{
                    Selection = [PSCustomObject] @{ Agents = @('Codex') }
                    Release = [PSCustomObject] @{ Catalog = @{} }
                    Scope = 'Project'
                    Destination = $mockRoot
                }

                Set-StrictMode -Version 1.0
                Invoke-AgentInstallation @mockParameters -Force
            }

            Should-Invoke -CommandName Get-AgentInstallationPlan -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Get-AgentArchive
        }
    }

    Context 'When a dependency is shared between selected targets' {
        BeforeAll {
            $mockArchive = Join-Path -Path $TestDrive -ChildPath 'archive'
            $mockProject = Join-Path -Path $TestDrive -ChildPath 'project'
            $mockDependency = Join-Path -Path $mockProject -ChildPath '.github/instructions/base.md'
            $mockConsumer = Join-Path -Path $mockProject -ChildPath '.github/instructions/use.md'
            $null = New-Item -Path "$mockArchive/instructions" -ItemType Directory -Force
            $null = New-Item -Path $mockDependency -ItemType File -Force
            [System.IO.File]::WriteAllText($mockDependency, 'old')
            [System.IO.File]::WriteAllText("$mockArchive/instructions/base.md", 'new')
            [System.IO.File]::WriteAllText("$mockArchive/instructions/use.md", 'consumer')

            Mock -CommandName Get-AgentArchive -MockWith { $mockArchive }
            Mock -CommandName Show-AgentDifference
        }

        It 'Should replace the dependency once, create the consumer and clear temporary files' {
            InModuleScope -Parameters @{ MockProject = $mockProject } -ScriptBlock {
                $mockCatalog = [PSCustomObject] @{
                    Items = @(
                        [PSCustomObject] @{
                            Name = 'use'
                            Type = 'Instruction'
                            Files = @(@{ Path = 'instructions/use.md' })
                            Dependencies = @('base')
                        }
                        [PSCustomObject] @{
                            Name = 'base'
                            Type = 'Instruction'
                            Files = @(@{ Path = 'instructions/base.md' })
                            Dependencies = @()
                        }
                    )
                }

                $mockParameters = @{
                    Selection = [PSCustomObject] @{
                        Items = @('use')
                        Exclusions = @()
                        Agents = @('Codex', 'GitHubCopilot')
                    }
                    Release = [PSCustomObject] @{ Catalog = $mockCatalog }
                    Scope = 'Project'
                    Destination = $mockProject
                }

                Set-StrictMode -Version 1.0
                Invoke-AgentInstallation @mockParameters -Force
            }

            [System.IO.File]::ReadAllText($mockDependency) | Should-Be 'new'
            [System.IO.File]::ReadAllText($mockConsumer) | Should-Be 'consumer'
            Test-Path -LiteralPath $mockArchive | Should-BeFalse
            Should-Invoke -CommandName Get-AgentArchive -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Show-AgentDifference -Exactly -Times 1 -Scope It
        }
    }

    Context 'When an update needs another missing saved item' {
        BeforeAll {
            $mockArchive = Join-Path -Path $TestDrive -ChildPath 'blocked-archive'
            $mockProject = Join-Path -Path $TestDrive -ChildPath 'blocked-project'
            $mockConsumer = Join-Path -Path $mockProject -ChildPath '.agents/skills/use/SKILL.md'
            $null = New-Item -Path "$mockArchive/skills/use" -ItemType Directory -Force
            $null = New-Item -Path $mockConsumer -ItemType File -Force
            [System.IO.File]::WriteAllText($mockConsumer, 'old')
            [System.IO.File]::WriteAllText("$mockArchive/skills/use/SKILL.md", 'new')
            Mock -CommandName Get-AgentArchive -MockWith { $mockArchive }
            Mock -CommandName Show-AgentDifference
        }

        It 'Should skip the dependent update and preserve the local item under Force' {
            $mockWarnings = InModuleScope -Parameters @{ MockProject = $mockProject } -ScriptBlock {
                $mockCatalog = [PSCustomObject] @{
                    Items = @(
                        [PSCustomObject] @{
                            Name = 'use'
                            Type = 'Skill'
                            Files = @(@{ Path = 'skills/use/SKILL.md' })
                            Dependencies = @('base')
                        }
                        [PSCustomObject] @{
                            Name = 'base'
                            Type = 'Skill'
                            Files = @(@{ Path = 'skills/base/SKILL.md' })
                            Dependencies = @()
                        }
                    )
                }

                $mockParameters = @{
                    Selection = [PSCustomObject] @{
                        Items = @('use', 'base')
                        Exclusions = @()
                        Agents = @('Codex')
                    }
                    Release = [PSCustomObject] @{ Catalog = $mockCatalog }
                    Scope = 'Project'
                    Destination = $mockProject
                }

                Set-StrictMode -Version 1.0
                Invoke-AgentInstallation @mockParameters -Update -Force 3>&1
            }

            $mockWarnings.Count | Should-Be 2
            [System.IO.File]::ReadAllText($mockConsumer) | Should-Be 'old'
            Test-Path -LiteralPath $mockArchive | Should-BeFalse
            Should-Invoke -CommandName Get-AgentArchive -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Show-AgentDifference
        }
    }

    Context 'When the last file fails during preparation' {
        BeforeAll {
            $mockArchive = Join-Path -Path $TestDrive -ChildPath 'incomplete'
            $mockProject = Join-Path -Path $TestDrive -ChildPath 'untouched'
            $null = New-Item -Path "$mockArchive/skills/use" -ItemType Directory -Force
            [System.IO.File]::WriteAllText("$mockArchive/skills/use/SKILL.md", 'new')
            Mock -CommandName Get-AgentArchive -MockWith { $mockArchive }
        }

        It 'Should stop, clean up and leave the destination untouched' {
            InModuleScope -Parameters @{ MockProject = $mockProject } -ScriptBlock {
                $mockCatalog = [PSCustomObject] @{
                    Items = @(
                        [PSCustomObject] @{
                            Name = 'use'
                            Type = 'Skill'
                            Files = @(
                                @{ Path = 'skills/use/SKILL.md' }
                                @{ Path = 'skills/use/missing.md' }
                            )
                            Dependencies = @()
                        }
                    )
                }

                $mockParameters = @{
                    Selection = [PSCustomObject] @{
                        Items = @('use')
                        Exclusions = @()
                        Agents = @('Codex')
                    }
                    Release = [PSCustomObject] @{ Catalog = $mockCatalog }
                    Scope = 'Project'
                    Destination = $mockProject
                }

                Set-StrictMode -Version 1.0
                $mockError = { Invoke-AgentInstallation @mockParameters -Force } |
                    Should-Throw -AllowNonTerminatingError -ExceptionType ([System.Management.Automation.MethodInvocationException])

                Should-HaveType -Actual $mockError.Exception.InnerException -Expected ([System.IO.FileNotFoundException])
            }

            Test-Path -LiteralPath $mockArchive | Should-BeFalse
            Test-Path -LiteralPath $mockProject | Should-BeFalse
            Should-Invoke -CommandName Get-AgentArchive -Exactly -Times 1 -Scope It
        }
    }
}
