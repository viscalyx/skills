[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Find-AgentInstruction' {
    Context 'When a project uses PowerShell' {
        It 'Should find the PowerShell rules by name' {
            $result = Find-AgentInstruction -Name '*-powershell' -Version $releaseVersion

            $result.Name | Should-Be 'dsc-community-style-guidelines-powershell'
            $result.Type | Should-Be 'Instruction'
        }
    }
}
