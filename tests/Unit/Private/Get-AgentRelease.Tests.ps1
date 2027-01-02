[System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
param ()

Describe 'Get-AgentRelease' {
    BeforeAll {
        $mockSavedUri = InModuleScope -ScriptBlock { $script:ReleaseBaseUri }
        $mockBaseUri = [System.Uri]::new($TestDrive).AbsoluteUri.TrimEnd('/')
        InModuleScope -Parameters @{ MockUri = $mockBaseUri } -ScriptBlock {
            $script:ReleaseBaseUri = $MockUri
        }

        $mockInvalid = InModuleScope -ScriptBlock { $script:localizedData.Get_AgentRelease_Invalid }
        $mockArchiveHash = 'a' * 64
        Mock -CommandName Invoke-RestMethod -MockWith { throw 'Unexpected release lookup' }
    }

    AfterAll {
        InModuleScope -Parameters @{ MockUri = $mockSavedUri } -ScriptBlock {
            $script:ReleaseBaseUri = $MockUri
        }
    }

    Context 'When the requested release is published' {
        BeforeAll {
            foreach ($mockVersion in @('1.2.3', '1.2.4-preview0002'))
            {
                $mockDirectory = Join-Path -Path $TestDrive -ChildPath "download/v$mockVersion"
                $null = [System.IO.Directory]::CreateDirectory($mockDirectory)
                $mockJson = '{"Version":"' + $mockVersion + '","Items":[{"Name":"review"}]}'
                [System.IO.File]::WriteAllText("$mockDirectory/catalog.json", $mockJson)
                $mockHash = Get-FileHash -LiteralPath "$mockDirectory/catalog.json" -Algorithm SHA256
                $mockChecksums = "$($mockHash.Hash)  catalog.json`r`n$mockArchiveHash *skills.zip`r`n"
                [System.IO.File]::WriteAllText("$mockDirectory/SHA256SUMS", $mockChecksums)
            }

            Mock -CommandName Invoke-RestMethod -ParameterFilter {
                $Uri -eq 'https://api.github.com/repos/viscalyx/skills/releases/latest'
            } -MockWith {
                [PSCustomObject] @{ tag_name = 'v1.2.3' }
            }

            Mock -CommandName Invoke-RestMethod -ParameterFilter {
                $Uri -like 'https://api.github.com/repos/viscalyx/skills/releases?per_page=*'
            } -MockWith {
                @(
                    [PSCustomObject] @{
                        tag_name = 'v1.2.4-preview0001'
                        prerelease = $true
                        draft = $false
                        published_at = '2026-01-01'
                    }
                    [PSCustomObject] @{
                        tag_name = 'v1.2.4-preview0002'
                        prerelease = $true
                        draft = $false
                        published_at = '2026-01-02'
                    }
                    [PSCustomObject] @{
                        tag_name = 'v1.2.4'
                        prerelease = $false
                        draft = $false
                        published_at = '2026-01-03'
                    }
                    [PSCustomObject] @{
                        tag_name = 'v1.2.5-preview0001'
                        prerelease = $true
                        draft = $true
                        published_at = '2026-01-04'
                    }
                )
            }
        }

        It 'Should return the latest full release without requesting the archive' {
            $mockResult = InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                Get-AgentRelease
            }

            $mockResult.Tag | Should-Be 'v1.2.3'
            $mockResult.BaseUri | Should-Be "$mockBaseUri/download/v1.2.3"
            $mockResult.Catalog.Items[0].Name | Should-Be 'review'
            $mockResult.Checksums['skills.zip'] | Should-Be $mockArchiveHash
            Should-Invoke -CommandName Invoke-RestMethod -Exactly -Times 1 -Scope It -ParameterFilter {
                $Uri -like '*/latest'
            }
        }

        It 'Should return the latest published preview and exclude drafts and full releases' {
            $mockResult = InModuleScope -ScriptBlock {
                Set-StrictMode -Version 1.0
                Get-AgentRelease -Preview
            }

            $mockResult.Tag | Should-Be 'v1.2.4-preview0002'
            $mockResult.Catalog.Version | Should-Be '1.2.4-preview0002'
            Should-Invoke -CommandName Invoke-RestMethod -Exactly -Times 1 -Scope It
        }

        It 'Should use an explicit version <MockVersion> without looking up the latest release' -ForEach @(
            @{ MockVersion = '1.2.3' }
            @{ MockVersion = 'v1.2.3' }
        ) {
            $mockResult = InModuleScope -Parameters @{ MockVersion = $MockVersion } -ScriptBlock {
                Set-StrictMode -Version 1.0
                Get-AgentRelease -Version $MockVersion
            }

            $mockResult.Tag | Should-Be 'v1.2.3'
            Should-NotInvoke -CommandName Invoke-RestMethod
        }
    }

    Context 'When the selection is invalid' {
        It 'Should reject a preview combined with an explicit version' {
            $mockConflict = InModuleScope -ScriptBlock { $script:localizedData.Get_AgentRelease_Conflict }

            $null = {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Get-AgentRelease -Preview -Version '1.2.3'
                }
            } | Should-Throw -ExceptionMessage $mockConflict -AllowNonTerminatingError

            Should-NotInvoke -CommandName Invoke-RestMethod
        }

        It 'Should reject an arbitrary branch' {
            $mockTag = InModuleScope -ScriptBlock { $script:localizedData.Get_AgentRelease_Tag }

            $null = {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Get-AgentRelease -Version 'main'
                }
            } | Should-Throw -ExceptionMessage ($mockTag -f 'vmain') -AllowNonTerminatingError

            Should-NotInvoke -CommandName Invoke-RestMethod
        }
    }

    Context 'When the release assets fail validation' {
        It 'Should require a checksum for each of the two downloads' {
            $mockDirectory = Join-Path -Path $TestDrive -ChildPath 'download/v2.0.0'
            $null = [System.IO.Directory]::CreateDirectory($mockDirectory)
            [System.IO.File]::WriteAllText("$mockDirectory/SHA256SUMS", "$mockArchiveHash  catalog.json")
            $mockMissing = InModuleScope -ScriptBlock { $script:localizedData.Get_AgentRelease_Checksums }

            $null = {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Get-AgentRelease -Version '2.0.0'
                }
            } | Should-Throw -ExceptionMessage $mockMissing -AllowNonTerminatingError
        }

        It 'Should reject an incorrect checksum before parsing the catalog' {
            $mockDirectory = Join-Path -Path $TestDrive -ChildPath 'download/v2.0.1'
            $null = [System.IO.Directory]::CreateDirectory($mockDirectory)
            $mockChecksums = "$mockArchiveHash  catalog.json`n$mockArchiveHash  skills.zip"
            [System.IO.File]::WriteAllText("$mockDirectory/SHA256SUMS", $mockChecksums)
            [System.IO.File]::WriteAllText("$mockDirectory/catalog.json", 'Untrusted content')

            $null = {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Get-AgentRelease -Version '2.0.1'
                }
            } | Should-Throw -ExceptionMessage ($mockInvalid -f 'catalog.json') -AllowNonTerminatingError
        }

        It 'Should reject a verified catalog for another release' {
            $mockDirectory = Join-Path -Path $TestDrive -ChildPath 'download/v2.0.2'
            $null = [System.IO.Directory]::CreateDirectory($mockDirectory)
            $mockJson = '{"Version":"1.0.0","Items":[{"Name":"review"}]}'
            [System.IO.File]::WriteAllText("$mockDirectory/catalog.json", $mockJson)
            $mockHash = Get-FileHash -LiteralPath "$mockDirectory/catalog.json" -Algorithm SHA256
            $mockChecksums = "$($mockHash.Hash)  catalog.json`n$mockArchiveHash  skills.zip"
            [System.IO.File]::WriteAllText("$mockDirectory/SHA256SUMS", $mockChecksums)

            $null = {
                InModuleScope -ScriptBlock {
                    Set-StrictMode -Version 1.0
                    Get-AgentRelease -Version '2.0.2'
                }
            } | Should-Throw -ExceptionMessage ($mockInvalid -f 'v2.0.2') -AllowNonTerminatingError
        }
    }
}
