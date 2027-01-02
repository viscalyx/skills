[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Find-AgentGroup' {
    It 'Should have one parameter set' {
        (Get-Command -Name 'Find-AgentGroup').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName = 'Find-AgentGroup'
            MockParameterSetName = '__AllParameterSets'
            MockExpectedParameters = '[[-Name] <string>] [[-Search] <string>] [[-Version] <string>] [-Preview] [<CommonParameters>]'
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
        $mockOutputTypes = @((Get-Command -Name 'Find-AgentGroup').OutputType.Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Management.Automation.PSObject') -IgnoreOrder
    }

    Context 'When items belong to more than one group' {
        BeforeAll {
            Mock -CommandName Get-AgentArchive
            Mock -CommandName Get-AgentRelease -MockWith {
                [PSCustomObject] @{
                    Catalog = @{
                        Groups = @(
                            [PSCustomObject] @{
                                Name = 'general'
                                Description = 'Skills for every project.'
                            }
                            [PSCustomObject] @{
                                Name = 'testing'
                                Description = 'Test scripts (PowerShell).'
                            }
                        )
                        Items = @(
                            [PSCustomObject] @{
                                Name = 'review'
                                Groups = @('general', 'testing')
                            }
                            [PSCustomObject] @{
                                Name = 'pester-tests'
                                Groups = @('testing')
                            }
                        )
                    }
                }
            }
        }

        It 'Should list each group with its own members' {
            $mockResult = @(Find-AgentGroup)

            Should-BeCollection -Actual $mockResult.Name -Expected @('general', 'testing')
            Should-BeCollection -Actual $mockResult[0].Members -Expected @('review')
            Should-BeCollection -Actual $mockResult[1].Members -Expected @('review', 'pester-tests')
            Should-Invoke -CommandName Get-AgentRelease -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Get-AgentArchive
        }

        It 'Should match a literal description in the requested preview' {
            $mockResult = @(Find-AgentGroup -Search '(PowerShell)' -Preview)

            $mockResult.Count | Should-Be 1
            $mockResult[0].Name | Should-Be 'testing'
            $mockResult[0].Description | Should-Be 'Test scripts (PowerShell).'
            Should-Invoke -CommandName Get-AgentRelease -Exactly -Times 1 -Scope It -ParameterFilter { $Preview }
        }

        It 'Should require both search filters to match within a specific release' {
            $mockResult = @(Find-AgentGroup -Name 'gen*' -Search 'scripts' -Version '1.0.0')

            $mockResult.Count | Should-Be 0
            Should-Invoke -CommandName Get-AgentRelease -Exactly -Times 1 -Scope It -ParameterFilter {
                $Version -eq '1.0.0'
            }
        }
    }

    Context 'When the release cannot be verified' {
        BeforeAll {
            Mock -CommandName Get-AgentRelease -MockWith { throw 'Catalog unavailable' }
            Mock -CommandName Get-AgentArchive
        }

        It 'Should stop without downloading an archive' {
            $null = { Find-AgentGroup } | Should-Throw -ExceptionMessage 'Catalog unavailable' -AllowNonTerminatingError

            Should-Invoke -CommandName Get-AgentRelease -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Get-AgentArchive
        }
    }
}
