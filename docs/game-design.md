# Game Design: Chroma Chameleon

## Overview

A side-scrolling stealth platformer starring a chameleon. The player crosses
the level from left to right, avoiding guards by timing their movement, using
cover, hiding in shadows and, above all, **changing color to blend into colored
walls**. Being spotted sends the player back to the start of the level.

## Player fantasy

A nimble chameleon infiltrator who reads patrols and becomes part of the wall.
The tension comes from pressing into a wall and hoping the color is right while a guard's cone sweeps over you.

## Core loop

1. Observe: watch a guard's patrol and vision cone. Note the colors of the walls nearby.
2. Plan: pick cover, such as a matching colored wall, a shadow zone, a crate or a higher route.
3. Prepare: choose the right color on the wheel (Q, or keys 1–7).
4. Execute: move, blend (B), crouch, jump at the right moment.
5. If spotted, respawn at the start and try again.

## Mechanics

### Color & blending

- **Palette** (`assets/data/color/rainbow_palette.tres`): Red, Orange, Yellow, Green, Blue, Indigo, Violet (indices 0–6).
- **Color distance** = the number of steps between two colors on the palette.
  With `wraps = true` the palette is a **wheel**, so Violet is next to Red.
  - Example: Red vs Orange = 1 (close). Red vs Green = 3. Violet vs Red = 1 (or 6 if `wraps = false`).
- **Color wheel**: hold Q to show a radial picker. Time runs at `slow_motion_scale` (0.25) while it is open.
  Release Q or click to pick the segment under the mouse. Keys 1–7 pick directly.
- **ColorBox**: a colored wall panel with a trigger volume over the play lane.
  Level 01 has one box per color along the ground at x = 35.5 to 47.5, in rainbow order.
- **Blend (B)**: only works while touching a ColorBox. The chameleon presses flat into the wall and cannot move.
  Pressing B again, moving or jumping steps out.
  Pressing B with no box in reach shows "No colored wall to blend into".

### Chroma Guard (`assets/data/stealth/chroma_guard_tuning.tres`)

It uses the normal guard vision (cone, range, line of sight). When the player is
seen, the time needed to catch them depends on their camouflage:

| Player state | Detection time | Tuning value |
|---|---|---|
| Blended, **same color** as the wall (distance 0) | never | n/a |
| Blended, **close color** (distance ≤ `close_max_distance` = 1) | 5.0 s | `close_detection_time` |
| Blended, other color, or **not blended** | **X = 1.5 s** | `detection_time` |

- Suspicion fills by `delta / detection_time` while the player is seen.
  It drains by `suspicion_decay_rate` (0.5 per second) when they are not.
- A suspicious Chroma Guard stops and stares. Its cone shifts from violet (calm) to red (alert).
- The Chroma Guard ignores crouching (`crouch_view_multiplier = 1.0`), so the only good way to beat it is to blend.
- Formula: `time_to_detect(d) = INF if d == 0; close_detection_time if 0 < d ≤ close_max_distance; detection_time otherwise`,
  where `d` is the color distance and `d = −1` means not blended.

### Lighting (`assets/data/lighting/lighting_tuning.tres`)

- **Light zones**: areas lit by a hanging lamp. Level 01 has three, covering Guard 1 (x 14 to 30), the ledge (x 62.5 to 77.5) and Guard 3 (x 83 to 97).
  The Chroma Guard's color wall stays lit by daylight, so you still need the right color there.
- **Light switches**: wall panels placed before each zone (x 12.5, 60 and 78). In reach:
  - **E** turns the zone's lights **on/off**. Turning them back on restores the last dim step.
  - **F** cycles the dim step through `dim_levels` = 100% → 75% → 50% → 25% → 100%. It also turns the lights on if they were off.
  - The indicator is green with brightness matching the level, or red when off. The HUD shows a prompt.
- **Light at the player** = the brightest zone covering them. Outside every zone it is `outdoor_light_level` (1.0).
  So an **off zone is fully dark** even though it is outdoors.
- **Effect on detection** (all guards, including the Chroma Guard), in `guard_tuning.tres` and `chroma_guard_tuning.tres`:
  - `time_in_light = base_time / light ^ light_exponent`, with `light_exponent = 1`.
  - If `light ≤ dark_threshold` (0.01), the result is **INF**: no guard can detect you in full dark.
  - `base_time` is the guard's own detection time (after any Chroma color rule). A perfect color match stays undetectable whatever the light.

| Light | Normal guard (0.6 s) | Chroma Guard, wrong color (1.5 s) | Chroma Guard, close color (5 s) |
|---|---|---|---|
| 100% | 0.6 s | 1.5 s | 5 s |
| 75% | 0.8 s | 2.0 s | 6.7 s |
| 50% | 1.2 s | 3.0 s | 10 s |
| 25% | 2.4 s | 6.0 s | 20 s |
| Off | never | never | never |

> Design note: "dimming reduces the detection" is read as dimmer light = **slower** detection, which leads naturally to "no detection in full dark".
> To flip it, change the formula in `Guard.detection_time_in_light`.

### Hearing (audio detection)

The chameleon makes noises. Each enemy hears a noise only if it happens inside that enemy's **hearing zone for that loudness**.

| Loudness | Made by | Guard zone | Chroma Guard zone | Suspicion added |
|---|---|---|---|---|
| **Big** | jumping, or landing at a fall speed of `landing_noise_min_speed` (6 m/s) or more | 11 m | 9 m | 0.6 |
| **Fair** | each running step (every `run_step_interval` = 0.33 s); climbing a normal wall; moving inside a bush (every `bush_step_interval` = 0.45 s) | 6 m | 5 m | 0.3 |
| **Tiny** | each crawling step, going down to a crawl | 1 m | 0.8 m | 0.05 |
| **Small** | blending in/out, crouching down, crouch-walking steps, climbing a quiet wall, the tongue sticking | 2.5 m | 2 m | 0.15 |

- Silent: standing still, airborne steps, staying blended, and moving slower than `step_min_speed` (0.5 m/s).
- Heard when `distance(guard head, player centre) ≤ hearing_radius_for(loudness)`. Walls don't muffle sound.
- On hearing a noise, the guard:
  - adds `hearing_suspicion_for(loudness)` to its suspicion meter (0..1), which is shared with sight;
  - **turns toward the sound**, so it may now see you;
  - shows **?** for `heard_mark_time` (1 s).

  Suspicion stops its patrol, and it decays normally when nothing else happens.
  Repeated noises can fill the meter and get you caught without being seen. For example, 4 running steps (~1.3 s) inside a guard's 6 m zone.
- **Hearing ignores light**: switching the lights off stops a guard *seeing* you, not *hearing* you. Crouch-walk quietly in the dark.
- Feedback:
  - an expanding ring at the noise (blue small, yellow fair, orange big; display size only);
  - the HUD shows "Noise: BIG → heard!";
  - **H** draws each guard's three hearing zones.
- All values are in `guard_tuning.tres`, `chroma_guard_tuning.tres` and `player_tuning.tres`, and editable live in the Tuning menu's **Hearing** tab.

### Crawling (hold X; values in `player_tuning.tres`)

- The posture below crouching: `crawl_height` **0.7 m** (stand 1.8, crouch 1.0), `crawl_speed` **1.2 m/s**. You can't jump.
- Each step is a **TINY** noise (every `crawl_step_interval` 0.7 s). Going down to a crawl is also a tiny noise. Lying still is silent.
- Normal guards see a crawling chameleon at `crawl_view_multiplier` × range (**0.4**; crouching is 0.6). The Chroma Guard's is 1.0.
- It counts as crouching for shadow zones, so crawling in a shadow hides you.
- Rising checks headroom: crawl → crouch if only a crouch fits, otherwise you stay down.
- The `Crawl_Vent` before the exit (x 99.5, gap 0.85 m) can only be passed crawling. A sign says "Crawl (hold X)".

### Color doors (`ColorDoor`, `assets/data/doors/color_door_tuning.tres`)

- A solid door panel (world layer, so it blocks the player **and** guards' sight) under a housing, with its color on the panel, a trim and a sign ("Blue door").
- It opens only for a chameleon wearing **exactly** its color (`ColorDoor.can_open`). A close color is not enough.
  - In reach (`reach_width` 3 m) and matching, the panel slides up into the housing in `open_time` (0.35 s). Starting to open is a **small** noise.
  - It stays open while you're in reach and closes `close_delay` (0.8 s) after you leave.
  - It never closes while you're in reach, even if you change color in the doorway.
- Wrong color: it stays shut and the HUD shows `Blue door · needs Blue · [Q] color wheel` (`[LB]` on a joypad).
- Level 01: **Blue** (x 13.6, section 2), **Violet** (x 76.2 on the ledge, section 7), **Yellow** (x 96.3, section 9).

### Color floors (`ColorFloor`)

- Glowing floor slabs that are **solid only while the chameleon wears their color** (`ColorFloor.is_solid_for`).
  - Matching: opaque and solid. Any other color: ghostly, and you fall through, even if you were standing on it when you changed color.
- They live on their own physics layer (3, `color_floor`), which only the player collides with. Guards' sight and the tongue ignore them.
- Level 01, section 6: a **Green** and a **Yellow** floor bridge a pit, with a 0.7 m gap between them.
  Jump, switch to Yellow in the air (keys 1–7 are instant; the wheel slows time) and land on the Yellow floor.
  If you fall, the Red wall climbs you back out onto the color-wall section.

### Bushes (`Bush`, values in `player_tuning.tres` → Bush)

- Leafy cover in the play lane, colored **Green** (index 3) or **Orange** (index 1). A Bush is a **ColorBox**, so **B** blends you in.
  - Blending ducks you down inside the leaves; the front leaves sit in front of the chameleon.
  - Unlike a wall, **you can keep walking** while blended, at `bush_move_speed` (2 m/s).
  - **B** or **Space** steps out, and walking out of the bush ends the blend.
  - When a bush and a color wall are both in reach, B picks the bush.
- **Noise**: any movement inside a bush, blended or not, is a **FAIR** noise every `bush_step_interval` (0.45 s). Standing still is silent.
- **Cover** while blended, by color distance to the bush (`Bush.hides_from_all`, `Bush.covers_from_normal_guards`):

| Distance | Normal guards | Chroma Guard | Stealth indicator |
|---|---|---|---|
| 0 (same color) | can't see you | can't see you | HIDDEN |
| 1 (close color) | can't see you through the leaves | its color rules: slow detection (5 s) | LOW (×0.3) |
| 2+ (wrong color) | see you | see you (1.5 s) | light only |

- Walking through a bush *without* blending gives no cover (but still rustles).
- Level 01 has four:
  - Green at x 23.5 (Guard 1's room);
  - Orange at x 44 (the Chroma Guard's section, in front of the Blue wall);
  - Green at x 73.5 (the ledge);
  - Orange at x 93.5 (Guard 3's area).

### Climbable walls (`ClimbWall`, values in `player_tuning.tres` → Climbing)

- Tall rainbow-colored panels on the background, with grip slats. A ClimbWall is also a **ColorBox**, so you can blend into one (B) while climbing.
- **Hold W/↑** in reach to grab it. Away from a wall, W/↑ still jump.
- On the wall:
  - W/S climb at `climb_speed` (3 m/s), A/D shuffle at `climb_side_speed` (1.5 m/s), and there is no gravity.
  - Near the top while climbing up, you hop off at `climb_top_hop` (7 m/s) up and `climb_top_push` (3 m/s) toward `top_exit_side`. No air braking applies for `climb_top_assist_time` (0.4 s), so the hop lands on the ledge.
  - **Space** jumps off (a big noise). S at the bottom steps off. Walking out of the wall's width drops you.
  - The wall can't be re-grabbed for `climb_regrab_delay` (0.3 s), nor from its top.
- Two wall types:
  - **Normal** (grip slats): `climb_speed` 3 m/s, each move a **FAIR** noise.
  - **Quiet** (`quiet = true`; soft moss pads, *quiet* tag): `quiet_climb_speed` 1.5 m/s and `quiet_climb_side_speed` 0.75 m/s, each move only a **SMALL** noise.
  - Moves are every `climb_step_interval` (0.4 s). Hanging still is silent.
  - Quiet in level 01: Orange (perch) and Green (ledge). Normal: Blue and Indigo.
- **Light switches work on a wall** (climbing or blended). `Switch_Ledge_Wall` is mounted halfway up the ledge's Green wall (`plate_z` −0.68).
- Level 01:

| Wall | x | Height | Leads to |
|---|---|---|---|
| Blue | 7.2 | 3.25 m | Step 2 (fly on top) |
| Orange (quiet) | 34 | 5.5 m | **Perch** (x 34.5 to 38.5, y 5.5), above the color wall and the Chroma Guard (fly on top) |
| Green (quiet) | 62 | 3 m | the ledge (Guard 2), with the wall-mounted switch |
| Indigo | 84.6 | 3.85 m | the overpass above Guard 3 (fly on top) |
| Red | 49.2 | 3 m (from the pit floor) | out of the color-floor pit, back onto the color-wall section |

### Tongue (`Tongue`, values in `player_tuning.tres` → Tongue)

- **R / right mouse button** shoots the tongue up to `tongue_max_length` (**7 m**) from the mouth.
  - Aim: `tongue_angle_deg` (65°) up-forward by default; **W** held = straight up; **S** held = straight ahead.
  - Press again (or Space) while hanging to let go.
- It acts on the **nearest** thing along its path. Switches, flies and guards count if the path passes within `tongue_target_radius` (0.7 m; ×1.3 for guards).

| Hit | Effect |
|---|---|
| **Ceiling or platform underside** (world surface facing down) | Sticks. You **hang like a rope** (length = distance at impact, from 1.2 to 7 m) |
| **Light switch** | Turns it **on or off** (dimming stays on F) |
| **Fly** | Pulls it in and **eats** it: `fly_life` life, and its respawn timer starts |
| **Guard** | Shows its **"?"** only. No damage, no suspicion, no turning |
| A wall or floor, or nothing | The tongue flicks out and back |

- **Hanging**:
  - Gravity still applies, and the rope keeps you within its length (`Tongue.constrain_to_rope`).
  - **A/D** push the swing (`tongue_swing_accel` 9 m/s²). **W/S** reel in or out (`tongue_reel_speed` 3 m/s).
  - **Space or R** let go with `tongue_release_boost` (+4 m/s up). The swing's sideways momentum is kept for 0.4 s, so you can fling yourself onto platforms.
- Sticking makes a **small noise**. Hanging is silent.
- Can't use it while blended or hidden in a prop. Shooting it while climbing lets go of the wall.
- Grapple points in level 01:
  - `Beam_Gap` (x 32, y 6.4), over the gap;
  - `Beam_ColorWall` (x 45, y 7.2), above the color wall;
  - `Beam_Ledge` (x 80.5, y 7.4), between the ledge and the overpass;
  - every platform underside (steps, the perch, the overpass).

### Flies (`assets/data/pickups/pickup_tuning.tres`)

- Buzzing, glowing pickups. Touch one to eat it for `fly_life` (**+15 life**, capped at max life). It comes back after `fly_respawn_time` (**30 s**; 0 = never).
- 6 in level 01: on Step 2, next to the trap, on the perch, on the ledge, above the overpass and before the exit.
- Both values are tweakable in the Tuning menu → Survival → Flies.

### Hiding props & oxygen (`assets/data/hiding/hiding_tuning.tres`)

| Prop | Where | Oxygen timer | Level 01 |
|---|---|---|---|
| **Trap** | a hatch below the ground | small, 4 s (`oxygen_trap`) | x 19, in Guard 1's patrol |
| **Chest** | on the ground | medium, 8 s (`oxygen_chest`) | x 67, on the ledge in Guard 2's patrol |
| **Wardrobe** | against the background wall | big, 15 s (`oxygen_wardrobe`) | x 87, in Guard 3's patrol |

- **E** in reach (`reach_width` 1.6 m) gets in. E again gets out.
  E prefers a hiding prop over a light switch when both are in reach.
- Getting in or out plays the lid or door animation and is a **small noise**, so guards with a small hearing zone nearby can hear it.
- Inside, the player is **hidden** (no guard can see you, in any light) and **silent**. Movement, jumping and blending are locked.
- **Oxygen timer**: it starts at the prop's value when you get in and counts down. It refills each time you get back in, so stepping out briefly resets it, at the cost of being exposed and making noise.
- **Suffocation**: once the timer is below 0, life drops by `suffocation_damage_per_second` (20/s).
  `HidingTuning.step_oxygen()` charges only the part of a frame spent without air.
- **Life** (`player_tuning.tres`):
  - `max_life` is 100, and `life_regen_per_second` is 0 by default, so lost life stays lost until death.
  - At 0 life the player passes out ("Out of air!"), respawns at the start and gets full life back.
  - Being spotted does not cost life.
- HUD (top right): the life bar, plus while hidden an oxygen bar and countdown that turns red ("NO AIR!") below 0.

| Prop | Time until 0 life (100 life, 20/s) |
|---|---|
| Trap | 4 s of air + 5 s = 9 s |
| Chest | 8 s + 5 s = 13 s |
| Wardrobe | 15 s + 5 s = 20 s |

### Controls & input modes (`InputGlyphs`)

- Every action has a keyboard **and** a joypad binding in `project.godot`.
  Xbox layout: A jump · B crouch · LT crawl · RT tongue · LB color wheel (right stick aims) · RB blend · X interact · Y dim · Start pause · Back camera · L3 hearing zones · R3 tuning · right stick Y zoom.
- **Start screen** "Choose your controls": Keyboard & mouse / Joypad / Auto-detect, saved to `user://input.cfg`. The pause screen's *Controls* button cycles it.
- **Auto-detect** switches on the last device used. A small stick tilt (< 0.4) or mouse jitter doesn't count.
- Prompts ask `InputGlyphs.name_of(action)` and refresh on `mode_changed`: the HUD prompt and hint, the pause controls list, the menu hints, the switch `Label3D`s and the crawl sign.

### Level timer & pause (`assets/data/level/level_timer_tuning.tres`)

- **Countdown** from `time_limit` (240 s), shown at the top centre as `Time m:ss`. It turns red below `warning_time` (30 s).
- At 0: "Time's up! Back to the start." The player respawns with full life and the countdown restarts.
- Reaching the exit stops it and shows the time used.
- `timer_enabled` off hides the timer and freezes it.
- Changing `time_limit` in the Tuning menu restarts the countdown.
- `LevelTimer` is a normal pausable node, so it stops while any menu (pause, camera, tuning) pauses the game.
- **Pause (P)**: Resume, Restart level (reloads the scene), Camera settings, Tuning, Quit game. P or Esc resumes.

### Stealth indicator (`StealthMeter`, `assets/data/ui/hud_tuning.tres`)

- `visibility = light_factor × color_factor`, from 0 (invisible) to 1 (fully exposed):
  - `light_factor = light ^ guard.light_exponent`, or 0 if `light ≤ guard.dark_threshold`;
  - `color_factor = 1` when not blended or in a wrong color; `chroma.detection_time ÷ chroma.close_detection_time` (0.3) for a close color; `0` for a perfect match;
  - inside a hiding prop, or crouched in a shadow, the visibility is 0.
- Tiers: 0 = HIDDEN, below `visibility_low` (35%) = LOW, below `visibility_medium` (70%) = MEDIUM, otherwise HIGH.
- It reads the live tuning, so changes in the Tuning menu show at once.
- Color only fools the Chroma Guard; normal guards still use light alone. The breakdown line says so.
- `show_stealth_meter` (Interface tab switch) shows or hides it.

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
| `start_color_index` | 0 (Red) | |
| `blend_depth` / `blend_flatten` | −0.55 m / 0.35 | How far the body presses into the wall |
| `skin_emission_energy` | 0.3 | Matches the wall panels' glow so matches read clearly |

### Normal guards (`assets/data/stealth/guard_tuning.tres`)

- A guard sees the player when **all** of these are true:
  - the distance is ≤ `view_distance` (9 m), or × 0.6 if the player is crouching;
  - the player is within the 30° half-angle cone;
  - the line of sight is clear;
  - the player is not hidden. Hidden means crouching inside a shadow zone.
- Normal guards detect in 0.6 s and **ignore color**. Blending does not fool them.

### Level 01 layout (one route through every element)

Numbered signs on the back wall mark each section.

| # | Section | X range | What you test |
|---|---|---|---|
| 1 | Start | 0 to 11 | Moving, jumping on Step 1 and Step 2, climbing the **Blue** normal wall, a fly on Step 2 |
| 2 | Blue door | 11 to 14 | **Change color** (wheel or 1–7) to open the **Blue door** (x 13.6). Guard 1's light switch is at x 12.5 |
| 3 | Guard 1's room | 14 to 30 | Lights (dim / off), the crate as cover, Shadow 1 (x 27.5), the **trap** (x 19), the **Green bush** (x 23.5), a fly, hearing (H) |
| 4 | Gap | 30 to 34 | Running jump, or the **tongue** swing on Beam_Gap (x 32, y 6.4) |
| 5 | Color wall | 34 to 49 | Blending on the 7 color walls, the **Orange bush** (x 44), the **Chroma Guard** (patrol 37.5 to 46.5), the **quiet** Orange wall up to the perch (x 34.5 to 38.5, y 5.5), Beam_ColorWall |
| 6 | **Color floors** | 49 to 59 | A pit bridged by a **Green** floor (x 49.7 to 53.9) and a **Yellow** floor (x 54.6 to 58.8). Switch color in the air between them. Fall in and the **Red** normal wall (x 49.2) climbs you back out |
| 7 | Ledge | 59 to 77, y 3 | The ledge step and switch (x 60), the **quiet Green wall** with its wall-mounted switch (x 62), Shadow 2, the **chest** (x 67), Guard 2, the **Green bush** (x 73.5), the **Violet door** (x 76.2) |
| 8 | Overpass | 77 to 95 | Guard 3, Shadow 3, its switch (x 78), Beam_Ledge (x 80.5), the **Indigo** normal wall to the overpass, the **wardrobe** (x 87), the **Orange bush** (x 93.5) |
| 9 | Exit | 95 to 106 | The **Yellow door** (x 96.3), then the **crawl vent** (x 99.5), then the goal (x 102) |

## The character

An upright cartoon chameleon built from primitive shapes. It has a body, a big
head with a crest on top, turret eyes, a snout, arms and legs, and a curled tail.
Every part under `Visual/Skin` shares one material that takes the current color. The eyes stay fixed.

## Edge cases

- Falling below `kill_height` (−10) respawns the player and steps them out of any blend.
- Leaving a box's trigger while blended ends the blend.
- Overlapping boxes: the player blends into the one touched most recently.
- Changing color while blended takes effect immediately for the Chroma Guard.
- The color wheel closes if another menu pauses the game, and time scale is restored.

## Open questions and next steps

- A real 3D chameleon model (Blender) with animations: walk, tongue, a color-shift effect.
- Color-shift animation and sound when changing color.
- Walls with patterns or two colors.
- Normal guards could get a partial bonus from blending.
- Guards that search hiding props they heard you enter.
- Walls or doors muffling sound, and surfaces with different loudness (metal or carpet).
- Guards that notice lights going off and come to investigate, or switch them back on.
- Flashlight guards that carry their own light.
- Checkpoints instead of a full restart.
