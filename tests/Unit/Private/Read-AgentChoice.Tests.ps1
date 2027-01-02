[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Read-AgentChoice' {
    Context 'When the user enters a list of names' {
        BeforeAll {
            Mock -CommandName Read-Host -MockWith { 'edit, plan, edit' }
        }

        It 'Should accept each name once and replace the defaults' {
            $mockNames = InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                Read-AgentChoice -Prompt 'Choose' -Choices 'edit', 'plan', 'review' -Default 'review'
            }

            Should-BeCollection -Actual $mockNames -Expected @('edit', 'plan') -IgnoreOrder
            Should-Invoke -CommandName Read-Host -Exactly -Times 1 -Scope It
        }
    }

    Context 'When the user presses Enter' {
        BeforeAll {
            Mock -CommandName Read-Host -MockWith { '' }
        }

        It 'Should retain the default' {
            $mockName = InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                Read-AgentChoice -Prompt 'Choose' -Choices 'edit', 'plan' -Default 'edit' -Required
            }

            $mockName | Should-Be 'edit'
            Should-Invoke -CommandName Read-Host -Exactly -Times 1 -Scope It
        }
    }

    Context 'When the user clears an optional list' {
        BeforeAll {
            Mock -CommandName Read-Host -MockWith { '-' }
        }

        It 'Should omit the default names' {
            $mockNames = InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                Read-AgentChoice -Prompt 'Choose' -Choices 'edit', 'plan' -Default 'edit'
            }

            $mockNames | Should-BeNull
            Should-Invoke -CommandName Read-Host -Exactly -Times 1 -Scope It
        }
    }

    Context 'When a user enters an unknown name and then corrects it' {
        BeforeAll {
            $mockAnswers = [System.Collections.Generic.Queue[System.String]]::new()
            $mockAnswers.Enqueue('missing')
            $mockAnswers.Enqueue('edit')
            Mock -CommandName Read-Host -MockWith { $mockAnswers.Dequeue() }
        }

        It 'Should reject the first answer and return the valid name' {
            $mockOutput = InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                Read-AgentChoice -Prompt 'Choose' -Choices 'edit', 'plan' -Required 3>&1
            }

            Should-HaveType -Actual $mockOutput[0] -Expected ([System.Management.Automation.WarningRecord])
            $mockOutput[1] | Should-Be 'edit'
            Should-Invoke -CommandName Read-Host -Exactly -Times 2 -Scope It
        }
    }
}
