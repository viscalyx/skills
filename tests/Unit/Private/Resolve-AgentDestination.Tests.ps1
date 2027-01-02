[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Resolve-AgentDestination' {
    Context 'When resolving a file for an agent' {
        BeforeDiscovery {
            $mockDestinations = @(
                @{
                    MockAgent = 'Codex'
                    MockScope = 'Project'
                    MockPath = 'skills/example/SKILL.md'
                    MockTarget = '.agents/skills/example/SKILL.md'
                }
                @{
                    MockAgent = 'GitHubCopilot'
                    MockScope = 'Project'
                    MockPath = 'skills/example/scripts/test.ps1'
                    MockTarget = '.github/skills/example/scripts/test.ps1'
                }
                @{
                    MockAgent = 'ClaudeCode'
                    MockScope = 'Project'
                    MockPath = 'skills/example/SKILL.md'
                    MockTarget = '.claude/skills/example/SKILL.md'
                }
                @{
                    MockAgent = 'Codex'
                    MockScope = 'Project'
                    MockPath = 'instructions/style.instructions.md'
                    MockTarget = '.github/instructions/style.instructions.md'
                }
                @{
                    MockAgent = 'GitHubCopilot'
                    MockScope = 'Project'
                    MockPath = 'scripts/helper.ps1'
                    MockTarget = '.github/scripts/helper.ps1'
                }
                @{
                    MockAgent = 'ClaudeCode'
                    MockScope = 'Project'
                    MockPath = 'instructions/style.instructions.md'
                    MockTarget = '.claude/rules/style.instructions.md'
                }
                @{
                    MockAgent = 'Codex'
                    MockScope = 'CurrentUser'
                    MockPath = 'skills/example/SKILL.md'
                    MockTarget = '.agents/skills/example/SKILL.md'
                }
                @{
                    MockAgent = 'GitHubCopilot'
                    MockScope = 'CurrentUser'
                    MockPath = 'skills/example/SKILL.md'
                    MockTarget = '.agents/skills/example/SKILL.md'
                }
                @{
                    MockAgent = 'GitHubCopilot'
                    MockScope = 'CurrentUser'
                    MockPath = 'instructions/style.instructions.md'
                    MockTarget = '.copilot/instructions/style.instructions.md'
                }
                @{
                    MockAgent = 'ClaudeCode'
                    MockScope = 'CurrentUser'
                    MockPath = 'instructions/style.instructions.md'
                    MockTarget = '.claude/rules/style.instructions.md'
                }
                @{
                    MockAgent = 'ClaudeCode'
                    MockScope = 'Project'
                    MockPath = 'scripts/helper.ps1'
                    MockTarget = $null
                }
                @{
                    MockAgent = 'Codex'
                    MockScope = 'CurrentUser'
                    MockPath = 'instructions/style.instructions.md'
                    MockTarget = $null
                }
                @{
                    MockAgent = 'GitHubCopilot'
                    MockScope = 'CurrentUser'
                    MockPath = 'scripts/helper.ps1'
                    MockTarget = $null
                }
            )
        }

        It 'Should resolve <MockPath> for <MockAgent> in <MockScope> scope' -ForEach $mockDestinations {
            $mockParameters = @{
                MockAgent = $MockAgent
                MockScope = $MockScope
                MockPath = $MockPath
                MockRoot = $TestDrive
            }

            $mockResult = InModuleScope -Parameters $mockParameters -ScriptBlock {
                $mockArguments = @{
                    Path = $MockPath
                    Agent = $MockAgent
                    Scope = $MockScope
                    Destination = $MockRoot
                }

                Set-StrictMode -Version 1.0
                Resolve-AgentDestination @mockArguments
            }

            if ($null -eq $MockTarget)
            {
                $mockResult | Should-BeNull
            }
            else
            {
                $mockBase = if ($MockScope -eq 'CurrentUser') { $HOME } else { $TestDrive }
                $mockExpected = Join-Path -Path $mockBase -ChildPath $MockTarget
                [System.IO.Path]::GetFullPath($mockResult) | Should-Be $mockExpected
            }
        }
    }

    Context 'When the path is outside the release layout' {
        It 'Should reject <MockPath>' -ForEach @(
            @{ MockPath = 'other/file' }
            @{ MockPath = 'skills/../other/file' }
            @{ MockPath = 'instructions//example' }
            @{ MockPath = 'skills/test:stream' }
            @{ MockPath = 'skills/test\file' }
        ) {
            $mockInvalid = InModuleScope -ScriptBlock { $script:localizedData.Get_AgentRelease_Invalid }

            $null = {
                InModuleScope -Parameters @{ MockPath = $MockPath } -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Resolve-AgentDestination -Path $MockPath
                }
            } | Should-Throw -ExceptionMessage ($mockInvalid -f $MockPath) -AllowNonTerminatingError
        }

        It 'Should report an unavailable project drive' {
            $null = {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Resolve-AgentDestination -Path 'skills/doc/SKILL.md' -Destination 'MissingProjectDrive:/project'
                }
            } | Should-Throw -AllowNonTerminatingError
        }
    }
}
