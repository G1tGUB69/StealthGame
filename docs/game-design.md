# Game Design: Stealth Platformer

## Overview

A side-scrolling stealth platformer. The player crosses a level from left to
right, avoiding patrolling guards by timing their movement, using cover and
hiding in shadows. Being spotted sends the player back to the start of the level.

## Player fantasy

Being a nimble infiltrator who reads patrol patterns and slips past them unseen.
The tension comes from waiting in the dark while a guard's cone sweeps by.

## Core loop

1. Observe: watch a guard's patrol and vision cone.
2. Plan: pick cover (a shadow zone, a crate or a higher route).
3. Execute: move, crouch, jump at the right moment.
4. If spotted, respawn at the start and try again.

## Mechanics

### Movement (`assets/data/player/player_tuning.tres`)

| Value | Default | Notes |
|---|---|---|
| `run_speed` | 6 m/s | |
| `crouch_speed` | 2.5 m/s | No jumping while crouched |
| `jump_velocity` | 10 m/s | Apex ≈ v² / 2g ≈ 2.1 m |
| `gravity` / `fall_gravity_multiplier` | 24 / ×1.6 | Faster falls feel snappier |
| `jump_cut_multiplier` | 0.5 | Releasing jump early cuts the rise |
| `coyote_time` / `jump_buffer_time` | 0.10 s / 0.12 s | Forgiving input timing |
| `stand_height` / `crouch_height` | 1.8 m / 1.0 m | Standing up is blocked under a ceiling |

### Stealth rules (`assets/data/stealth/guard_tuning.tres`)

- A guard sees the player when **all** of these are true:
  - the distance is ≤ `view_distance` (9 m), or × `crouch_view_multiplier` (0.6) if the player is crouching;
  - the angle from the guard's facing is ≤ `view_half_angle_deg` (30°);
  - the line from the guard's eye to the player's centre is not blocked by world geometry;
  - the player is **not hidden**. Hidden means crouching inside a shadow zone.
- While seeing the player, `suspicion` rises by `1 / detection_time` per second (0.6 s to fill).
  Out of sight it falls by `suspicion_decay_rate` per second.
- A suspicious guard stops patrolling and stares. When suspicion is full the player is **spotted** and respawns.
- The vision cone fades from yellow (calm) to red (alert) as suspicion rises.

### Level 01 layout

| Section | X range | Challenge |
|---|---|---|
| Start | 0 to 12 | Steps that teach jumping |
| Guard 1 | 18 to 25 | Hide behind the crate (blocks sight) or in Shadow 1 (x 27.5) |
| Gap | 30 to 34 | Running jump |
| Guard 2 (ledge) | 53 to 67, y 3 | Wait in Shadow 2 at the ledge edge |
| Guard 3 | 76 to 84 | Hide in Shadow 3, or take the overpass above the guard |
| Exit | 92 | Goal |

## Edge cases

- Falling below `kill_height` (−10) respawns the player.
- Overlapping shadow zones are counted, so leaving one while still inside another keeps the player in shadow.
- A guard with `patrol_half_width = 0` is a stationary sentry.

## Open questions and next steps

- Checkpoints instead of a full restart.
- Guard alert states (investigate the last-seen position).
- Light sources that create and remove shadows dynamically.
- Noise from running and landing.
