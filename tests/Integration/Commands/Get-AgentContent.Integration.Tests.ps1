[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-AgentContent' {
    Context 'When a skill has supporting files' {
        It 'Should return the checksum and size of the original file' {
            $relative = 'skills/pester-unit-tests/scripts/Measure-PesterCallCount.ps1'
            $result = Get-AgentContent -Name pester-unit-tests -Version $releaseVersion |
                Where-Object -Property Path -EQ $relative

            $result.SHA256 | Should-Be (Get-FileHash -LiteralPath $relative).Hash
            $result.Size | Should-Be (Get-Item -LiteralPath $relative).Length
        }
    }
}
