[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Get-AgentArchive' {
    BeforeAll {
        Add-Type -AssemblyName System.IO.Compression -ErrorAction 'Stop'
        Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction 'Stop'
        $mockBaseUri = [System.Uri]::new($TestDrive).AbsoluteUri.TrimEnd('/')
        $mockSource = Join-Path -Path $TestDrive -ChildPath 'SKILL.md'
        $mockArchive = Join-Path -Path $TestDrive -ChildPath 'skills.zip'
        [System.IO.File]::WriteAllText($mockSource, 'example')
        $mockPackage = [System.IO.Compression.ZipFile]::Open($mockArchive, [System.IO.Compression.ZipArchiveMode]::Create)
        try
        {
            $null = [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
                $mockPackage, $mockSource, 'skills/example/SKILL.md'
            )
            $null = [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
                $mockPackage, $mockSource, 'skills/unlisted/SKILL.md'
            )
        }
        finally
        {
            $mockPackage.Dispose()
        }

        $mockArchiveHash = Get-FileHash -LiteralPath $mockArchive -Algorithm SHA256
        $mockFileHash = Get-FileHash -LiteralPath $mockSource -Algorithm SHA256
        $mockInvalid = InModuleScope -ScriptBlock { $script:localizedData.Get_AgentRelease_Invalid }
    }

    Context 'When the archive matches the catalog' {
        It 'Should return a directory with verified files and omit unlisted entries' {
            $mockFile = @{
                Path = 'skills/example/SKILL.md'
                Size = 7
                SHA256 = $mockFileHash.Hash
            }
            $mockRelease = @{
                BaseUri = $mockBaseUri
                Checksums = @{ 'skills.zip' = $mockArchiveHash.Hash }
                Catalog = @{ Items = @(@{ Files = @($mockFile) }) }
            }

            $mockDirectory = InModuleScope -Parameters @{ MockRelease = $mockRelease } -ScriptBlock {
                Set-StrictMode -Version 1.0
                Get-AgentArchive -Release $MockRelease
            }

            try
            {
                [System.IO.File]::ReadAllText("$mockDirectory/skills/example/SKILL.md") | Should-Be 'example'
                Test-Path -LiteralPath "$mockDirectory/skills/unlisted/SKILL.md" | Should-BeFalse
            }
            finally
            {
                Remove-Item -LiteralPath $mockDirectory -Recurse -Force
            }
        }
    }

    Context 'When the archive fails verification' {
        It 'Should reject an incorrect archive checksum before extraction' {
            $mockRelease = @{
                BaseUri = $mockBaseUri
                Checksums = @{ 'skills.zip' = '0' * 64 }
                Catalog = @{ Items = @() }
            }

            $null = {
                InModuleScope -Parameters @{ MockRelease = $mockRelease } -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Get-AgentArchive -Release $MockRelease
                }
            } | Should-Throw -ExceptionType ([System.IO.InvalidDataException]) -AllowNonTerminatingError
        }

        It 'Should reject <MockProblem>' -ForEach @(
            @{
                MockProblem = 'a path outside the allowed folders'
                MockPath = 'other/file.md'
                MockSize = 7
                MockCorrupt = $false
            }
            @{
                MockProblem = 'a parent directory component'
                MockPath = 'skills/../file.md'
                MockSize = 7
                MockCorrupt = $false
            }
            @{
                MockProblem = 'a missing archive entry'
                MockPath = 'skills/example/missing.md'
                MockSize = 7
                MockCorrupt = $false
            }
            @{
                MockProblem = 'a file with a different size'
                MockPath = 'skills/example/SKILL.md'
                MockSize = 8
                MockCorrupt = $false
            }
            @{
                MockProblem = 'a changed file of the same size'
                MockPath = 'skills/example/SKILL.md'
                MockSize = 7
                MockCorrupt = $true
            }
        ) {
            $mockFile = @{
                Path = $MockPath
                Size = $MockSize
                SHA256 = $mockFileHash.Hash
            }

            if ($MockCorrupt)
            {
                $mockFile.SHA256 = '0' * 64
            }
            $mockRelease = @{
                BaseUri = $mockBaseUri
                Checksums = @{ 'skills.zip' = $mockArchiveHash.Hash }
                Catalog = @{ Items = @(@{ Files = @($mockFile) }) }
            }

            $null = {
                InModuleScope -Parameters @{ MockRelease = $mockRelease } -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Get-AgentArchive -Release $MockRelease
                }
            } | Should-Throw -ExceptionMessage ($mockInvalid -f $MockPath) -AllowNonTerminatingError
        }
    }
}
