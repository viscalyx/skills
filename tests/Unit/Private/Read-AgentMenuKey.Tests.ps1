[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Read-AgentMenuKey' {
    Context 'When only numbered input is available' {
        BeforeDiscovery {
            $mockCases = @(
                @{ MockInput = '2'; MockExpected = 'Spacebar'; MockCursor = 1 }
                @{ MockInput = '>3'; MockExpected = 'RightArrow'; MockCursor = 2 }
                @{ MockInput = '?3'; MockExpected = 'Refresh'; MockCursor = 2 }
                @{ MockInput = 'a2'; MockExpected = 'A'; MockCursor = 1 }
                @{ MockInput = '7'; MockExpected = 'Refresh'; MockCursor = 0 }
                @{ MockInput = '0'; MockExpected = 'Refresh'; MockCursor = 0 }
                @{ MockInput = 'q'; MockExpected = 'Cancel'; MockCursor = 0 }
                @{ MockInput = 'b'; MockExpected = 'Backspace'; MockCursor = 0 }
                @{ MockInput = '<'; MockExpected = 'LeftArrow'; MockCursor = 0 }
                @{ MockInput = ''; MockExpected = 'Enter'; MockCursor = 0 }
            )
        }

        Context 'When the response is <MockInput>' -ForEach $mockCases {
            BeforeAll {
                Mock -CommandName Read-Host -MockWith { $mockInput }
            }

            It 'Should translate the response to <MockExpected>' {
                $mockMenu = @{ Cursor = 0; Labels = @{ Input = 'Choice' } }
                $mockAction = InModuleScope -Parameters @{ MockMenu = $mockMenu } -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Read-AgentMenuKey -Menu $mockMenu -Count 3
                }

                $mockAction | Should-Be $mockExpected
                $mockMenu.Cursor | Should-Be $mockCursor
                Should-Invoke -CommandName Read-Host -Exactly -Times 1 -Scope It
            }
        }
    }

    Context 'When searching in the numbered view' {
        BeforeAll {
            Mock -CommandName Read-Host -MockWith { '/power' }
        }

        It 'Should filter the content from the first row' {
            $mockMenu = @{ Steps = @('Content'); Index = 0; Cursor = 3; Labels = @{ Input = 'Choice' } }
            $mockAction = InModuleScope -Parameters @{ MockMenu = $mockMenu } -ScriptBlock {
                Set-StrictMode -Version 1.0
                Read-AgentMenuKey -Menu $mockMenu -Count 5
            }

            $mockAction | Should-Be 'Refresh'
            $mockMenu.Cursor | Should-Be 0
            $mockMenu.Filter | Should-Be 'power'
            Should-Invoke -CommandName Read-Host -Exactly -Times 1 -Scope It
        }
    }
}
