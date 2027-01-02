[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'Suppressing this rule because Script Analyzer does not understand Pester syntax.')]
param ()

Describe 'bootstrap.ps1' -Tag 'BootstrapScript' {
    Context 'When running the standalone script' {
        It 'Should use the matching release and leave the installed module unloaded' {
            $scriptPath = "$TestDrive/bootstrap.ps1"
            $bootstrap = Get-Content -LiteralPath "$output/bootstrap.ps1" -Raw -Encoding UTF8
            $bootstrap.Replace('https://github.com/viscalyx/skills/releases', $releaseUri) |
                Set-Content -LiteralPath $scriptPath -Encoding UTF8

            Remove-Module -ModuleInfo $module
            $module = $null
            & $scriptPath -Name grilling -Destination "$TestDrive/project" -Force -ErrorAction Stop

            Get-Module -Name Viscalyx.Skills | Should-BeNull
            $installed = "$TestDrive/project/.agents/skills/grilling/SKILL.md"
            (Get-FileHash -LiteralPath $installed).Hash | Should-Be (Get-FileHash -LiteralPath 'skills/grilling/SKILL.md').Hash
        }
    }
}
