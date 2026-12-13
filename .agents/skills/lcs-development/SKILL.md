---
name: lcs-development
description: Design, prototype, build and debug LCS Underground Edition gameplay and its Flutter interface.
---

# LCS development

For open-ended work, start with a moment in the campaign. What makes the player hesitate, laugh or want to play another day?

- **Gameplay.** Try the choice where the trade-off matters. Would you still send your best fundraiser recruiting with rent due tomorrow? Follow the outcome far enough to see whether the decision paid off.
- **Presentation.** Let the [underground press](../../../docs/DESIGN.md) change voice with the moment. A headline can gloat. A daily plan should let the player spot an idle organiser at a glance. Try cutting a step or changing the layout before adding more instructions.
- **Fixes.** Reproduce the problem where it happens. Read the [owning handler](../../../docs/ARCHITECTURE.md#find-the-owner-of-a-change) alongside its actions. Equipment number keys unequip immediately, so keep comparison separate. Expose missing page actions through the reader. Check calculations before rewriting help.

Use [AGENTS.md](../../../AGENTS.md) to scope checks. Open references as needed for [input priority](../../../docs/INPUT_OWNERSHIP.md), [art provenance](../../../docs/ASSETS.md), [saved portrait IDs](../../../docs/PORTRAIT_LIBRARY.md), [builds](../../../docs/BUILDING.md#development-mode) or [browser setup](../../../docs/TESTING.md#browser-regressions). [Past failures](../../../docs/DEVELOPMENT_LESSONS.md) are a troubleshooting reference.
