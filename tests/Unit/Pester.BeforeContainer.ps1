<#
    .SYNOPSIS
        Load the module and set Pester defaults for each unit test file.

    .DESCRIPTION
        Use the module built by Sampler and isolate the Pester defaults for each file.

    .EXAMPLE
        Invoke-Pester -Path tests/Unit

    .INPUTS
        None.

    .OUTPUTS
        None.
#>

BeforeAll {
    $script:moduleName = 'Viscalyx.Skills'
    Import-Module -Name $script:moduleName -Force -ErrorAction Stop
    $PSDefaultParameterValues = $PSDefaultParameterValues.Clone()
    foreach ($command in @('Mock', 'Should-Invoke', 'Should-NotInvoke', 'InModuleScope'))
    {
        $PSDefaultParameterValues["${command}:ModuleName"] = $script:moduleName
    }
}
