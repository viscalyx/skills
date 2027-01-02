# Change log for Viscalyx.Skills

The format is based on and uses the types of changes according to [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- `Find-AgentGroup`
  - Find groups of related skills and instructions in the release catalog.
- `Find-AgentInstruction`
  - Search the catalog for instructions to use with a coding agent.
- `Find-AgentSkill`
  - Search the catalog for skills to use with a coding agent.
- `Get-AgentContent`
  - List the files and checksums for published items.
- `Get-LocalAgentContent`
  - List content at a local destination.
- `Install-AgentContent`
  - Select and install items and their dependencies. Save the selection for
    updates if necessary.
- `Test-LocalAgentContent`
  - Check that all specified files exist.
- `Update-AgentContent`
  - Update the items in a saved selection.
- Use `bootstrap.ps1` to install content without installing the module
  ([issue #1](https://github.com/viscalyx/skills/issues/1)).
- The wiki now gives one-line commands to install skills in a project or
  user profile from a specific release or the latest stable release.
