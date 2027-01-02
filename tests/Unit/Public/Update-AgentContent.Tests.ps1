[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Update-AgentContent' {
    It 'Should have the expected number of parameter sets' {
        (Get-Command -Name 'Update-AgentContent').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockParameterSetName = '__AllParameterSets'
            MockExpectedParameters = '[[-ManifestPath] <string>] [[-Agent] <string[]>] [[-Scope] <string>] [[-Destination] <string>] [[-Guidance] <string>] [[-Version] <string>] [-Preview] [-Force] [-WhatIf] [-Confirm] [<CommonParameters>]'
        }
    ) {
        $mockParameterSet = (Get-Command -Name 'Update-AgentContent').ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $MockParameterSetName } |
            Select-Object -Property @(
                @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
            )

        $mockParameterSet.ParameterSetName | Should-Be $MockParameterSetName
        $mockParameterSet.ParameterListAsString | Should-Be $MockExpectedParameters
    }

    It 'Should have ConfirmImpact set to Medium' {
        $mockCmdletBinding = (Get-Command -Name 'Update-AgentContent').ScriptBlock.Attributes |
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
        $mockValidateSet = (Get-Command -Name 'Update-AgentContent').Parameters[$MockParameterName].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

        Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
    }

    BeforeAll {
        Mock -CommandName Get-AgentRelease -MockWith {
            [PSCustomObject] @{
                Catalog = [PSCustomObject] @{
                    Items = @(
                        [PSCustomObject] @{
                            Name = 'plan'
                            Groups = @('general')
                            Dependencies = @()
                        }
                    )
                }
            }
        }
        Mock -CommandName Invoke-AgentInstallation
        Mock -CommandName Save-AgentSelection
    }

    Context 'When the selection file is missing' {
        It 'Should stop without downloading content or changing the destination' {
            $null = { Update-AgentContent -ManifestPath "$TestDrive/missing.json" -Force } |
                Should-Throw -AllowNonTerminatingError -FullyQualifiedErrorId 'AgentSelectionNotFound,Update-AgentContent'

            Should-NotInvoke -CommandName Get-AgentRelease
            Should-NotInvoke -CommandName Invoke-AgentInstallation
            Should-NotInvoke -CommandName Save-AgentSelection
        }
    }

    Context 'When the selection includes a group' {
        BeforeAll {
            $mockPath = Join-Path -Path $TestDrive -ChildPath 'selection.json'
            $mockSelection = '{"SchemaVersion":2,"ExplicitItems":[],"Items":["plan"],"Groups":["general"],"Agents":["Codex"],"Exclusions":[]}'
            Set-Content -LiteralPath $mockPath -Value $mockSelection
        }

        It 'Should avoid saving an unchanged group' {
            Update-AgentContent -ManifestPath $mockPath -Version '1.0.0' -Force

            Should-Invoke -CommandName Get-AgentRelease -Exactly -Times 1 -Scope It -ParameterFilter { $Version -eq '1.0.0' }
            Should-Invoke -CommandName Invoke-AgentInstallation -Exactly -Times 1 -Scope It -ParameterFilter {
                $Update -and $Force -and $Selection.Items.Count -eq 1 -and $Selection.Items[0] -eq 'plan'
            }

            Should-NotInvoke -CommandName Save-AgentSelection
        }
    }

    Context 'When a user removes a missing group member' {
        BeforeAll {
            $mockPath = Join-Path -Path $TestDrive -ChildPath 'changed.json'
            $mockSelection = '{"SchemaVersion":2,"ExplicitItems":[],"Items":["plan"],"Groups":["general"],"Agents":["Codex"],"Exclusions":[]}'
            Set-Content -LiteralPath $mockPath -Value $mockSelection

            Mock -CommandName Invoke-AgentInstallation -MockWith {
                $Selection.Items = @()
                $Selection.Exclusions = @('plan')
            }
        }

        It 'Should persist the removal of a missing group member' {
            Update-AgentContent -ManifestPath $mockPath

            Should-Invoke -CommandName Invoke-AgentInstallation -Exactly -Times 1 -Scope It
            Should-Invoke -CommandName Save-AgentSelection -Exactly -Times 1 -Scope It -ParameterFilter {
                -not $Selection.Items.Count -and $Selection.Exclusions[0] -eq 'plan'
            }
        }
    }

    Context 'When the file contains an empty selection' {
        BeforeAll {
            $mockPath = Join-Path -Path $TestDrive -ChildPath 'empty.json'
            $mockSelection = '{"SchemaVersion":2,"ExplicitItems":[],"Items":[],"Groups":[],"Agents":["Codex"],"Exclusions":[]}'
            Set-Content -LiteralPath $mockPath -Value $mockSelection
        }

        It 'Should skip installation without fetching a release' {
            Update-AgentContent -ManifestPath $mockPath -Force -WarningAction SilentlyContinue

            Should-NotInvoke -CommandName Get-AgentRelease
            Should-NotInvoke -CommandName Invoke-AgentInstallation
            Should-NotInvoke -CommandName Save-AgentSelection
        }
    }

    Context 'When group membership changes' {
        BeforeAll {
            $mockPath = Join-Path -Path $TestDrive -ChildPath 'new.json'
            $mockSelection = '{"SchemaVersion":2,"ExplicitItems":[],"Items":["old"],"Groups":["general"],"Agents":["Codex"],"Exclusions":[]}'
            Set-Content -LiteralPath $mockPath -Value $mockSelection
        }

        It 'Should announce departures and install only new members under Force' {
            $mockWarning = Update-AgentContent -ManifestPath $mockPath -Force 3>&1

            $mockWarning.Message | Should-MatchString 'old'
            Should-Invoke -CommandName Invoke-AgentInstallation -Exactly -Times 1 -Scope It -ParameterFilter {
                $NewItem.Count -eq 1 -and $NewItem[0] -eq 'plan' -and 'old' -notin $Selection.Items
            }

            Should-Invoke -CommandName Save-AgentSelection -Exactly -Times 1 -Scope It -ParameterFilter {
                $Selection.Items.Count -eq 1 -and $Selection.Items[0] -eq 'plan'
            }
        }
    }
}
