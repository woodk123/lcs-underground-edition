---
name: lcs-development
description: Use for LCS Underground Edition Flutter development, testing, build tools, assets and project documentation. Select focused checks and investigate original gameplay readers.
---

# LCS development

Start at the repository root. Use [AGENTS.md](../../../AGENTS.md) to choose Quick, Standard or Full verification. Open only the guide sections needed for the task. If the change reaches another screen, gameplay handler or saved state, reassess the level.

## Find the relevant guide

| Task | Start here |
|---|---|
| Documentation or skill edits | [Local documentation checks](../../../docs/TESTING.md#documentation-and-skill-checks) |
| Setup, serializers or builds | [Development mode](../../../docs/BUILDING.md#development-mode) |
| Defect or regression | [Focused checks](../../../docs/TESTING.md#choose-focused-checks) |
| UI or gameplay | [Source ownership map](../../../docs/ARCHITECTURE.md#find-the-owner-of-a-change) |
| Input or shortcuts | [Input ownership](../../../docs/INPUT_OWNERSHIP.md) or [Classic keyboard contract](../../../docs/CLASSIC_KEYBOARD.md) |
| Browser helpers | [Browser readiness and sequencing](../../../docs/TESTING.md#browser-regressions) |
| Exploratory play | [Development MCP](../../../docs/DEV_MCP.md) |
| Art | [Assets](../../../docs/ASSETS.md) or [portraits](../../../docs/PORTRAIT_LIBRARY.md) |
| Player-visible changes, saves, commits or releases | [Versioning](../../../docs/VERSIONING.md) |

## Work from the failure

Reproduce a known defect at the point where it occurs. Start with the closest existing regression. Check the underlying calculation before editing help text. For tools, test the affected command and its failure cases.

For a management screen, inspect the handler alongside the action list. Equipment number keys unequip immediately. Keep comparison separate from commands. If a page key lacks clickable metadata, expose the existing action from the reader. Keep costs, eligibility and warnings visible.

During MCP play, observe again after a timeout or rejection before retrying. For final acceptance, pin the prepared hash and retain the loaded build identity and trace. Close the disposable session.

Review the integrated diff. Report the result, checks run and any gaps briefly. Include build identity when relevant and follow the repository checklist for commits and pushes.
