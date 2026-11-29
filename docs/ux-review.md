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
They were the backlog for the UI redo. See Status below.

## Findings (UI backlog)

| # | Area | Issue | Suggested fix |
|---|---|---|---|
| 1 | HUD, top left | A stack of 5–6 text lines (status, camera mode, color, light, noise). The camera-mode line is developer info | Fold status, color, light and noise into one compact panel; move camera mode into the camera menu |
| 2 | HUD, bottom | The controls hint is one long line of ~13 shortcuts, in small dim text. It already reaches the edge at 1280 px and will clip on narrower screens | Show only context-relevant prompts; move the full list to the pause screen or a help overlay |
| 3 | HUD, all | Labels float over the 3D scene with a text shadow only, so they are hard to read over bright areas | Put grouped HUD info on translucent backing panels |
| 4 | Menus | The camera menu sits on the right, the tuning menu on the left and the pause screen in the centre, each with a different border color | One shared theme: same panel style, accent color, spacing and button style |
| 5 | Kept | The Visibility and Life bars pair color with a text readout; the tuning menu has icons | Keep these patterns in the redo |

## Status: all items done (2026-11-29)

| # | Done |
|---|---|
| 1 | One **status panel** top left: the state line (e.g. "Hiding in the trap"), then `color · Light %`, then a short notice line for the last noise or a camera-lock change. The camera-mode line is gone; a notice appears only when the lock or anchor changes |
| 2 | The bottom strip is now a short hint: **"P Pause & controls · F2 Tuning"**. The full controls list is on the **pause screen**, next to its buttons. Prompts (switch, hiding prop) appear in their own panel only when relevant |
| 3 | Every HUD group sits on a translucent **backing panel**: status, timer, life/oxygen/visibility, prompt and hint. Centre messages ("SPOTTED!") get a text outline |
| 4 | One shared theme, **`UiTheme`** (`src/ui/ui_theme.gd`): opaque dark panels with a chameleon-green border, matching buttons, focus rings, tabs and sliders, and amber section headers. It is used by the pause screen, camera menu and tuning menu. Both side menus open **top-left** at the same margin |
| 5 | Kept: the colored bars with text readouts, and the tuning icons |

Still open, and needs the studio inputs listed above before a full review can pass:

- write the HUD/menu UX specs (`/ux-design hud`, one per menu);
- commit an accessibility tier (`/ux-design accessibility`);
- ~~add gamepad navigation~~ done: full joypad play, menu navigation (A / B / D-pad, LB / RB tabs), a start-screen controls choice, and prompts that follow keyboard or joypad mode.
