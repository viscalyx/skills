# Viscalyx.Skills

Give your coding agent the skills and instructions you use across projects.
Choose individual items or start with a group, such as `powershell` or
`dsccommunity`. You can review the files before you install them.

A **skill** describes how to do a task. It can include scripts, examples and
other files. An **instruction** tells the agent which rules to follow when
it works on specific files.

For example, you can install the Pester unit test skill and its supporting
files in a PowerShell library. You can also give a DSC project the full
`dsccommunity` selection.

## Get started

Use the [wiki](https://github.com/viscalyx/skills/wiki) to choose between the
standalone script and the PowerShell module. Browse the
[catalog](https://github.com/viscalyx/skills/wiki/Catalog) to see the groups,
skills, instructions and dependencies.

After you install the module, run these commands from your project directory.

```powershell
Find-AgentSkill -Name 'pester*'
Install-AgentContent -Name pester-unit-tests -Agent Codex -SaveSelection
```

Use the arrow keys to browse groups and Space to select items. Press Enter
to continue. A numbered menu is available in smaller terminals and in
_Windows PowerShell 5.1_. Use `Update-AgentContent` to update individual
selections and follow new members of saved groups.

The module supports Windows PowerShell 5.1 on Windows and PowerShell 7 on
Windows, Linux and macOS. You can select Codex, GitHub Copilot or Claude Code.

The first release is in development. Until it is published, you can review
the [skills](skills/), [instructions](instructions/) and
[user guide](source/WikiSource/Home.md) in this repository.
