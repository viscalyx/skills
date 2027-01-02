[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'Get-LocalAgentContent' {
    Context 'When several agents have files in a project' {
        It 'Should return only files for the requested agent' {
            $null = New-Item -ItemType File -Path "$TestDrive/.claude/skills/demo/SKILL.md" -Force
            $null = New-Item -ItemType File -Path "$TestDrive/.agents/skills/other/SKILL.md" -Force
            $result = Get-LocalAgentContent -Destination $TestDrive -Agent ClaudeCode

            $result.Name | Should-Be 'demo'
            $result.Type | Should-Be 'Skill'
        }
    }
}
