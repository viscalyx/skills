[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Install-AgentContent' {
    It 'Should have the expected number of parameter sets' {
        (Get-Command -Name 'Install-AgentContent').ParameterSets.Count | Should-Be 2
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockParameterSetName = 'Selected'
            MockExpectedParameters = '[-Name <string[]>] [-Group <string[]>] [-Exclude <string[]>] [-Agent <string[]>] [-Scope <string>] [-Destination <string>] [-ManifestPath <string>] [-SaveSelection] [-Interactive] [-IncludeRecommendations] [-Guidance <string>] [-Version <string>] [-Preview] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
        @{
            MockParameterSetName = 'All'
            MockExpectedParameters = '-All [-Exclude <string[]>] [-Agent <string[]>] [-Scope <string>] [-Destination <string>] [-ManifestPath <string>] [-SaveSelection] [-Interactive] [-IncludeRecommendations] [-Guidance <string>] [-Version <string>] [-Preview] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
    ) {
        $mockParameterSet = (Get-Command -Name 'Install-AgentContent').ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $MockParameterSetName } |
            Select-Object -Property @(
                @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
            )

        $mockParameterSet.ParameterSetName | Should-Be $MockParameterSetName
        $mockParameterSet.ParameterListAsString | Should-Be $MockExpectedParameters
    }

    It 'Should have ConfirmImpact set to Medium' {
        $mockCmdletBinding = (Get-Command -Name 'Install-AgentContent').ScriptBlock.Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.CmdletBindingAttribute] }

        $mockCmdletBinding.ConfirmImpact | Should-Be 'Medium'
    }

    It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
        @{
            MockParameterName = 'Scope'
            MockExpectedValues = @('Project', 'CurrentUser')
        }
        @{
            MockParameterName = 'Agent'
            MockExpectedValues = @('Codex', 'GitHubCopilot', 'ClaudeCode')
        }
        @{
            MockParameterName = 'Guidance'
            MockExpectedValues = @('Project', 'CurrentUser', 'Print', 'Skip')
        }
    ) {
        $mockValidateSet = (Get-Command -Name 'Install-AgentContent').Parameters[$MockParameterName].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

        Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
    }

    It 'Should use Selected as the default parameter set' {
        (Get-Command -Name 'Install-AgentContent').DefaultParameterSet | Should-Be 'Selected'
    }

    BeforeAll {
        Mock -CommandName Get-AgentRelease -MockWith {
            [PSCustomObject] @{
                Catalog = [PSCustomObject] @{
                    Groups = @([PSCustomObject] @{ Name = 'general' })
                    Items = @(
                        [PSCustomObject] @{
                            Name = 'review'
                            Groups = @('general')
                            Dependencies = @()
                            Recommendations = @('edit')
                        }
                        [PSCustomObject] @{
                            Name = 'plan'
                            Groups = @('general')
                            Dependencies = @()
                            Recommendations = @()
                        }
                        [PSCustomObject] @{
                            Name = 'edit'
                            Groups = @()
                            Dependencies = @()
                            Recommendations = @()
                        }
                    )
                }
            }
        }

        Mock -CommandName Invoke-AgentInstallation
        Mock -CommandName Save-AgentSelection
        Mock -CommandName Import-AgentSelection -MockWith {
            [PSCustomObject] @{
                Items = @('review')
                Groups = @('general')
                Agents = @('ClaudeCode')
                Exclusions = @('review')
            }
        }
    }

    Context 'When the selection file does not exist' {
        It 'Should use general and Codex without saving preferences by default' {
            Install-AgentContent -ManifestPath "$TestDrive/absent.json" -Force

            Should-Invoke -CommandName Invoke-AgentInstallation -Exactly -Times 1 -Scope It -ParameterFilter {
                $Selection.Agents[0] -eq 'Codex' -and $Selection.Items.Count -eq 2 -and
                    'review' -in $Selection.Items -and 'plan' -in $Selection.Items
            }

            Should-NotInvoke -CommandName Save-AgentSelection
        }
    }

    Context 'When a saved selection is available' {
        BeforeAll {
            $mockPath = Join-Path -Path $TestDrive -ChildPath 'saved.json'
            Set-Content -LiteralPath $mockPath -Value '{}'
        }

        It 'Should expand saved groups and apply exclusions' {
            Install-AgentContent -ManifestPath $mockPath -Force

            Should-Invoke -CommandName Import-AgentSelection -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Invoke-AgentInstallation -Exactly -Times 1 -Scope It -ParameterFilter {
                $Selection.Agents[0] -eq 'ClaudeCode' -and $Selection.Items.Count -eq 1 -and $Selection.Items[0] -eq 'plan'
            }
        }

        It 'Should prioritize an explicit selection and save requested recommendations' {
            Install-AgentContent -ManifestPath $mockPath -Name review -IncludeRecommendations -SaveSelection -Force

            Should-NotInvoke -CommandName Import-AgentSelection
            Should-Invoke -CommandName Invoke-AgentInstallation -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Save-AgentSelection -Exactly -Times 1 -Scope It -ParameterFilter {
                $Selection.SchemaVersion -eq 1 -and $Selection.Items.Count -eq 2 -and
                    'review' -in $Selection.Items -and 'edit' -in $Selection.Items
            }
        }

        It 'Should bypass saved preferences for a fresh selection' {
            Install-AgentContent -ManifestPath $mockPath -Interactive -Force

            Should-NotInvoke -CommandName Import-AgentSelection
            Should-Invoke -CommandName Invoke-AgentInstallation -Exactly -Times 1 -Scope It -ParameterFilter {
                $Selection.Groups[0] -eq 'general' -and $Selection.Items.Count -eq 2
            }
        }
    }

    Context 'When a group is unknown' {
        It 'Should stop before installation' {
            $null = { Install-AgentContent -Group missing -Force } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'AgentGroupNotFound,Install-AgentContent'

            Should-NotInvoke -CommandName Invoke-AgentInstallation
        }
    }

    Context 'When the selection includes every item except an exclusion' {
        It 'Should omit the excluded name from the selected items' {
            Install-AgentContent -All -Exclude plan -Force

            Should-Invoke -CommandName Invoke-AgentInstallation -Exactly -Times 1 -Scope It -ParameterFilter {
                $Selection.Items.Count -eq 2 -and 'plan' -notin $Selection.Items -and 'plan' -in $Selection.Exclusions
            }
        }
    }

    Context 'When the user reviews an explicit selection' {
        BeforeAll {
            Mock -CommandName Read-Host -MockWith { '' }
            Mock -CommandName Add-AgentGuidance
        }

        It 'Should offer changes and recommendations and forward the guidance request' {
            Install-AgentContent -Name review -Guidance Print -SaveSelection:$false -WhatIf

            Should-Invoke -CommandName Read-Host -Exactly -Times 5 -Scope It
            Should-Invoke -CommandName Invoke-AgentInstallation -Exactly -Times 1 -Scope It -ParameterFilter {
                $Selection.Items.Count -eq 1 -and $Selection.Items[0] -eq 'review'
            }

            Should-Invoke -CommandName Add-AgentGuidance -Exactly -Times 1 -Scope It -ParameterFilter { $Scope -eq 'Print' }
            Should-NotInvoke -CommandName Save-AgentSelection
        }
    }

    Context 'When the user excludes every selected item' {
        It 'Should skip installation' {
            Install-AgentContent -Name review -Exclude review -Force -WarningAction SilentlyContinue

            Should-NotInvoke -CommandName Invoke-AgentInstallation
            Should-NotInvoke -CommandName Save-AgentSelection
        }
    }

    Context 'When the user accepts saving a selection and requests printed guidance' {
        BeforeAll {
            Mock -CommandName Read-AgentChoice -MockWith {
                if ($Default)
                {
                    return $Default
                }
            }
            Mock -CommandName Read-AgentChoice -ParameterFilter { $Single } -MockWith {
                if ('&Yes' -in $Choices)
                {
                    return 'Yes'
                }

                return 'Print'
            }

            Mock -CommandName Add-AgentGuidance
        }

        It 'Should use the menu answers to save the selection and print the guidance' {
            Install-AgentContent -Name plan -ManifestPath "$TestDrive/preferences.json"

            Should-Invoke -CommandName Read-AgentChoice -Exactly -Times 4 -Scope It -ParameterFilter { -not $Single }
            Should-Invoke -CommandName Read-AgentChoice -Exactly -Times 2 -Scope It -ParameterFilter { $Single }
            Should-Invoke -CommandName Invoke-AgentInstallation -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Add-AgentGuidance -Exactly -Times 1 -Scope It -ParameterFilter { $Scope -eq 'Print' }
            Should-Invoke -CommandName Save-AgentSelection -Exactly -Times 1 -Scope It -ParameterFilter {
                $Selection.Items.Count -eq 1 -and $Selection.Items[0] -eq 'plan'
            }
        }
    }
}
