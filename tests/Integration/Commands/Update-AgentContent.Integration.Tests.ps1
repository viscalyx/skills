[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Update-AgentContent' {
    Context 'When a saved group has more members than the selected names' {
        It 'Should add new group members and skip a missing previous selection under Force' {
            $path = "$TestDrive/app/.agents/skills/grilling/SKILL.md"
            $manifest = "$TestDrive/saved.json"
            $null = New-Item -ItemType File -Path $path -Value 'old' -Force
            $selection = @{
                SchemaVersion = 2
                ExplicitItems = @()
                Groups = @('general')
                Items = @('grilling', 'code-review')
                Exclusions = @()
                Agents = @('Codex')
            }

            $selection | ConvertTo-Json | Set-Content -LiteralPath $manifest
            $members = @((Find-AgentSkill -Group general -Version $releaseVersion).Name)
            $parameters = @{
                Version = $releaseVersion
                ManifestPath = $manifest
                Destination = "$TestDrive/app"
                Force = $true
                ErrorAction = 'Stop'
            }

            Update-AgentContent @parameters -WarningVariable missingWarnings
            $missingWarnings.Count | Should-Be 1
            $saved = Get-Content -LiteralPath $manifest -Raw | ConvertFrom-Json
            Should-BeCollection -Actual $saved.Items -Expected $members -IgnoreOrder
            (Get-FileHash -LiteralPath $path).Hash | Should-Be (Get-FileHash -LiteralPath 'skills/grilling/SKILL.md').Hash
            Test-Path -LiteralPath "$TestDrive/app/.agents/skills/tdd/SKILL.md" | Should-BeTrue
            Test-Path -LiteralPath "$TestDrive/app/.agents/skills/code-review" | Should-BeFalse
        }
    }
}
