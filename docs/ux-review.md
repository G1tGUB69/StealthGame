# UX Review: Current UI

**Date**: 2026-11-29
**Reviewer**: `/ux-review` (GUB Game Studio)
**Scope**: the in-game HUD, color wheel, camera settings menu, tuning menu and pause screen, as built (no spec).

## Verdict: NOT ASSESSED

There is no UX spec to review against:

| Missing input | Effect | What would make it checkable |
|---|---|---|
| UX specs in `design/ux/` (none in this repo or the studio repo) | Completeness, quality, GDD alignment and pattern-library checks have no criterion | A HUD design doc and a spec per menu (`/ux-design hud`, `/ux-design <screen>`) |
| `design/accessibility-requirements.md` | Accessibility has no committed tier | `/ux-design accessibility` |

The findings below are an informal read of the screenshots in `docs/screenshots/`, not checklist results.
They are the backlog for the UI redo.

## Findings (UI backlog)

| # | Area | Issue | Suggested fix |
|---|---|---|---|
| 1 | HUD, top left | A stack of 5–6 text lines (status, camera mode, color, light, noise). The camera-mode line is developer info | Fold status, color, light and noise into one compact panel; move camera mode into the camera menu |
| 2 | HUD, bottom | The controls hint is one long line of ~13 shortcuts, in small dim text. It already reaches the edge at 1280 px and will clip on narrower screens | Show only context-relevant prompts; move the full list to the pause screen or a help overlay |
| 3 | HUD, all | Labels float over the 3D scene with a text shadow only, so they are hard to read over bright areas | Put grouped HUD info on translucent backing panels |
| 4 | Menus | The camera menu sits on the right, the tuning menu on the left and the pause screen in the centre, each with a different border color | One shared theme: same panel style, accent color, spacing and button style |
| 5 | Kept | The Visibility and Life bars pair color with a text readout; the tuning menu has icons | Keep these patterns in the redo |

## Status

- Done so far: Tuning menu icons for its tabs and buttons.
- Not started: HUD consolidation (1–3) and a shared menu theme (4).
