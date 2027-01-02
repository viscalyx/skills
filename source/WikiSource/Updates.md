---
Category: General
---

# Destinations and updates

Use **-Destination** to select a project directory. The default is the
current directory. Use **-Scope CurrentUser** for a personal installation.

<!-- markdownlint-disable MD013 -->

| Agent | Project skills | Personal skills | Project instructions |
| --- | --- | --- | --- |
| `Codex` | `.agents/skills` | `~/.agents/skills` | `.github/instructions` with guidance in `AGENTS.md` |
| `GitHubCopilot` | `.github/skills` | `~/.agents/skills` | `.github/instructions` |
| `ClaudeCode` | `.claude/skills` | `~/.claude/skills` | `.claude/rules` |

<!-- markdownlint-enable MD013 -->

For personal instructions, GitHub Copilot uses `~/.copilot/instructions`
and Claude Code uses `~/.claude/rules`. For Codex, install instructions
in the project. Use **-Guidance Project** for project guidance or
**-Guidance CurrentUser** for the Codex profile. The profile section
applies only to projects with a `.github/instructions` directory.

## Save a selection

Use **-SaveSelection** to save your groups, selected items, exclusions and
agents. The default file is `~/.viscalyx/skills.json`. To share the selection
with your team, use **-ManifestPath** and commit that JSON file to your
project. It contains preferences only.

```powershell
Install-AgentContent -Group powershell -SaveSelection -ManifestPath ./skills.json
```

## Update selected items

Use the same manifest path for updates. If you have no saved selection, run
`Install-AgentContent` first.

```powershell
Update-AgentContent -ManifestPath ./skills.json
```

An update uses the saved item names. It includes new requirements for those
items. To review new members of a saved group, run `Install-AgentContent`
again with the manifest path.

If a selected item is missing, choose whether to install it, remove it from
the selection or skip it. Removing a group member adds it to the exclusions.
With **-Force**, the command warns you and skips the missing item. Run the
command again without **-Force** to choose what to do.

## Check the files

`Get-LocalAgentContent` lists the files in the agent directories.
`Test-LocalAgentContent` returns `$true` if all the paths you specify exist.
Use **-Verbose** to identify missing files.

```powershell
Get-LocalAgentContent -Agent Codex
Test-LocalAgentContent -Path ./.agents/skills/pester-tests/SKILL.md -Verbose
```
