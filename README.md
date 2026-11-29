# Chroma Chameleon

A 2.5D side-scrolling stealth platformer prototype built with **Godot 4.7.2** (GDScript).
You play a chameleon who changes color with a rainbow wheel and blends into colored walls
to slip past guards. The world is 3D, gameplay is locked to the X/Y plane, and a configurable
horizontal-scrolling camera can be zoomed, rotated on all three axes, and locked either to the
character or to fixed anchors.

![Blended into the orange wall: the Chroma Guard can't see you](docs/screenshots/blended_match.png)

> Click a section to expand it.

## Features

<details>
<summary><b>🦎 Chameleon camouflage & the Chroma Guard</b></summary>

- **Color wheel** (hold Q): choose one of the 7 rainbow colors. Time slows while the wheel is open. Keys 1–7 pick a color directly.
- **Color wall**: 7 colored boxes along the ground, one per rainbow color.
- **Blend (B)**: press B while touching a box to blend into the wall. Press B again, move or jump to step out.
- **Chroma Guard**: an enemy that judges your camouflage.
  - **Same color** as the wall: it never detects you.
  - **Close color** (a neighbour on the wheel, e.g. Orange on a Red wall): it detects you slowly, in 5 s.
  - **Any other color**, or not blended: it detects you in **X = 1.5 s**.

- **Bushes** (Green or Orange): blend in with **B** and you can **keep walking** inside, slowly. Moving inside a bush always rustles: a **fair** noise.

| Your color vs the bush | Normal guards | Chroma Guard |
|---|---|---|
| Same | can't see you | can't see you |
| Close (e.g. Red in Orange) | can't see you through the leaves | detects you slowly |
| Wrong | see you | sees you |

- **Color doors** (Blue, Violet, Yellow): a solid door that slides open only for a chameleon wearing **exactly** its color. Wrong color: the HUD says `Blue door · needs Blue · [Q] color wheel`.
- **Color floors** (Green, Yellow): solid only while you wear their color; otherwise you fall through. They bridge a pit, so you switch color in mid-air.

![Wrong color: the Chroma Guard's cone turns red](docs/screenshots/chroma_wall.png)
![The Blue door stays shut for a Red chameleon](docs/screenshots/door_blocked.png)
![Color floors: the Green one carries a Green chameleon, the Yellow one is ghostly](docs/screenshots/color_floors.png)
![Walking blended in the Green bush: the guard hears the rustle but can't see you](docs/screenshots/bush_green_moving.png)
![Color wheel](docs/screenshots/color_wheel.png)

</details>

<details>
<summary><b>💡 Lighting</b></summary>

- Three guard areas are lit by lamps with wall switches.
- **E** at a switch turns the lights on/off. **F** dims them: 100% → 75% → 50% → 25%. The dim steps are editable in the Tuning menu.
- Dimmer light makes every guard **slower to detect you**: detection time ÷ light level, so 50% = ×2 and 25% = ×4.
- In **full dark** (lights off) no guard can see you.

![Lights switched off: the guard can't detect you](docs/screenshots/lights_off.png)

</details>

<details>
<summary><b>👂 Audio detection</b></summary>

- Every enemy hears you inside a hearing zone that depends on how loud you are. Four levels, quietest first:

| Loudness | Made by | Guard zone |
|---|---|---|
| **Tiny** | each crawling step | 1 m |
| **Small** | blending in/out, crouching down, crouch-walking, climbing a **quiet** wall, the tongue sticking | 2.5 m |
| **Fair** | running, climbing a normal wall, moving inside a bush | 6 m |
| **Big** | jumping, landing after a fall | 11 m |

- Standing still, hanging or staying blended is silent.
- A heard noise adds suspicion, turns the guard toward the sound and shows **?**. Hearing ignores light.
- Zone sizes and suspicion per noise are set per enemy in the Tuning menu's **Hearing** tab. **H** shows every guard's zones.

![A big noise: the guard hears it inside its hearing zone and turns](docs/screenshots/hearing_big_noise.png)

</details>

<details>
<summary><b>🧗 Climbable walls</b></summary>

- Tall rainbow-colored panels on the background.
- **Hold W/↑** at one to grab it. W/S climb, A/D shuffle sideways, and at the top you hop onto the ledge. **Space** jumps off.
- Two types of wall:
  - **Normal** (grip slats): full speed, each climbing move is a **fair** noise.
  - **Quiet** (soft moss pads, tagged *quiet*): each move is only a **small** noise, but you climb at half speed. The Orange (perch) and Green (ledge) walls are quiet.
- They are colored walls, so **B blends you in mid-climb** and the Chroma Guard judges the color.
- Light switches still work while you're on a wall: one is mounted halfway up the ledge's Green wall.
- Level 01 has Blue (start), Orange (to a perch above the color wall), Green (to the ledge) and Indigo (to the overpass).

![Blended into the Green climb wall mid-climb, at the wall-mounted light switch](docs/screenshots/climb_blended_green.png)
![Up the Orange wall onto the perch above the color wall](docs/screenshots/climb_perch.png)

</details>

<details>
<summary><b>👅 Tongue</b></summary>

- **R** or the right mouse button, 7 m reach. Aimed up-forward by default; hold **W** for straight up, **S** for straight ahead.
- It acts on the nearest thing it hits:

| Hit | Effect |
|---|---|
| Ceiling or underside of a platform | Sticks, and you hang like a rope. A/D swing, W/S reel in or out, Space or R let go and keep your momentum |
| Light switch | Turns it on or off. Dimming stays on F |
| Fly | Pulls it in and eats it for its life |
| Guard | Only makes it show **?**. No damage, no suspicion |

- Grapple points: three high beams (over the gap, above the color wall, between the ledge and the overpass) and every platform underside.
- Tongue and climbing values are in the Tuning menu's **Movement** tab.

![Swinging on the tongue from the beam over the gap](docs/screenshots/tongue_swing.png)
![The tongue taps a guard: only a "?"](docs/screenshots/tongue_guard.png)

</details>

<details>
<summary><b>📦 Hiding props, oxygen & life</b></summary>

- Press **E** in reach to get in, and E again to get out. Inside you are invisible to every guard and silent. Getting in or out is a *small* noise.

| Prop | Where | Oxygen timer |
|---|---|---|
| **Trap** | below the ground | small, 4 s |
| **Chest** | on the ground | medium, 8 s |
| **Wardrobe** | against the back wall | big, 15 s |

- When the oxygen timer drops below 0, the chameleon **loses life** (20 per second). At 0 life it passes out and respawns with full life.
- The HUD shows a life bar, plus an oxygen bar while you're hidden.
- **Flies**: buzzing bonus pickups (6 in level 01). Touch or tongue one for **+15 life**. It comes back after 30 s.

![Hiding in the floor trap with no air left: life drops](docs/screenshots/hide_trap_no_air.png)
![Getting into the wardrobe](docs/screenshots/hide_wardrobe_open.png)

</details>

<details>
<summary><b>👁️ Stealth indicator</b></summary>

- Top right, under the life bar: a **Visibility** bar from green to red, with **HIDDEN / LOW / MEDIUM / HIGH**, plus a line like `Light 50% · Color: close, slows the Chroma Guard`.
- **Visibility = light × color camouflage**:
  - **Light**: the light where you stand, with the guards' darkness strength applied. Full dark = 0.
  - **Color**: not blended or a wrong color = ×1; a close color = ×0.3 (the Chroma Guard's 1.5 s ÷ 5 s); a perfect match = ×0.
  - Inside a hiding prop, or crouched in a shadow = HIDDEN.
- Color only fools the Chroma Guard; the breakdown line says so.
- Turn it on or off in the Tuning menu's **Interface** tab (*Show stealth indicator*). The LOW and MEDIUM thresholds are there too.

![Close color on the Red wall: LOW](docs/screenshots/stealth_low_close.png)
![Perfect match: HIDDEN](docs/screenshots/stealth_hidden_match.png)

</details>

<details>
<summary><b>🗺️ Level 01: a route through every element</b></summary>

Numbered signs on the back wall mark nine sections:

1. **Move · jump · climb** (Blue wall, steps, a fly)
2. **Change color → Blue door**
3. **Lights · shadows · hiding · hearing** (Guard 1, the crate, the trap, the Green bush)
4. **Tongue swing over the gap**
5. **Blend · bush · Chroma Guard · perch** (the color walls, the Orange bush, the quiet Orange wall)
6. **Color floors** (Green and Yellow over a pit; the Red wall climbs you back out)
7. **Ledge · quiet wall · Violet door** (the wall switch, the chest, Guard 2)
8. **Overpass · wardrobe · bush** (Guard 3, the Indigo wall)
9. **Yellow door · crawl · exit**

Coordinates are in [docs/game-design.md](docs/game-design.md#level-01-layout-one-route-through-every-element).

</details>

<details>
<summary><b>🕵️ Stealth basics & platforming</b></summary>

- **Stealth**: normal guards with vision cones, sight blocked by walls and crates, and shadow zones you can crouch in to hide.
- **Platforming**: run, variable-height jump, coyote time, jump buffering, crouch, and **crawl** (hold X).
- **Crawling**: the lowest posture (0.7 m). Slow (1.2 m/s), each step is a **tiny** noise, and normal guards see you at only 40% of their range. You can't jump, and you need to crawl to get under the low vent before the exit.

</details>

<details>
<summary><b>⏱️ Level timer & pause</b></summary>

- **Timer**: a countdown at the top centre (4:00 by default). It turns red in the last 30 s.
  - At 0 you get "Time's up!" and go back to the start, with full life and a fresh countdown.
  - Reaching the exit stops it and shows your time.
  - It stops while any menu is open.
- **Pause (P)**: Resume, Restart level, Camera settings, Tuning, Quit game, plus the full controls list. P or Esc resumes.
- The timer's on/off switch, time limit and red warning threshold are in the Tuning menu's **Level** tab.

![Pause screen](docs/screenshots/pause_menu.png)

</details>

<details>
<summary><b>🎛️ Tuning menu (F2)</b></summary>

Live tweaking, organised in tabs, each with an icon. Every change applies at once.

| Tab | What it tunes |
|---|---|
| **Detection** | Guard and Chroma Guard values, such as time to detect (X), close-color time, view distance and angle, suspicion decay, darkness strength and the full-dark threshold |
| **Lighting** | The dim steps (edit any %, **add a new step** or remove one), the darkness when lights are off, and lamp brightness |
| **Hearing** | Zone size and suspicion per loudness for each enemy, the player's step timing, and how hard a landing must be to count as loud |
| **Survival** | Max life, life regen, life per fly, fly respawn time, the trap, chest and wardrobe oxygen timers, and life lost per second without air |
| **Movement** | Climb speeds, tongue reach, aim angle, reel speed, swing push, let-go boost and hit radius |
| **Interface** | *Show stealth indicator* (on/off switch), plus the LOW and MEDIUM visibility thresholds |
| **Level** | *Level timer* (on/off switch), time limit (it restarts the countdown) and the red warning threshold |

Buttons: **Save** (loaded automatically next launch), **Export CSV…**, **Import CSV…** and **Reset tab to defaults**. See [docs/tuning.md](docs/tuning.md).

![Tuning menu with icons, Detection tab](docs/screenshots/tuning_icons_detection.png)
![Tuning menu, Level tab](docs/screenshots/tuning_level.png)
![Tuning menu, Lighting tab](docs/screenshots/tuning_lighting.png)

</details>

<details>
<summary><b>🕹️ Joypad & controls selection</b></summary>

- **Fully playable with a joypad** (Xbox-style names; a PlayStation pad works the same by position). The mapping is in **🎮 Controls** below.
- **Start screen: "Choose your controls"**: **Keyboard & mouse**, **Joypad** or **Auto-detect**. Auto-detect switches to whatever you last touched. The choice is saved, and the pause screen's **Controls** button changes it later.
- **The whole GUI follows the choice**: HUD prompts (`[X] on / off · [Y] dim`), the hint (*Start Pause & controls · R3 Tuning*), the pause screen's controls list, menu hints, the switch labels (*X / Y*) and the crawl sign (*hold LT*).
- **Menus on the pad**: D-pad or stick to move and adjust sliders, A to select, B to go back, and LB / RB to switch Tuning tabs. The color wheel is aimed with the right stick.

![Start screen: choose your controls](docs/screenshots/start_menu.png)
![HUD in joypad mode](docs/screenshots/joypad_hud.png)
![Pause screen with the joypad controls list](docs/screenshots/joypad_pause.png)

</details>

<details>
<summary><b>🖥️ Interface</b></summary>

- **HUD**: grouped on translucent panels.
  - **Top left**: what you're doing ("Visible", "Blended: perfect match on Orange", "Hiding in the trap"…), your color, the light, and short notices for noises or camera changes.
  - **Top centre**: the timer. **Top right**: life, oxygen while hidden, and the stealth indicator.
  - **Bottom**: a prompt when something is in reach (light switch, hiding prop), and the hint *P Pause & controls · F2 Tuning*.
- **Menus** share one theme (`UiTheme`): dark panels with a chameleon-green accent, the same buttons, tabs and sliders.
  The camera and tuning menus open top left; the pause screen is centred, with the full **controls list**.
- Built from the [UX review](docs/ux-review.md) backlog.

![HUD](docs/screenshots/ui_hud_light.png)
![Hiding in the trap: oxygen and HIDDEN](docs/screenshots/ui_hud_hidden_trap.png)

</details>

<details>
<summary><b>🎥 Camera</b></summary>

- **Horizontal-scrolling camera** with look-ahead and a vertical dead zone.
- **Camera settings menu** (Esc): zoom, X/Y/Z angles, lock to the character or to an anchor, reset. Your options are saved.

![Camera settings menu](docs/screenshots/camera_settings_menu.png)

</details>

## Playing

<details>
<summary><b>🎮 Controls</b></summary>

In game, press **P** (or **Start**) to see this list on the pause screen, in your chosen input mode.

| Action | Keyboard & mouse | Joypad (Xbox names) |
|---|---|---|
| Move | A / D or ← / → | Left stick / D-pad |
| Jump | Space, W or ↑ (hold for higher) | A |
| Crouch / crawl | S, ↓ or Ctrl / hold X | Hold B / hold LT |
| Grab a climb wall · climb | Hold W or ↑ · W, S | Left stick up · up / down |
| Tongue (aim up / ahead) | R or right click (W / S) | RT (stick up / down) |
| While hanging: swing · reel · let go | A, D · W, S · Space or R | Stick · stick up/down · A or RT |
| Color wheel | Hold Q, aim with the mouse, release · 1–7 direct | Hold LB, aim with the right stick, release |
| Blend into a wall or bush / step out | B | RB |
| Hide in a prop · light switch on/off | E | X |
| Dim the lights | F | Y |
| Camera settings | Esc | Back |
| Tuning menu | F2 | R3 |
| Pause | P | Start |
| Hearing zones | H | L3 |
| Zoom · camera lock · next anchor | Mouse wheel · C · V | Right stick up / down |
| Menus | Mouse, arrows, Enter, Esc | D-pad / stick, A, B; LB / RB switch tuning tabs |

</details>

<details>
<summary><b>🚀 Getting started</b></summary>

1. Install [Godot 4.7.2](https://godotengine.org/download) (standard build, not .NET).
2. Clone this repo and open `project.godot` in Godot, or run it from the command line:

```powershell
godot --path . --windowed --resolution 1280x720
```

</details>

<details>
<summary><b>⚙️ Launch options (testing & screenshots)</b></summary>

Launch options go after `--`, for example `godot --path . -- --spawn-x=37.5 --color=1 --blend`:

| Option | Effect |
|---|---|
| `--camera-menu` | Open the camera settings on start |
| `--anchor-mode` | Start locked to the first anchor |
| `--color-wheel` | Open the color wheel on start |
| `--spawn-x=<x>` | Start the player at this X (the color wall is at 35.5–47.5) |
| `--spawn-y=<y>` | Start the player at this Y (the chest is on the ledge at x 67, y 3.1) |
| `--color=<i>` | Start wearing color i (0 = Red … 6 = Violet) |
| `--blend` | Blend into the wall at the spawn point |
| `--lights-off` | Start with every light zone off |
| `--lights-dim=<i>` | Start every light zone at dim step i (1 = 75%, 2 = 50%, 3 = 25%) |
| `--tuning-menu` | Open the Tuning menu on start |
| `--tuning-tab=<i>` | Tuning tab i (0 = Detection, 1 = Lighting, 2 = Hearing, 3 = Survival, 4 = Movement, 5 = Interface, 6 = Level) |
| `--pause` | Open the pause screen on start |
| `--hearing-zones` | Show the guards' hearing zones on start |
| `--make-noise=<l>` | Make one noise after 0.6 s (0 tiny, 1 small, 2 fair, 3 big) |
| `--hide` | Get into the hiding prop in reach of the spawn point (trap x 19, chest x 67, wardrobe x 87) |
| `--climb` | Grab the climb wall at the spawn point |
| `--tongue` | Shoot the tongue after 0.4 s (aim with `--hold=climb_up` or `--hold=climb_down`) |
| `--hold=<action>` | Hold an input action from 0.3 s on (e.g. `climb_up`) |
| `--no-guards` | Disable every guard |
| `--default-tuning` | Ignore tuning saved in `user://tuning.cfg` |
| `--skip-start-menu` | Don't show the controls selection screen (it is also skipped headless) |
| `--input=<mode>` | Force prompts to `keyboard`, `joypad` or `auto` for this run (not saved) |
| `--default-camera` | Use default camera options and don't save them |

</details>

## Development

<details>
<summary><b>🧪 Tests</b></summary>

The tests have no dependencies and run headless:

```powershell
godot --headless --path . -s res://tests/unit/camera/camera_rig_test.gd
```

```powershell
godot --headless --path . -s res://tests/unit/color/chroma_detection_test.gd
```

```powershell
godot --headless --path . -s res://tests/unit/color/bush_test.gd
```

```powershell
godot --headless --path . -s res://tests/unit/lighting/lighting_test.gd
```

```powershell
godot --headless --path . -s res://tests/unit/tuning/tuning_store_test.gd
```

```powershell
godot --headless --path . -s res://tests/unit/stealth/hearing_test.gd
```

```powershell
godot --headless --path . -s res://tests/unit/stealth/crawl_test.gd
```

```powershell
godot --headless --path . -s res://tests/unit/hiding/oxygen_test.gd
```

```powershell
godot --headless --path . -s res://tests/unit/climbing/climb_and_fly_test.gd
```

```powershell
godot --headless --path . -s res://tests/unit/climbing/tongue_test.gd
```

```powershell
godot --headless --path . -s res://tests/unit/ui/stealth_meter_test.gd
```

```powershell
godot --headless --path . -s res://tests/integration/tuning/tuning_csv_file_test.gd
```

```powershell
godot --headless --path . -s res://tests/integration/ui/stealth_toggle_test.gd
```

```powershell
godot --headless --path . -s res://tests/unit/level/level_timer_test.gd
```

```powershell
godot --headless --path . -s res://tests/unit/ui/input_glyphs_test.gd
```

```powershell
godot --headless --path . -s res://tests/integration/ui/input_mode_test.gd
```

```powershell
godot --headless --path . -s res://tests/integration/level/pause_timer_test.gd
```

```powershell
godot --headless --path . -s res://tests/unit/color/door_floor_test.gd
```

```powershell
godot --headless --path . -s res://tests/integration/level/door_floor_play_test.gd
```

They cover:
- color distance on the wheel, including Violet wrapping round to Red;
- Chroma Guard detection times for a match, a close color, a wrong color and no blend;
- color wheel segment picking;
- bush cover by color and bush rustling;
- light-scaled detection time (100/75/50/25% and full dark) and overlapping light zones;
- camera follow math and settings clamping;
- the guard vision cone test;
- noise rules (running, crouch-walking, crawling, landing, blended, wall types) and hearing zones;
- oxygen timers per prop and life lost without air;
- climbing speed and top-out, and fly healing;
- tongue aim, target picking and the rope constraint;
- the stealth indicator's visibility rule and tiers, and on/off toggles (also in the real level);
- the level countdown and time format; the timer freezing while paused in the real level;
- input-mode detection, prompt names, every action having a joypad event, and the real level's prompts switching between keyboard and joypad;
- color doors and floors, plus a play test in the real level: the Blue door stops a Red chameleon and lets a Blue one through; a Yellow chameleon falls through the Green floor and a Green one stands on it;
- tuning edits, dim-step add/remove, reset, and the CSV format (comma or semicolon) including a real file round-trip.

</details>

<details>
<summary><b>🗂️ Project layout</b></summary>

```
project.godot
assets/icons/ui/        Tuning menu icons (SVG)
assets/data/            Tuning resources (.tres): camera, player, guards, rainbow palette, lighting, tuning menu tabs
src/core/camera/        CameraRig + CameraSettings
src/core/tuning/        TuningStore, TuningCategory, TuningParam
src/gameplay/player/    Chameleon player controller, scene, Tongue
src/gameplay/color/     ChromaPalette, ColorBox (blendable wall), Bush (walkable cover), ColorDoor, ColorFloor
src/gameplay/climbing/  ClimbWall (climbable ColorBox)
src/gameplay/pickups/   FlyPickup, PickupTuning
src/gameplay/hiding/    HidingSpot (trap, chest, wardrobe), HidingTuning
src/gameplay/lighting/  LightZone, LightSwitch, LightingTuning
src/gameplay/stealth/   Guard, ChromaGuard, ShadowZone, StealthNoise, NoiseRings
src/gameplay/level/     Goal, LevelTimer
src/levels/             Level scenes + level wiring script
src/ui/                 UiTheme (shared style), InputGlyphs, start menu, HUD, pause menu, stealth indicator, color wheel, camera settings menu, tuning menu
tests/unit/             Headless unit tests
tests/integration/      Headless integration tests (file I/O)
docs/                   Design and technical documentation
```

</details>

## Documentation

- [Game design](docs/game-design.md): the concept, mechanics, color and detection rules, and level layout
- [Camera system](docs/camera-system.md): how the rig works, its settings, anchors and tuning
- [Tuning](docs/tuning.md): the Tuning menu, the CSV format and how to add a tab
- [Architecture](docs/architecture.md): scenes, scripts, signals and data flow
- [UX review](docs/ux-review.md): the latest UI review and the UI redo backlog

## License

No license chosen yet. All rights reserved until one is added.
