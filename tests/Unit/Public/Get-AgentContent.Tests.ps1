[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Get-AgentContent' {
    It 'Should have one parameter set' {
        (Get-Command -Name 'Get-AgentContent').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName = 'Get-AgentContent'
            MockParameterSetName = '__AllParameterSets'
            MockExpectedParameters = '[[-Name] <string[]>] [[-Version] <string>] [-Preview] [<CommonParameters>]'
        }
    ) {
        $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $MockParameterSetName } |
            Select-Object -Property @(
                @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
            )

        $mockParameterSet.ParameterSetName | Should-Be $MockParameterSetName
        $mockParameterSet.ParameterListAsString | Should-Be $MockExpectedParameters
    }

    It 'Should declare the expected output types' {
        $mockOutputTypes = @((Get-Command -Name 'Get-AgentContent').OutputType.Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Management.Automation.PSObject') -IgnoreOrder
    }

    Context 'When a release contains several files per skill' {
        BeforeAll {
            Mock -CommandName Get-AgentArchive
            Mock -CommandName Get-AgentRelease -MockWith {
                [PSCustomObject] @{
                    Catalog = @{
                        Version = '2.0.0'
                        Items = @(
                            [PSCustomObject] @{
                                Name = 'review'
                                Type = 'Skill'
                                Files = @(
                                    @{
                                        Path = 'skills/review/SKILL.md'
                                        Size = 30
                                        SHA256 = 'a' * 64
                                    }
                                    @{
                                        Path = 'skills/review/examples/input.txt'
                                        Size = 42
                                        SHA256 = 'b' * 64
                                    }
                                )
                            }
                            [PSCustomObject] @{
                                Name = 'style'
                                Type = 'Instruction'
                                Files = @(
                                    @{
                                        Path = 'instructions/style.instructions.md'
                                        Size = 50
                                        SHA256 = 'c' * 64
                                    }
                                )
                            }
                        )
                    }
                }
            }
        }

        It 'Should return the full catalog without downloading the archive' {
            $mockResult = @(Get-AgentContent)

            $mockResult.Count | Should-Be 3
            $mockResult[2].Type | Should-Be 'Instruction'
            $mockResult[2].Name | Should-Be 'style'
            $mockResult[2].Path | Should-Be 'instructions/style.instructions.md'
            Should-Invoke -CommandName Get-AgentRelease -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Get-AgentArchive
        }

        It 'Should return metadata for the selected item and all its supporting files' {
            $mockResult = @(Get-AgentContent -Name review,unknown -Version '2.0.0')

            $mockResult.Count | Should-Be 2
            $mockResult[1].Name | Should-Be 'review'
            $mockResult[1].Type | Should-Be 'Skill'
            $mockResult[1].Version | Should-Be '2.0.0'
            $mockResult[1].Path | Should-Be 'skills/review/examples/input.txt'
            $mockResult[1].Size | Should-Be 42
            $mockResult[1].SHA256 | Should-Be ('b' * 64)
            Should-Invoke -CommandName Get-AgentRelease -Exactly -Times 1 -Scope It -ParameterFilter {
                $Version -eq '2.0.0'
            }
            Should-NotInvoke -CommandName Get-AgentArchive
        }
    }

    Context 'When the release cannot be verified' {
        BeforeAll {
            Mock -CommandName Get-AgentRelease -MockWith { throw 'Catalog unavailable' }
            Mock -CommandName Get-AgentArchive
        }

        It 'Should stop without downloading an archive' {
            $null = { Get-AgentContent } | Should-Throw -ExceptionMessage 'Catalog unavailable' -AllowNonTerminatingError

            Should-Invoke -CommandName Get-AgentRelease -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Get-AgentArchive
        }
    }
}
