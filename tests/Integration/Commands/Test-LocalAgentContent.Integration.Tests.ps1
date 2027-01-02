[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Test-LocalAgentContent' {
    Context 'When the pipeline contains an absent file and an existing file' {
        It 'Should return a single negative result' {
            $null = New-Item -ItemType File -Path "$TestDrive/present"
            $results = @("$TestDrive/absent", "$TestDrive/present" | Test-LocalAgentContent)

            $results.Count | Should-Be 1
            $results[0] | Should-BeFalse
        }
    }
}
