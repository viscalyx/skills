[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Read-AgentChoice' {
    Context 'When the user chooses the second action' {
        BeforeAll {
            Mock -CommandName Get-Host -MockWith {
                $mockInterface = [PSCustomObject] @{}
                $mockInterface | Add-Member -MemberType ScriptMethod -Name PromptForChoice -Value { return 1 }
                [PSCustomObject] @{ UI = $mockInterface }
            }
        }

        It 'Should return the selected name without its accelerator' {
            $mockChoice = InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                Read-AgentChoice -Prompt 'Missing item' -Choices '&Skip', '&Install', '&Remove'
            }

            $mockChoice | Should-Be 'Install'
            Should-Invoke -CommandName Get-Host -Exactly -Times 1 -Scope It
        }
    }
}
