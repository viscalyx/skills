[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Find-AgentGroup' {
    Context 'When the project is a DSC module' {
        It 'Should list the DSC resource authoring skill in the community group' {
            $result = Find-AgentGroup -Name dsccommunity -Version $releaseVersion

            $result.Members | Should-ContainCollection -Expected @('create-dsc-resource')
        }
    }
}
