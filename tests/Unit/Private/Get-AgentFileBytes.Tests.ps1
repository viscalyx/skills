[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Get-AgentFileBytes' {
    Context 'When a file needs no conversion' {
        It 'Should preserve the original bytes of <MockName> for <MockAgent>' -ForEach @(
            @{
                MockName = 'first.instructions.md'
                MockAgent = 'Codex'
            }
            @{
                MockName = 'second.instructions.md'
                MockAgent = 'GitHubCopilot'
            }
            @{
                MockName = 'example.bin'
                MockAgent = 'ClaudeCode'
            }
        ) {
            $mockBytes = [System.Byte[]] @(0, 1, 200, 255)
            $mockPath = Join-Path -Path $TestDrive -ChildPath $MockName
            [System.IO.File]::WriteAllBytes($mockPath, $mockBytes)

            $mockResult = InModuleScope -Parameters @{ MockPath = $mockPath; MockAgent = $MockAgent } -ScriptBlock {
                Set-StrictMode -Version 1.0
                Get-AgentFileBytes -Path $MockPath -Agent $MockAgent
            }

            Should-HaveType -Actual $mockResult -Expected ([System.Byte[]])
            Should-BeCollection -Actual @($mockResult) -Expected @($mockBytes)
        }
    }

    Context 'When converting instruction metadata for Claude Code' {
        It 'Should split top-level globs and preserve braces, the description and body' {
            $mockInput = @(
                '---'
                'description: Write tests.'
                'applyTo: "src/{One,Two}/**/*.ps1, tests/*.ps1"'
                '---'
                'Keep the original wording.'
            ) -join "`n"
            $mockExpected = @(
                '---'
                'description: Write tests.'
                'paths:'
                '  - "src/{One,Two}/**/*.ps1"'
                '  - "tests/*.ps1"'
                '---'
                'Keep the original wording.'
            ) -join "`n"
            $mockPath = Join-Path -Path $TestDrive -ChildPath 'style.instructions.md'
            [System.IO.File]::WriteAllText($mockPath, $mockInput)

            $mockResult = InModuleScope -Parameters @{ MockPath = $mockPath } -ScriptBlock {
                Set-StrictMode -Version 1.0
                Get-AgentFileBytes -Path $MockPath -Agent ClaudeCode
            }

            [System.Text.Encoding]::UTF8.GetString($mockResult) | Should-BeString -Expected $mockExpected -CaseSensitive
        }

        It 'Should reject an instruction with no path filter' {
            $mockPath = Join-Path -Path $TestDrive -ChildPath 'invalid.instructions.md'
            [System.IO.File]::WriteAllText($mockPath, 'No filter')
            $mockInvalid = InModuleScope -ScriptBlock { $script:localizedData.Get_AgentRelease_Invalid }

            $null = {
                InModuleScope -Parameters @{ MockPath = $mockPath } -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Get-AgentFileBytes -Path $MockPath -Agent ClaudeCode
                }
            } | Should-Throw -ExceptionMessage ($mockInvalid -f $mockPath) -AllowNonTerminatingError
        }
    }
}
