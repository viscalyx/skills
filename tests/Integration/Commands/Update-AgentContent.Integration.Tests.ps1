[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Update-AgentContent' {
    Context 'When a saved group has more members than the selected names' {
        It 'Should update only existing selections and warn about a missing one under Force' {
            $path = "$TestDrive/app/.agents/skills/grilling/SKILL.md"
            $manifest = "$TestDrive/saved.json"
            $null = New-Item -ItemType File -Path $path -Value 'old' -Force
            $selection = @{
                SchemaVersion = 1
                Groups = @('general')
                Items = @('grilling', 'code-review')
                Exclusions = @()
                Agents = @('Codex')
            }

            $selection | ConvertTo-Json | Set-Content -LiteralPath $manifest
            $original = (Get-FileHash -LiteralPath $manifest).Hash
            $parameters = @{
                Version = $releaseVersion
                ManifestPath = $manifest
                Destination = "$TestDrive/app"
                Force = $true
                ErrorAction = 'Stop'
            }

            Update-AgentContent @parameters -WarningVariable missingWarnings
            $missingWarnings.Count | Should-Be 1
            (Get-FileHash -LiteralPath $manifest).Hash | Should-Be $original
            (Get-FileHash -LiteralPath $path).Hash | Should-Be (Get-FileHash -LiteralPath 'skills/grilling/SKILL.md').Hash
            (Get-ChildItem -LiteralPath "$TestDrive/app/.agents/skills").Name | Should-Be 'grilling'
        }
    }
}
