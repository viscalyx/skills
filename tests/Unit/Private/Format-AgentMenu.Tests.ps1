[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Format-AgentMenu' {
    BeforeAll {
        $mockMenu = @{
            Labels = @{
                Content = 'Select content'
                Counts = '{0} skills | {1} instructions | {2} helpers'
                Required = '{0} required'
                Step = 'Step {0} of {1}'
                Install = 'Enter Install'
                Details = 'PgUp/PgDn Info'
                NumberInstall = 'Number to select'
            }
            Steps = @('Content')
            Index = 0
            Cursor = 19
            Offset = 0
            Path = @()
            Message = ''
            Resolved = @{ Included = @(); RequiredBy = @{} }
        }
        $mockRows = @(foreach ($mockIndex in 1..20)
        {
            [PSCustomObject] @{
                Section = 'Skills'
                Marker = '[x]'
                Title = "skill-$mockIndex"
                Details = @('Long description ' * 30)
                Expandable = $true
            }
        })
    }

    Context 'When a terminal has limited space' {
        It 'Should scroll to the current item, wrap details and retain the footer' {
            $mockParameters = @{ MockMenu = $mockMenu; MockRows = $mockRows }
            $mockFrame = InModuleScope -Parameters $mockParameters -ScriptBlock {
                Set-StrictMode -Version 1.0
                Format-AgentMenu -Menu $mockMenu -Rows $mockRows -Width 60 -Height 18
            }

            $mockFrame.Count | Should-Be 18
            $mockFrame | Should-ContainCollection '> [x] skill-20 >'
            $mockFrame[-1] | Should-MatchString 'Enter Install'
            $mockFrame[-1] | Should-MatchString 'PgUp/PgDn'
            $mockFrame | Should-All { $_.Length -le 60 }
        }

        It 'Should mark the highlight with inverse video on color terminals' {
            $mockParameters = @{ MockMenu = $mockMenu; MockRows = $mockRows }
            $mockFrame = InModuleScope -Parameters $mockParameters -ScriptBlock {
                Set-StrictMode -Version 1.0
                Format-AgentMenu -Menu $mockMenu -Rows $mockRows -Width 80 -Height 25 -Color
            }

            ($mockFrame -join ' ') | Should-MatchString '\[7m> \[x\] skill-20'
        }
    }

    Context 'When keyboard navigation is unavailable' {
        It 'Should number all options and include the full description' {
            $mockParameters = @{ MockMenu = $mockMenu; MockRows = $mockRows }
            $mockFrame = InModuleScope -Parameters $mockParameters -ScriptBlock {
                Set-StrictMode -Version 1.0
                Format-AgentMenu -Menu $mockMenu -Rows $mockRows -Width 70
            }

            $mockFrame | Should-ContainCollection '> 20. [x] skill-20 >'
            $mockFrame | Should-ContainCollection 'Number to select'
        }
    }
}
