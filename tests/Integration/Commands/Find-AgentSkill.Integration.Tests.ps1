[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Find-AgentSkill' {
    Context 'When the archive is unavailable' {
        It 'Should search the catalog without retrieving the archive' {
            Remove-Item -LiteralPath "$releasePath/skills.zip" -Force
            $names = (Find-AgentSkill -Name 'pester*' -Version $releaseVersion).Name

            $names | Should-ContainCollection -Expected @('pester-tests', 'pester-unit-tests', 'pester-integration-tests')
        }
    }
}
