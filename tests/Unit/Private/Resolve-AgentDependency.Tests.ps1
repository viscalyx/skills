[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Resolve-AgentDependency' {
    Context 'When two consumers share a transitive dependency' {
        It 'Should return each dependency once before either consumer' {
            $mockItems = InModuleScope -ScriptBlock {
                $mockCatalog = [PSCustomObject] @{
                    Items = @(
                        [PSCustomObject] @{ Name = 'first'; Dependencies = @('shared') }
                        [PSCustomObject] @{ Name = 'second'; Dependencies = @('shared') }
                        [PSCustomObject] @{ Name = 'shared'; Dependencies = @('base') }
                        [PSCustomObject] @{ Name = 'base'; Dependencies = @() }
                    )
                }

                Set-StrictMode -Version 1.0
                Resolve-AgentDependency -Catalog $mockCatalog -Name first, second
            }

            Should-BeCollection -Actual $mockItems.Name -Expected @('base', 'shared', 'first', 'second')
        }
    }

    Context 'When the catalog omits a required item' {
        It 'Should stop without returning a partial order' {
            InModuleScope -ScriptBlock {
                $mockCatalog = @{ Items = @(@{ Name = 'first'; Dependencies = @('missing') }) }

                Set-StrictMode -Version 1.0
                $null = { Resolve-AgentDependency -Catalog $mockCatalog -Name first } |
                    Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'AgentItemNotFound,Resolve-AgentDependency'
            }
        }
    }

    Context 'When an item depends on itself' {
        It 'Should reject the cycle' {
            InModuleScope -ScriptBlock {
                $mockCatalog = @{ Items = @(@{ Name = 'first'; Dependencies = @('first') }) }

                Set-StrictMode -Version 1.0
                $null = { Resolve-AgentDependency -Catalog $mockCatalog -Name first } |
                    Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'CyclicAgentDependency,Resolve-AgentDependency'
            }
        }
    }
}
