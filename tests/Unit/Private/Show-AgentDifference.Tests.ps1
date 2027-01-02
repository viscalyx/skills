[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Show-AgentDifference' {
    Context 'When the local and proposed content share a prefix and suffix' {
        BeforeAll {
            $mockPath = Join-Path -Path $TestDrive -ChildPath 'change.md'
            [System.IO.File]::WriteAllText($mockPath, "title`nold`nend")
        }

        It 'Should show the removed and added lines and omit common lines' {
            $mockOutput = InModuleScope -Parameters @{ MockPath = $mockPath } -ScriptBlock {
                Set-StrictMode -Version 1.0
                Show-AgentDifference -Path $mockPath -Content "title`nnew`nend" 6>&1
            }

            $mockOutput.Count | Should-Be 3
            $mockOutput[1].MessageData | Should-Be '- old'
            $mockOutput[2].MessageData | Should-Be '+ new'
        }
    }

    Context 'When only the line endings differ' {
        BeforeAll {
            $mockPath = Join-Path -Path $TestDrive -ChildPath 'line-endings.md'
            [System.IO.File]::WriteAllText($mockPath, "title`r`nend")
        }

        It 'Should identify the formatting change' {
            $mockOutput = InModuleScope -Parameters @{ MockPath = $mockPath } -ScriptBlock {
                Set-StrictMode -Version 1.0
                Show-AgentDifference -Path $mockPath -Content "title`nend" 6>&1
            }

            $mockExpected = InModuleScope -ScriptBlock { $script:localizedData.Show_AgentDifference_Encoding }
            $mockOutput.Count | Should-Be 2
            $mockOutput[1].MessageData | Should-Be $mockExpected
        }
    }
}
