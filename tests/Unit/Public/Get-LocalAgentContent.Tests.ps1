[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Get-LocalAgentContent' {
    It 'Should have one parameter set' {
        (Get-Command -Name 'Get-LocalAgentContent').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName = 'Get-LocalAgentContent'
            MockParameterSetName = '__AllParameterSets'
            MockExpectedParameters = '[[-Agent] <string>] [[-Scope] <string>] [[-Destination] <string>] [<CommonParameters>]'
        }
    ) {
        $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $MockParameterSetName } |
            Select-Object -Property @(
                @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
            )

        $mockParameterSet.ParameterSetName | Should-Be $MockParameterSetName
        $mockParameterSet.ParameterListAsString | Should-Be $MockExpectedParameters
    }

    It 'Should declare the expected output types' {
        $mockOutputTypes = @((Get-Command -Name 'Get-LocalAgentContent').OutputType.Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Management.Automation.PSObject') -IgnoreOrder
    }

    It 'Should declare the expected ValidateSet values for <MockParameterName>' -ForEach @(
        @{
            MockParameterName = 'Agent'
            MockExpectedValues = @('Codex', 'ClaudeCode', 'GitHubCopilot')
        }
        @{
            MockParameterName = 'Scope'
            MockExpectedValues = @('Project', 'CurrentUser')
        }
    ) {
        $mockValidateSet = (Get-Command -Name 'Get-LocalAgentContent').Parameters[$MockParameterName].Attributes |
            Where-Object -FilterScript { $_ -is [System.Management.Automation.ValidateSetAttribute] }

        Should-BeCollection -Actual $mockValidateSet.ValidValues -Expected $MockExpectedValues -IgnoreOrder
    }

    Context 'When a project includes skills, instructions and scripts' {
        BeforeAll {
            Mock -CommandName Get-AgentRelease
            $mockRoot = Join-Path -Path $TestDrive -ChildPath 'project'
            $mockPaths = @(
                '.agents/skills/review/SKILL.md'
                '.agents/skills/review/examples/input.txt'
                '.github/instructions/style.instructions.md'
                '.github/instructions/README.md'
                '.github/scripts/Get-ApplicableInstruction.ps1'
                '.github/scripts/build.ps1'
            )

            foreach ($mockPath in $mockPaths)
            {
                $null = New-Item -Path "$mockRoot/$mockPath" -ItemType File -Value 'abc' -Force
            }
        }

        It 'Should identify supporting files by their skill folder and exclude unrelated files' {
            $mockResult = @(Get-LocalAgentContent -Destination $mockRoot)

            $mockResult.Count | Should-Be 4
            $mockSkills = @($mockResult | Where-Object -FilterScript { $_.Type -eq 'Skill' })
            $mockSkills.Count | Should-Be 2
            $mockSkills | Should-All -FilterScript { $_.Name -eq 'review' }
            $mockExample = Get-Item -LiteralPath "$mockRoot/.agents/skills/review/examples/input.txt"
            $mockSkills | Should-Any -FilterScript { $_.Path -eq $mockExample.FullName }
            $mockSkills | Should-All -FilterScript { $_.Size -eq $mockExample.Length }
            ($mockResult | Where-Object -FilterScript { $_.Type -eq 'Instruction' }).Name | Should-Be 'style'
            ($mockResult | Where-Object -FilterScript { $_.Type -eq 'Helper' }).Name | Should-Be 'Get-ApplicableInstruction.ps1'
            Should-NotInvoke -CommandName Get-AgentRelease
        }

        It 'Should return no files for an agent without local content' {
            $mockResult = @(Get-LocalAgentContent -Agent ClaudeCode -Destination $mockRoot)

            $mockResult.Count | Should-Be 0
            Should-NotInvoke -CommandName Get-AgentRelease
        }
    }

    Context 'When a directory cannot be read' {
        BeforeAll {
            Mock -CommandName Test-Path -MockWith { throw 'Directory not accessible' }
        }

        It 'Should report the failure instead of returning an empty listing' {
            $null = { Get-LocalAgentContent -Destination $TestDrive } |
                Should-Throw -ExceptionMessage 'Directory not accessible' -AllowNonTerminatingError

            Should-Invoke -CommandName Test-Path -Exactly -Times 1 -Scope It
        }
    }
}
