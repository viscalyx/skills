[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Import-AgentSelection' {
    Context 'When the schema version is unsupported' {
        BeforeAll {
            Mock -CommandName Get-Content -MockWith {
                '{"SchemaVersion":1,"Items":[],"Groups":[],"Agents":["Codex"],"Exclusions":[]}'
            }
        }

        It 'Should reject the manifest before any items are used' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { Import-AgentSelection -ManifestPath 'invalid.json' } |
                    Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'InvalidAgentSelection,Import-AgentSelection'
            }

            Should-Invoke -CommandName Get-Content -Exactly -Times 1 -Scope It
        }
    }

    Context 'When the manifest contains valid preferences' {
        BeforeAll {
            Mock -CommandName Get-Content -MockWith {
                '{"SchemaVersion":2,"ExplicitItems":["plan"],"Items":["plan"],"Groups":[],"Agents":["Codex"],"Exclusions":[]}'
            }
        }

        It 'Should preserve the selected names and agents' {
            $mockSelection = InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                Import-AgentSelection -ManifestPath 'saved.json'
            }

            Should-BeCollection -Actual $mockSelection.Items -Expected @('plan')
            Should-BeCollection -Actual $mockSelection.Agents -Expected @('Codex')
            Should-Invoke -CommandName Get-Content -Exactly -Times 1 -Scope It
        }
    }

    Context 'When a saved agent is unknown' {
        BeforeAll {
            Mock -CommandName Get-Content -MockWith {
                '{"SchemaVersion":2,"ExplicitItems":["plan"],"Items":[],"Groups":[],"Agents":["unknown"],"Exclusions":[]}'
            }
        }

        It 'Should reject the unsupported target' {
            InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                $null = { Import-AgentSelection -ManifestPath 'invalid.json' } |
                    Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'InvalidAgentSelection,Import-AgentSelection'
            }

            Should-Invoke -CommandName Get-Content -Exactly -Times 1 -Scope It
        }
    }
}
