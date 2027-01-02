# Use Viscalyx.Skills

<sup>*Viscalyx.Skills v#.#.#*</sup>

## Install skills in one command

Open _PowerShell_ in your project folder. Use _PowerShell_ 7 on Windows,
Linux or macOS, or _Windows PowerShell_ 5.1 on Windows.

### Latest stable release

Run this command to choose skills and instructions for your project.
Until the first stable release is available, use the
[preview command](#specific-release-or-preview) below.

<!-- markdownlint-disable MD013 -->

```powershell
& ([ScriptBlock]::Create((iwr 'https://get.viscalyx.org/skills')))
```

To install skills in your user profile, add **-Scope CurrentUser**.

```powershell
& ([ScriptBlock]::Create((iwr 'https://get.viscalyx.org/skills'))) -Scope CurrentUser
```

### Specific release or preview

This command installs from `v#.#.#`. To choose another version, replace
`v#.#.#` with a tag from the
[releases page](https://github.com/viscalyx/skills/releases).
For the newest preview, use the first tag marked **Pre-release**.

```powershell
& ([ScriptBlock]::Create((iwr 'https://github.com/viscalyx/skills/releases/download/v#.#.#/bootstrap.ps1')))
```

<!-- markdownlint-enable MD013 -->

You can add **-Scope CurrentUser** to this command too.

> [!NOTE]
> `iwr` is short for `Invoke-WebRequest`. In _Windows PowerShell_ 5.1,
> use `iwr -UseBasicParsing` if you see a script execution warning or
> an error about Internet Explorer.

The short link redirects to `bootstrap.ps1` in the latest stable GitHub
release. You can review your selection before the script writes files.
The script checks the SHA-256 hashes of the catalog, archive and selected
files.

<details>
<summary>How to check the script itself before you run it</summary>

Download `bootstrap.ps1` and `SHA256SUMS` from the same release. In the
download folder, run `Get-FileHash ./bootstrap.ps1 -Algorithm SHA256`.
Compare the hash with the entry for `bootstrap.ps1` in `SHA256SUMS`.
If they match, run `& ./bootstrap.ps1`. If they differ, do not run the script.

</details>

## Install the optional PowerShell module

Use the module to search the
[catalog](https://github.com/viscalyx/skills/wiki/Catalog) and update
saved selections.

> [!IMPORTANT]
> If _PowerShell_ cannot find `Install-PSResource`, install _PSResourceGet_
> first.

To install the latest stable version of _Viscalyx.Skills_ for your
account, run this command.

```powershell
Install-PSResource -Name Viscalyx.Skills -Scope CurrentUser
```

For all users, run this command in an elevated _PowerShell_ session.

```powershell
Install-PSResource -Name Viscalyx.Skills -Scope AllUsers
```

Add **-Prerelease** to include previews. To install a specific version
from the _PowerShell Gallery_, also specify **-Version** without the
leading `v`.

<!-- markdownlint-disable MD013 -->

```powershell
Install-PSResource -Name Viscalyx.Skills -Version '#.#.#' -Prerelease -Scope CurrentUser
```

<!-- markdownlint-enable MD013 -->

You can choose a content version separately from the module version.
These commands search the catalog for this release.

```powershell
Find-AgentGroup -Version '#.#.#'
Find-AgentSkill -Group powershell -Version '#.#.#'
Find-AgentInstruction -Search 'Pester' -Version '#.#.#'
Get-AgentContent -Name pester-unit-tests -Version '#.#.#'
```

The search commands and `Get-AgentContent` read the catalog. They do not
download the archive. Use **-Preview** for the most recent preview or
**-Version** for a specific published version.

## Choose what to install

To start with the DSC Community group and save your selection for this
project, run this module command.

<!-- markdownlint-disable MD013 -->

```powershell
Install-AgentContent -Version '#.#.#' -Group dsccommunity -Agent Codex -SaveSelection -ManifestPath ./skills.json
```

<!-- markdownlint-enable MD013 -->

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
Install-AgentContent -Version '#.#.#' -Name grilling -Force -WhatIf
```

See [destinations and updates](https://github.com/viscalyx/skills/wiki/Updates)
to check where files go and reuse your selection.
