# Use Viscalyx.Skills

<sup>*Viscalyx.Skills v#.#.#*</sup>

Choose a skill for a task or a group of skills and instructions for your
project. The [catalog](https://github.com/viscalyx/skills/wiki/Catalog) shows
what each item does and which other items it needs.

Use PowerShell 7 on Windows, Linux or macOS, or Windows PowerShell 5.1 on
Windows. Start in the root directory of your project. You need internet
access to get the catalog and files from a published GitHub release.

## Install with the standalone script

Use this option to install content without installing a PowerShell module.
These commands download the latest full release to a new temporary directory,
check the script against the release checksum and start the installer.

```powershell
$release = 'https://github.com/viscalyx/skills/releases/latest/download'
$folder = New-Item -ItemType Directory -Path (Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid()))
$scriptPath = Join-Path $folder.FullName 'bootstrap.ps1'
$sumsPath = Join-Path $folder.FullName 'SHA256SUMS'
Invoke-WebRequest -UseBasicParsing -Uri "$release/bootstrap.ps1" -OutFile $scriptPath
Invoke-WebRequest -UseBasicParsing -Uri "$release/SHA256SUMS" -OutFile $sumsPath
$entry = Get-Content $sumsPath | Where-Object { $_ -match '^[a-f0-9]{64}  bootstrap\.ps1$' }
if (-not $entry -or (Get-FileHash $scriptPath -Algorithm SHA256).Hash -ne ($entry -split ' ')[0])
{
    throw 'The bootstrap script does not match the release checksum.'
}

& $scriptPath -Group general
```

For a preview or an older full release, find the tag on the
[releases page](https://github.com/viscalyx/skills/releases). Change the first
line in the example to use that tag. For example, for a release with the tag
`v1.2.4-preview0001`, use this address.

```powershell
$release = 'https://github.com/viscalyx/skills/releases/download/v1.2.4-preview0001'
```

The script uses the catalog and files from its own release. Download the
script again to use a newer release.

## Install with the module

Use the module to search the catalog, inspect files and update a saved
selection. Install it once from the PowerShell Gallery.

```powershell
Install-Module -Name Viscalyx.Skills -Scope CurrentUser
Find-AgentGroup
Find-AgentSkill -Group powershell
Find-AgentInstruction -Search 'Pester'
Get-AgentContent -Name pester-unit-tests
```

The search commands and `Get-AgentContent` read the catalog. They do not
download the archive. Use **-Preview** for the most recent preview or
**-Version** for a specific published version.

## Choose what to install

For example, to start with the DSC Community group and save your selection
for this project, run this command.

```powershell
Install-AgentContent -Group dsccommunity -Agent Codex -SaveSelection -ManifestPath ./skills.json
```

1. Review the groups. Press Enter to accept a selection or supply names
   separated by commas. Use `-` to clear an optional list.
1. Review the selected items. Add or exclude items and choose your agents.
   The installer includes required items and offers optional recommendations.
1. Choose whether to add guidance to a project or profile `AGENTS.md`, print
   it for manual use or skip it. If the installer cannot identify an existing
   section, it shows the proposed text and leaves your file unchanged.
1. Review the destination paths and any differences. Approve or skip each
   replacement. If you skip a required change, the installer skips the item
   that depends on it.

Use **-Name** for individual items or **-All** for the full catalog. If you
omit the selection, the installer uses your saved preferences or the
`general` group. Use **-Interactive** to start without saved preferences.

To check the effect of an unattended installation, use **-Force** with
**-WhatIf**. Remove **-WhatIf** only when you want to apply the changes.
**-Force** accepts the selection and allows files to be replaced without
the usual prompts.

```powershell
Install-AgentContent -Name grilling -Agent GitHubCopilot -Force -WhatIf
```

See [destinations and updates](https://github.com/viscalyx/skills/wiki/Updates)
to check where files go and reuse your selection.
