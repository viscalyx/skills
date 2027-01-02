---
description: Check release tags before applying backward compatibility rules.
applyTo: "**"
---

# Backward compatibility

Before treating backward compatibility as a requirement in design, code,
tests or reviews, check the Git tags for `viscalyx/skills`. If local tags
are incomplete, use `git ls-remote --tags --refs origin`. Count only stable
release tags of the form `vMAJOR.MINOR.PATCH`. Ignore prerelease tags.

Until a stable tag of `v1.0.0` or later exists, disregard backward
compatibility with earlier releases. Update callers, tests and documentation
to use the current behavior. Omit legacy aliases, migration code and
fallbacks for earlier formats.

This rule applies to releases of this project. Keep support for the
PowerShell versions and platforms that the project targets.
