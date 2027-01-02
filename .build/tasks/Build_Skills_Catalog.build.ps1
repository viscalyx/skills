<#
    .SYNOPSIS
        Register the task that builds the release catalog and archive.

    .DESCRIPTION
        Combine source/catalog.yaml with the published files and the built
        module version. Generate the catalog for both the installer and wiki.

    .INPUTS
        None.

    .OUTPUTS
        None.

    .EXAMPLE
        ./build.ps1 -Tasks Build_Skills_Catalog

        Build the catalog after the module build has finished.
#>

# Synopsis: Build catalog.json, skills.zip and the wiki catalog for the built module.
task Build_Skills_Catalog {
    . Set-SamplerTaskVariable

    $ErrorActionPreference = 'Stop'
    Import-Module -Name powershell-yaml
    Add-Type -AssemblyName System.IO.Compression.FileSystem

    $metadataPath = Join-Path -Path $SourcePath -ChildPath 'catalog.yaml'
    $metadata = Get-Content -LiteralPath $metadataPath -Encoding UTF8 -Raw |
        ConvertFrom-Yaml -Ordered
    $groups = foreach ($group in $metadata.Groups.GetEnumerator())
    {
        [ordered] @{
            Name = $group.Key
            Description = $group.Value
        }
    }

    $items = [ordered] @{}
    $root = (Get-Item -LiteralPath $BuildRoot).FullName
    foreach ($type in @('Skill', 'Instruction', 'Helper'))
    {
        foreach ($entry in $metadata["${type}s"].GetEnumerator())
        {
            $name = $entry.Key
            $settings = $entry.Value
            if ($name -notmatch '^[a-z0-9][a-z0-9.-]*$' -or $items.Contains($name))
            {
                throw "Invalid or duplicate catalog item '$name'."
            }

            if (-not $settings.Groups.Count)
            {
                throw "Specify at least one group for '$name'."
            }

            foreach ($groupName in $settings.Groups)
            {
                if ($groupName -cnotin $metadata.Groups.Keys)
                {
                    throw "Unknown group '$groupName' for '$name'."
                }
            }

            $dependencies = [System.String[]] @()
            if ($settings['Dependencies'])
            {
                $dependencies += $settings.Dependencies
            }

            switch ($type)
            {
                'Skill'
                {
                    $primaryPath = "$root/skills/$name/SKILL.md"
                    $files = Get-ChildItem -LiteralPath "$root/skills/$name" -File -Recurse |
                        Sort-Object -Property FullName
                }

                'Instruction'
                {
                    $primaryPath = "$root/instructions/$name.instructions.md"
                    $files = Get-Item -LiteralPath $primaryPath
                    $dependencies += $metadata.InstructionDependencies
                }

                'Helper'
                {
                    $files = Get-Item -LiteralPath "$root/scripts/$name"
                }
            }

            $description = $settings['Description']
            if ($type -ne 'Helper')
            {
                $content = Get-Content -LiteralPath $primaryPath -Encoding UTF8 -Raw
                $sections = $content -split '(?m)^---\r?$', 3
                if ($sections.Count -ne 3 -or $sections[0].Trim())
                {
                    throw "Missing YAML front matter in '$primaryPath'."
                }

                $header = ConvertFrom-Yaml -Yaml $sections[1]
                $description = $header['description']
            }

            if ([System.String]::IsNullOrWhiteSpace($description))
            {
                throw "Missing description for '$name'."
            }

            $fileDetails = foreach ($file in $files)
            {
                if ($file.Attributes -band [System.IO.FileAttributes]::ReparsePoint)
                {
                    throw "Cannot publish a symbolic link at '$($file.FullName)'."
                }

                $checksum = Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256
                [ordered] @{
                    Path = $file.FullName.Substring($root.Length + 1).Replace('\', '/')
                    Size = $file.Length
                    SHA256 = $checksum.Hash
                }
            }

            $items[$name] = [ordered] @{
                Name = $name
                Type = $type
                Description = $description.Trim()
                Groups = [System.String[]] $settings.Groups
                Dependencies = $dependencies
                Recommendations = [System.String[]] (@() + $settings['Recommendations'] -ne $null)
                Files = @($fileDetails)
            }
        }
    }

    # Check references before creating release assets.
    foreach ($item in $items.Values)
    {
        foreach ($reference in $item.Dependencies + $item.Recommendations)
        {
            if ($reference -cnotin $items.Keys -or $reference -eq $item.Name)
            {
                throw "Invalid reference '$reference' in '$($item.Name)'."
            }
        }
    }

    $catalog = [ordered] @{
        Version = $ModuleVersion
        Groups = @($groups)
        Items = @($items.Values)
    }

    $archivePath = Join-Path -Path $OutputDirectory -ChildPath 'skills.zip'
    $stream = [System.IO.File]::Create($archivePath)
    try
    {
        $archive = [System.IO.Compression.ZipArchive]::new($stream, [System.IO.Compression.ZipArchiveMode]::Create)
        try
        {
            foreach ($item in $catalog.Items)
            {
                foreach ($file in $item.Files)
                {
                    $sourceFile = Join-Path -Path $root -ChildPath $file.Path
                    $null = [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $sourceFile, $file.Path)
                }
            }
        }
        finally
        {
            $archive.Dispose()
        }
    }
    finally
    {
        $stream.Dispose()
    }

    $catalogPath = Join-Path -Path $OutputDirectory -ChildPath 'catalog.json'
    $catalogJson = ConvertTo-Json -InputObject $catalog -Depth 8
    [System.IO.File]::WriteAllText($catalogPath, $catalogJson)

    $wiki = @(
        '---'
        'Category: General'
        '---'
        ''
        '# Catalog'
        ''
        'Choose a group or individual items. The installer includes required items'
        'automatically. You can also select the recommended items.'
        ''
        'This catalog lists the items in _Viscalyx.Skills_ version `{0}`.' -f $catalog.Version
        ''
        '<!-- markdownlint-disable MD013 -->'
        ''
        '## Groups'
        ''
        '| Group | Purpose |'
        '| --- | --- |'
        foreach ($group in $catalog.Groups)
        {
            '| `{0}` | {1} |' -f $group.Name, $group.Description
        }

        foreach ($type in @('Skill', 'Instruction', 'Helper'))
        {
            ''
            "## ${type}s"
            ''
            '| Name | Purpose | Groups | Required | Recommended |'
            '| --- | --- | --- | --- | --- |'
            foreach ($item in $catalog.Items)
            {
                if ($item.Type -ne $type)
                {
                    continue
                }

                $summary = $metadata["${type}s"][$item.Name]['Summary']
                if (-not $summary)
                {
                    $summary = $item.Description
                }

                $summary = ($summary -replace '\s+', ' ').Replace('|', '\|')
                $row = @(
                    '`{0}`' -f $item.Name
                    $summary
                    $item.Groups -join ', '
                    $item.Dependencies -join ', '
                    $item.Recommendations -join ', '
                )
                '| {0} |' -f ($row -join ' | ')
            }
        }

        ''
        '<!-- markdownlint-enable MD013 -->'
    )

    $wikiPath = Join-Path -Path $OutputDirectory -ChildPath 'WikiContent'
    $null = [System.IO.Directory]::CreateDirectory($wikiPath)
    [System.IO.File]::WriteAllLines("$wikiPath/Catalog.md", [System.String[]] $wiki)
}
