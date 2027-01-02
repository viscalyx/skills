---
description: Maintain catalog entries when content or relationships change.
applyTo: "skills/**,instructions/**,scripts/**,source/catalog.yaml"
---

# Maintain the catalog

Use `source/catalog.yaml` as the source of truth for group membership,
dependencies and recommendations.

1. Read each changed skill, instruction or helper, including any supporting
   files that change how it works. For a catalog edit, read the content
   for each affected entry.
1. Match each published item to one catalog entry. Use the skill folder
   name, the instruction filename without `.instructions.md` or the helper
   filename. On rename or removal, find the old name in the catalog and
   published content. Update each reference or remove the obsolete step.
1. Check that each item belongs to at least one group and fits the purpose
   of every assigned group. Verify its description and any wiki summary
   against the tasks it performs.
1. Review relationships in both directions. Check what each affected item
   uses and which other items use it. Compare the content with the catalog
   to find missing and obsolete relationships.
1. Run `./build.ps1 -Tasks build` from the repository root.
   Check the generated catalog for each affected item and confirm that
   removed names are absent.

## Classify each relationship

Record the relationship on the item that uses or recommends the other item.
Read both items before choosing a category.

- **Dependency**. A step requires the other item to complete a task. Include
  steps that apply only under a stated condition. Account for shared
  dependencies in `InstructionDependencies` when you review an instruction.
- **Recommendation**. The user can complete the task independently. The
  other item adds a specific benefit during the task or in a related step.
  Give each recommendation a reason that states when to use the other item
  and what it helps the user do.
- **No relationship**. Leave the items unlinked if they only share a topic
  or group, or if one appears only in an example in the other.

For each dependency, identify the step that requires it. For each
recommendation, verify that the source item provides the stated context
and that the target item performs the suggested task. Correct the reason
or reclassify the relationship if either check fails.
