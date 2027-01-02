---
Category: General
---

# Why use the PowerShell error handling instructions?

A function can continue to change files or settings after a check for
administrator permissions fails. See the [elevation check example][check].

Use the [error handling instructions][errors] to stop work that depends
on a failed check and let the caller decide whether to continue.

```powershell
Install-AgentContent -Name dsc-community-style-guidelines-error-handling
```

[errors]: https://github.com/viscalyx/skills/blob/main/instructions/dsc-community-style-guidelines-error-handling.instructions.md
[check]: https://github.com/dsccommunity/SqlServerDsc/pull/2125
