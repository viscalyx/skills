[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Find-AgentInstruction' {
    It 'Should have one parameter set' {
        (Get-Command -Name 'Find-AgentInstruction').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName = 'Find-AgentInstruction'
            MockParameterSetName = '__AllParameterSets'
            MockExpectedParameters = '[[-Name] <string>] [[-Search] <string>] [[-Group] <string>] [[-Version] <string>] [-Preview] [<CommonParameters>]'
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
        $mockOutputTypes = @((Get-Command -Name 'Find-AgentInstruction').OutputType.Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Management.Automation.PSObject') -IgnoreOrder
    }

    Context 'When the catalog contains several types and groups' {
        BeforeAll {
            Mock -CommandName Get-AgentArchive
            Mock -CommandName Get-AgentRelease -MockWith {
                [PSCustomObject] @{
                    Catalog = @{
                        Items = @(
                            [PSCustomObject] @{
                                Name = 'review-docs'
                                Type = 'Instruction'
                                Description = 'Check text (English).'
                                Groups = @('general', 'writing')
                            }
                            [PSCustomObject] @{
                                Name = 'review-code'
                                Type = 'Instruction'
                                Description = 'Check text in English.'
                                Groups = @('general')
                            }
                            [PSCustomObject] @{
                                Name = 'review-tests'
                                Type = 'Skill'
                                Description = 'Check tests.'
                                Groups = @('general')
                            }
                        )
                    }
                }
            }
        }

        It 'Should return all published instructions from the full release by default' {
            $mockResult = @(Find-AgentInstruction)

            Should-BeCollection -Actual $mockResult.Name -Expected @('review-docs', 'review-code') -IgnoreOrder
            Should-Invoke -CommandName Get-AgentRelease -Exactly -Times 1 -Scope It -ParameterFilter {
                -not $Version -and -not $Preview
            }
            Should-NotInvoke -CommandName Get-AgentArchive
        }

        It 'Should match literal text in a description on a preview release' {
            $mockResult = @(Find-AgentInstruction -Search '(English)' -Preview)

            $mockResult.Count | Should-Be 1
            $mockResult[0].Name | Should-Be 'review-docs'
            Should-Invoke -CommandName Get-AgentRelease -Exactly -Times 1 -Scope It -ParameterFilter { $Preview }
            Should-NotInvoke -CommandName Get-AgentArchive
        }

        It 'Should restrict wildcard matches to the given group and release' {
            $mockResult = @(Find-AgentInstruction -Name 'review-*' -Group writing -Version '1.0.0')

            $mockResult.Count | Should-Be 1
            $mockResult[0].Name | Should-Be 'review-docs'
            Should-Invoke -CommandName Get-AgentRelease -Exactly -Times 1 -Scope It -ParameterFilter {
                $Version -eq '1.0.0' -and -not $Preview
            }
        }

        It 'Should require the name pattern and search text to match the same item' {
            $mockResult = @(Find-AgentInstruction -Name '*code' -Search 'docs')

            $mockResult.Count | Should-Be 0
            Should-Invoke -CommandName Get-AgentRelease -Exactly -Times 1 -Scope It
        }
    }

    Context 'When the release cannot be verified' {
        BeforeAll {
            Mock -CommandName Get-AgentRelease -MockWith { throw 'Catalog unavailable' }
            Mock -CommandName Get-AgentArchive
        }

        It 'Should stop without downloading an archive' {
            $null = { Find-AgentInstruction } | Should-Throw -ExceptionMessage 'Catalog unavailable' -AllowNonTerminatingError

            Should-Invoke -CommandName Get-AgentRelease -Exactly -Times 1 -Scope It
            Should-NotInvoke -CommandName Get-AgentArchive
        }
    }
}
