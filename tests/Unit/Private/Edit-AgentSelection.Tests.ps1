[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Edit-AgentSelection' {
    Context 'When Space suspends an individual subset' {
        It 'Should restore the subset without subscribing to the group' {
            $mockSelection = [PSCustomObject] @{
                Groups = @()
                ExplicitItems = @('one', 'two', 'three')
                Exclusions = @()
            }
            $mockEdit = @{
                Selection = $mockSelection
                History = @{}
                Name = 'tools'
                Members = @('one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine')
            }

            InModuleScope -Parameters @{ MockEdit = $mockEdit } -ScriptBlock {
                Set-StrictMode -Version 1.0
                Edit-AgentSelection @mockEdit
            }

            $mockSelection.ExplicitItems.Count | Should-Be 0

            InModuleScope -Parameters @{ MockEdit = $mockEdit } -ScriptBlock {
                Set-StrictMode -Version 1.0
                Edit-AgentSelection @mockEdit
            }

            Should-BeCollection -Actual $mockSelection.ExplicitItems -Expected @('one', 'two', 'three')
            $mockSelection.Groups.Count | Should-Be 0
        }
    }

    Context 'When a shared item changes while a group is suspended' {
        It 'Should preserve the second group and respect the more recent exclusion' {
            $mockSelection = [PSCustomObject] @{
                Groups = @('tools', 'testing')
                ExplicitItems = @()
                Items = @('shared')
                Exclusions = @()
            }
            $mockEdit = @{
                Selection = $mockSelection
                History = @{}
                Name = 'tools'
                Members = @('shared', 'other')
            }

            InModuleScope -Parameters @{ MockEdit = $mockEdit } -ScriptBlock {
                Set-StrictMode -Version 1.0
                Edit-AgentSelection @mockEdit
            }

            Should-BeCollection -Actual $mockSelection.Groups -Expected @('testing')
            $mockSelection.Exclusions.Count | Should-Be 0

            InModuleScope -Parameters @{ MockEdit = $mockEdit } -ScriptBlock {
                Set-StrictMode -Version 1.0
                Edit-AgentSelection -Selection $mockEdit.Selection -History $mockEdit.History -Name shared -RequiredBy @{}

                Set-StrictMode -Version 1.0
                Edit-AgentSelection @mockEdit
            }

            Should-BeCollection -Actual $mockSelection.Groups -Expected @('testing', 'tools')
            Should-BeCollection -Actual $mockSelection.Exclusions -Expected @('shared')
        }
    }

    Context 'When a dependency is locked' {
        It 'Should leave its independent selection intact' {
            $mockSelection = [PSCustomObject] @{
                ExplicitItems = @('base')
                Items = @('base')
                Exclusions = @()
            }

            InModuleScope -Parameters @{ MockSelection = $mockSelection } -ScriptBlock {
                Set-StrictMode -Version 1.0
                Edit-AgentSelection -Selection $mockSelection -History @{} -Name base -RequiredBy @{ Base = @('consumer') }
            }

            Should-BeCollection -Actual $mockSelection.ExplicitItems -Expected @('base')
            $mockSelection.Exclusions.Count | Should-Be 0
        }
    }
}
