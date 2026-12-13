# LCS Underground Edition

Make the game worth another day of play. Within the request, rethink a mechanic, cut a step or replace a layout when it improves the experience. Use the [underground press guide](docs/DESIGN.md) as a starting point.

For a concrete fix, go straight to the problem. For an uncertain idea, try one playable situation first. Test a prototype just enough to judge the idea. When the request calls for a finished change, follow through and verify it.

## Protect the campaign

- The [original reader](docs/ARCHITECTURE.md#find-the-owner-of-a-change) owns commands, availability and revisions. Preserve [Classic keys](docs/CLASSIC_KEYBOARD.md). Inspection, help and animation leave pending input, campaign state and gameplay RNG untouched.
- Keep QA separate from player saves, builds and servers. For exploratory play or engine debugging, prepare [development MCP](docs/DEV_MCP.md#working-loop) with `python scripts/prepare_dev_mcp.py`. Use disposable sessions and observed action IDs with their current revision. Recheck after timeouts or rejections. Retain defect traces and close sessions.

## Check what can break

Start with the closest [focused check](docs/TESTING.md#choose-focused-checks). Reuse passing results while inputs and coverage hold. Skip unrelated builds and journeys. For browser QA, identify the exact isolated build.

- **Quick** — For isolated wording or internal fixes, check the facts or relevant regression. For docs and skills run `python scripts/verify_docs.py`.
- **Standard** — For a local rule or panel, exercise the actual outcome or interaction. Judge UI in a running view. Check focus, cancel, return, retained selection and scroll, and compact/enlarged layouts where affected.
- **Full** — For major features or connected flows, check the affected journeys once the work settles. Run [shared acceptance](docs/TESTING.md#shared-acceptance-journey) with `python scripts/shared_acceptance.py` for changes spanning creation, orders, navigation or saves. Preserve fresh continuation and prepared branches. Run [release checks](docs/TESTING.md#release-checks) for releases.

## README screenshots

Keep at least **six distinct, current in-game screenshots** embedded in the root README. Include a fight in progress and a wounded character with the medical record visible. Show the range of play with the other shots, from a consequential decision at HQ to a pursuit or a political result. A title screen or several frames of one encounter cannot substitute for six gameplay views.

For each numbered release and substantial visual change, review the gallery against the running build. Replace stale shots, check captions and download links, and inspect the images at README width for legibility, clipping, tooltips and test labels. Use disposable campaigns, describe prepared conditions honestly and keep screenshots free of private data. Give each image useful alt text. Put only the selected images and [capture notes](docs/screenshots/README.md) in `docs/screenshots/`, with build identity and reproduction details. Keep raw captures and reports ignored.

## Repository and delivery

Start with Git status and preserve concurrent edits. Flutter lives in `upstream/`. Run repository scripts from the root. Keep captures and reports in ignored `.local/` or `reports/`. Use the [pinned SDK](docs/BUILDING.md), restart fully after engine changes and run `python scripts/developer_doctor.py` before troubleshooting builds.

Record player-visible changes under Unreleased in `upstream/assets/changelog.md`. Preserve New Age history, visible build ID and accurate channel. Save format changes need a migration plan. Run [version, save and title checks](docs/VERSIONING.md#save-compatibility) for version or save changes.

Before any requested commit or push, follow the [versioning and delivery checklist](docs/VERSIONING.md#before-committing-or-pushing). Stage only explicit task-owned paths. Publishing and deployment need separate authorization.
