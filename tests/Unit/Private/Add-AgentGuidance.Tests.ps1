[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Add-AgentGuidance' {
    BeforeAll {
        $mockSection = InModuleScope -ScriptBlock { $script:AgentGuidance.Trim() }
    }

    Context 'When the user requests only a preview' {
        It 'Should print the guidance for manual insertion' {
            $mockOutput = InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                Add-AgentGuidance -Scope Print 6>&1
            }

            $mockOutput.MessageData | Should-BeString -Expected $mockSection
        }

        It 'Should honor WhatIf with Force' {
            $mockRoot = Join-Path -Path $TestDrive -ChildPath 'preview'

            InModuleScope -Parameters @{ MockRoot = $mockRoot } -ScriptBlock {
                Set-StrictMode -Version 1.0
                Add-AgentGuidance -Scope Project -Destination $MockRoot -Force -WhatIf 6>$null
            }

            Test-Path -LiteralPath $mockRoot | Should-BeFalse
        }

        It 'Should skip the file and preview for Skip' {
            $mockResult = InModuleScope -Parameters @{ MockRoot = $TestDrive } -ScriptBlock {
                Set-StrictMode -Version 1.0
                Add-AgentGuidance -Scope Skip -Destination $MockRoot -Force 6>&1
            }

            $mockResult | Should-BeNull
            Test-Path -LiteralPath "$TestDrive/AGENTS.md" | Should-BeFalse
        }
    }

    Context 'When the user selects the Codex profile' {
        BeforeAll {
            $mockSavedHome = $env:CODEX_HOME
            $env:CODEX_HOME = Join-Path -Path $TestDrive -ChildPath 'profile'
        }

        AfterAll {
            $env:CODEX_HOME = $mockSavedHome
        }

        It 'Should create the profile file with only the approved guidance' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                Add-AgentGuidance -Scope CurrentUser -Force 6>$null
            }

            $mockResult = [System.IO.File]::ReadAllText("$env:CODEX_HOME/AGENTS.md")
            $mockResult | Should-BeString -Expected "$mockSection`n" -CaseSensitive
        }
    }

    Context 'When the user has no custom Codex profile' {
        BeforeAll {
            $mockSavedHome = $env:CODEX_HOME
            $env:CODEX_HOME = $null
            Mock -CommandName Test-Path -MockWith { $false }
        }

        AfterAll {
            $env:CODEX_HOME = $mockSavedHome
        }

        It 'Should check the default profile path for an existing file' {
            $mockExpected = Join-Path -Path $HOME -ChildPath '.codex/AGENTS.md'

            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                Add-AgentGuidance -Scope CurrentUser -WhatIf 6>$null
            }

            Should-Invoke -CommandName Test-Path -Exactly -Times 1 -Scope It -ParameterFilter {
                $LiteralPath -eq $mockExpected -and $PathType -eq 'Leaf'
            }
        }
    }

    Context 'When the project already has an AGENTS.md file' {
        It 'Should keep project text and append a previewed section' {
            $mockOriginal = '# Existing project rules'
            [System.IO.File]::WriteAllText("$TestDrive/AGENTS.md", $mockOriginal)

            $mockOutput = InModuleScope -Parameters @{ MockRoot = $TestDrive } -ScriptBlock {
                Set-StrictMode -Version 1.0
                Add-AgentGuidance -Scope Project -Destination $MockRoot -Force 6>&1
            }

            $mockOutput.MessageData | Should-BeString -Expected $mockSection
            $mockResult = [System.IO.File]::ReadAllText("$TestDrive/AGENTS.md")
            $mockResult | Should-BeString -Expected "$mockOriginal`n`n$mockSection`n" -CaseSensitive
        }

        It 'Should recognize identical guidance with Windows line endings and skip the preview' {
            $mockOriginal = $mockSection -replace '\r?\n', "`r`n"
            [System.IO.File]::WriteAllText("$TestDrive/AGENTS.md", $mockOriginal)

            $mockOutput = InModuleScope -Parameters @{ MockRoot = $TestDrive } -ScriptBlock {
                Set-StrictMode -Version 1.0
                Add-AgentGuidance -Scope Project -Destination $MockRoot -Force 6>&1
            }

            $mockOutput | Should-BeNull
            [System.IO.File]::ReadAllText("$TestDrive/AGENTS.md") | Should-BeString -Expected $mockOriginal
        }

        It 'Should preserve modified guidance and print the proposed replacement even with Force' {
            $mockPath = Join-Path -Path $TestDrive -ChildPath 'AGENTS.md'
            $mockOriginal = "## Instruction selection`n`nProject-specific rules."
            [System.IO.File]::WriteAllText($mockPath, $mockOriginal)
            $mockManual = InModuleScope -ScriptBlock { $script:localizedData.Add_AgentGuidance_Manual }

            $mockOutput = @(InModuleScope -Parameters @{ MockRoot = $TestDrive } -ScriptBlock {
                Set-StrictMode -Version 1.0
                Add-AgentGuidance -Scope Project -Destination $MockRoot -Force 6>&1 3>&1
            })

            $mockOutput[0].MessageData | Should-BeString -Expected $mockSection
            $mockOutput[1].Message | Should-Be ($mockManual -f $mockPath)
            [System.IO.File]::ReadAllText($mockPath) | Should-BeString -Expected $mockOriginal
        }
    }

    Context 'When the destination points to a file' {
        It 'Should report the failure to create a project directory' {
            $mockPath = Join-Path -Path $TestDrive -ChildPath 'file.txt'
            [System.IO.File]::WriteAllText($mockPath, 'Keep')

            $null = {
                InModuleScope -Parameters @{ MockRoot = $mockPath } -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Add-AgentGuidance -Scope Project -Destination $MockRoot -Force 6>$null
                }
            } | Should-Throw -AllowNonTerminatingError

            [System.IO.File]::ReadAllText($mockPath) | Should-Be 'Keep'
        }
    }
}
