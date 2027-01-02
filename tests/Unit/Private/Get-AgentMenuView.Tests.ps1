[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Get-AgentMenuView' {
    BeforeAll {
        $mockSource = [PSCustomObject] @{
            Name = 'tdd'
            Description = 'Test before implementation'
            Groups = @('testing')
            Dependencies = @('design')
            Recommendations = @([PSCustomObject] @{ Name = 'review'; Reason = 'Inspect the implementation' })
            Type = 'Skill'
        }
        $mockTarget = [PSCustomObject] @{
            Name = 'review'
            Description = 'Check changes'
            Groups = @('testing', 'delivery')
            Dependencies = @()
            Recommendations = @()
            Type = 'Skill'
        }
        $mockMenu = @{
            Items = @{ tdd = $mockSource; review = $mockTarget }
            Members = @{ testing = @($mockSource, $mockTarget) }
            Resolved = @{ RequiredBy = @{}; Included = @($mockSource) }
            Labels = @{
                Requires = 'Requires'
                Related = 'Related'
                Reason = 'Recommended by {0}'
                Groups = 'Groups'
                Skill = 'Skills'
                Helper = 'Helpers'
                Instruction = 'Instructions'
            }
        }
    }

    Context 'When a filter matches only an item description' {
        It 'Should keep the hidden choice and show its matching sibling' {
            $mockRows = InModuleScope -Parameters @{ MockMenu = $mockMenu } -ScriptBlock {
                Set-StrictMode -Version 1.0
                Get-AgentMenuView -Menu $mockMenu -Step Content -Path testing -Filter changes
            }

            $mockRows.Name | Should-Be 'review'
            $mockRows.Marker | Should-Be '[ ]'
            $mockMenu.Resolved.Included[0].Name | Should-Be 'tdd'
        }
    }

    Context 'When the user explores a recommendation' {
        It 'Should show the reason from the current source' {
            $mockRows = InModuleScope -Parameters @{ MockMenu = $mockMenu } -ScriptBlock {
                Set-StrictMode -Version 1.0
                Get-AgentMenuView -Menu $mockMenu -Step Content -Path testing, tdd -Filter review
            }

            $mockRows.Section | Should-Be 'Related'
            $mockRows.Details | Should-ContainCollection @('Recommended by tdd', 'Inspect the implementation')
        }
    }
}
