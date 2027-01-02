[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Resolve-AgentSelection' {
    BeforeAll {
        $mockCatalog = [PSCustomObject] @{
            Items = @(
                [PSCustomObject] @{ Name = 'first'; Groups = @('common'); Dependencies = @('second') }
                [PSCustomObject] @{ Name = 'second'; Groups = @('common'); Dependencies = @('third') }
                [PSCustomObject] @{ Name = 'third'; Groups = @('extra'); Dependencies = @() }
                [PSCustomObject] @{ Name = 'fourth'; Groups = @('extra'); Dependencies = @() }
            )
        }
    }

    Context 'When a dependency is excluded and another is also explicit' {
        It 'Should include the transitive requirements once and preserve the independent choice' {
            $mockSelection = [PSCustomObject] @{
                Groups = @('common')
                ExplicitItems = @('third')
                Exclusions = @('second')
                Items = @('obsolete')
            }

            $mockArguments = @{ MockCatalog = $mockCatalog; MockSelection = $mockSelection }
            $mockState = InModuleScope -Parameters $mockArguments -ScriptBlock {
                Set-StrictMode -Version 1.0
                Resolve-AgentSelection -Catalog $mockCatalog -Selection $mockSelection
            }

            Should-BeCollection -Actual $mockSelection.Items -Expected @('first', 'third')
            Should-BeCollection -Actual @($mockState.Included.Name) -Expected @('third', 'second', 'first')
            Should-BeCollection -Actual $mockState.RequiredBy.third -Expected @('second')
            Should-BeCollection -Actual $mockState.RequiredBy.second -Expected @('first')
        }
    }

    Context 'When only an individual item remains' {
        It 'Should release the lock and omit the former group members' {
            $mockSelection = [PSCustomObject] @{
                Groups = @()
                ExplicitItems = @('third')
                Exclusions = @()
                Items = @('first', 'third')
            }

            $mockArguments = @{ MockCatalog = $mockCatalog; MockSelection = $mockSelection }
            $mockState = InModuleScope -Parameters $mockArguments -ScriptBlock {
                Set-StrictMode -Version 1.0
                Resolve-AgentSelection -Catalog $mockCatalog -Selection $mockSelection
            }

            Should-BeCollection -Actual @($mockState.Included.Name) -Expected @('third')
            $mockState.RequiredBy.Count | Should-Be 0
        }
    }
}
