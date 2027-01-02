[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Test-LocalAgentContent' {
    It 'Should have one parameter set' {
        (Get-Command -Name 'Test-LocalAgentContent').ParameterSets.Count | Should-Be 1
    }

    It 'Should have the correct parameters in parameter set <MockParameterSetName>' -ForEach @(
        @{
            MockCommandName = 'Test-LocalAgentContent'
            MockParameterSetName = '__AllParameterSets'
            MockExpectedParameters = '[-Path] <string[]> [<CommonParameters>]'
        }
    ) {
        $mockParameterSet = (Get-Command -Name $MockCommandName).ParameterSets |
            Where-Object -FilterScript { $_.Name -eq $MockParameterSetName } |
            Select-Object -Property @(
                @{ Name = 'ParameterSetName'; Expression = { $_.Name } },
                @{ Name = 'ParameterListAsString'; Expression = { $_.ToString() } }
            )

        $mockParameterSet.ParameterSetName | Should-Be $MockParameterSetName
        $mockParameterSet.ParameterListAsString | Should-Be $MockExpectedParameters
    }

    It 'Should declare the expected output types' {
        $mockOutputTypes = @((Get-Command -Name 'Test-LocalAgentContent').OutputType.Name)

        Should-BeCollection -Actual $mockOutputTypes -Expected @('System.Boolean') -IgnoreOrder
    }

    It 'Should require a path' {
        $mockParameterInfo = (Get-Command -Name 'Test-LocalAgentContent').Parameters['Path']
        $mockParameterInfo.Attributes.Mandatory | Should-BeTrue
    }

    It 'Should accept pipeline input by value for Path' {
        $mockParameterSet = (Get-Command -Name 'Test-LocalAgentContent').ParameterSets[0]
        $mockPipelineParameters = @(
            $mockParameterSet.Parameters |
                Where-Object -FilterScript { $_.ValueFromPipeline } |
                Select-Object -ExpandProperty Name
        )

        Should-BeCollection -Actual $mockPipelineParameters -Expected @('Path')
    }

    Context 'When checking local files' {
        BeforeAll {
            $mockFirst = Join-Path -Path $TestDrive -ChildPath '[first].md'
            $mockSecond = Join-Path -Path $TestDrive -ChildPath 'second.txt'
            [System.IO.File]::WriteAllText($mockFirst, 'first')
            [System.IO.File]::WriteAllText($mockSecond, 'second')
        }

        It 'Should return true for existing files with literal names' {
            Test-LocalAgentContent -Path $mockFirst, $mockSecond | Should-BeTrue
        }

        It 'Should accept objects with a Path property and emit one Boolean' {
            $mockInputs = @(
                [PSCustomObject] @{ Path = $mockFirst }
                [PSCustomObject] @{ Path = $mockSecond }
            )

            $mockResult = @($mockInputs | Test-LocalAgentContent)

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeTrue
        }

        It 'Should retain a missing file result across the entire pipeline' {
            $mockResult = @($mockFirst, "$TestDrive/missing.txt", $mockSecond | Test-LocalAgentContent)

            $mockResult.Count | Should-Be 1
            $mockResult[0] | Should-BeFalse
        }

        It 'Should reject a directory' {
            Test-LocalAgentContent -Path $TestDrive | Should-BeFalse
        }

        It 'Should return false for an empty pipeline' {
            $mockResult = @() | Test-LocalAgentContent

            $mockResult | Should-BeFalse
        }
    }

    Context 'When the file system reports an error' {
        BeforeAll {
            Mock -CommandName Test-Path -MockWith { throw 'File not accessible' } -ParameterFilter {
                $LiteralPath -eq 'blocked'
            }
            Mock -CommandName Test-Path -MockWith { $true } -ParameterFilter { $LiteralPath -eq 'available' }
        }

        It 'Should report the error, check the remaining paths and return false' {
            $mockResult = @(Test-LocalAgentContent -Path blocked, available -ErrorAction Continue 2>&1)

            $mockResult.Count | Should-Be 2
            Should-HaveType -Actual $mockResult[0] -Expected ([System.Management.Automation.ErrorRecord])
            $mockResult[0].Exception.Message | Should-Be 'File not accessible'
            $mockResult[1] | Should-BeFalse
            Should-Invoke -CommandName Test-Path -Exactly -Times 2 -Scope It
        }
    }
}
