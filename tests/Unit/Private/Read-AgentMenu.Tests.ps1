[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Read-AgentMenu' {
    BeforeAll {
        $mockCatalog = [PSCustomObject] @{
            Groups = @([PSCustomObject] @{ Name = 'general'; Description = 'General content' })
            Items = @(
                [PSCustomObject] @{
                    Type = 'Skill'
                    Name = 'review'
                    Description = 'Review code'
                    Groups = @('general')
                    Dependencies = @('base')
                    Recommendations = @()
                }
                [PSCustomObject] @{
                    Type = 'Skill'
                    Name = 'base'
                    Description = 'Base content'
                    Groups = @('general')
                    Dependencies = @()
                    Recommendations = @()
                }
            )
        }

        Mock -CommandName Write-Information
    }

    BeforeEach {
        $mockSelection = [PSCustomObject] @{
            Groups = @()
            Exclusions = @()
            ExplicitItems = @()
            Items = @()
            Agents = @('Codex')
        }
        $mockParameters = @{
            MockSelection = $mockSelection
            MockCatalog = $mockCatalog
            MockPath = "$TestDrive/skills.json"
        }
    }

    Context 'When the user navigates back and confirms the last step' {
        BeforeAll {
            $mockKeys = [System.Collections.Generic.Queue[System.String]]::new([string[]] @(
                'RightArrow', 'Spacebar', 'RightArrow', 'Spacebar', 'LeftArrow', 'LeftArrow',
                'Enter', 'Spacebar', 'Enter', 'DownArrow', 'Spacebar', 'Backspace', 'Enter',
                'Enter', 'DownArrow', 'Enter', 'DownArrow', 'Enter'
            ))
            Mock -CommandName Read-AgentMenuKey -MockWith { $mockKeys.Dequeue() }
        }

        It 'Should keep the chosen item, its dependency and the replacement agent' {
            $mockAnswer = InModuleScope -Parameters $mockParameters -ScriptBlock {
                Set-StrictMode -Version 1.0
                Read-AgentMenu -Catalog $mockCatalog -Selection $mockSelection -Parameters @{} -ManifestPath $mockPath
            }

            $mockAnswer.SaveSelection | Should-BeTrue
            $mockAnswer.Guidance | Should-Be 'Project'
            Should-BeCollection -Actual $mockSelection.Agents -Expected @('GitHubCopilot')
            Should-BeCollection -Actual $mockSelection.ExplicitItems -Expected @('review')
            Should-Invoke -CommandName Read-AgentMenuKey -Exactly -Times 18 -Scope It
        }
    }

    Context 'When all other choices were supplied' {
        BeforeAll {
            $mockKeys = [System.Collections.Generic.Queue[System.String]]::new([string[]] @(
                'A', 'Spacebar', 'Spacebar', 'Enter'
            ))
            Mock -CommandName Read-AgentMenuKey -MockWith { $mockKeys.Dequeue() }
        }

        It 'Should review content and preserve supplied guidance and save options' {
            $mockAnswer = InModuleScope -Parameters $mockParameters -ScriptBlock {
                $mockOptions = @{ Agent = 'Codex'; Guidance = 'Print'; SaveSelection = $true }

                Set-StrictMode -Version 1.0
                Read-AgentMenu -Catalog $mockCatalog -Selection $mockSelection -Parameters $mockOptions -ManifestPath $mockPath
            }

            $mockAnswer.SaveSelection | Should-BeTrue
            $mockAnswer.Guidance | Should-Be 'Print'
            Should-BeCollection -Actual $mockSelection.Groups -Expected @('general')
            Should-BeCollection -Actual $mockSelection.Items -Expected @('base', 'review')
            Should-Invoke -CommandName Read-AgentMenuKey -Exactly -Times 4 -Scope It
        }
    }

    Context 'When the user clears search and cancels' {
        BeforeAll {
            $mockKeys = [System.Collections.Generic.Queue[System.String]]::new([string[]] @(
                'Search', 'Escape', 'Escape'
            ))
            Mock -CommandName Read-AgentMenuKey -MockWith { $mockKeys.Dequeue() }
        }

        It 'Should return no installation choices' {
            $mockAnswer = InModuleScope -Parameters $mockParameters -ScriptBlock {
                Set-StrictMode -Version 1.0
                Read-AgentMenu -Catalog $mockCatalog -Selection $mockSelection -Parameters @{} -ManifestPath $mockPath
            }

            $mockAnswer | Should-BeNull
            Should-Invoke -CommandName Read-AgentMenuKey -Exactly -Times 3 -Scope It
        }
    }
}
