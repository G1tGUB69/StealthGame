# Chroma Chameleon

A 2.5D side-scrolling stealth platformer prototype built with **Godot 4.7.2** (GDScript).
You play a chameleon who changes color with a rainbow wheel and blends into colored walls
to slip past guards. The world is 3D, gameplay is locked to the X/Y plane, and a configurable
horizontal-scrolling camera can be zoomed, rotated on all three axes, and locked either to the
character or to fixed anchors.

![Blended into the orange wall: the Chroma Guard can't see you](docs/screenshots/blended_match.png)
![Wrong color: the Chroma Guard's cone turns red](docs/screenshots/chroma_wall.png)
![Color wheel](docs/screenshots/color_wheel.png)
![Lights switched off: the guard can't detect you](docs/screenshots/lights_off.png)
![A big noise: the guard hears it inside its hearing zone and turns](docs/screenshots/hearing_big_noise.png)
![Hiding in the floor trap with no air left: life drops](docs/screenshots/hide_trap_no_air.png)
![Getting into the wardrobe](docs/screenshots/hide_wardrobe_open.png)
![Blended into the Green climb wall mid-climb, at the wall-mounted light switch](docs/screenshots/climb_blended_green.png)
![Up the Orange wall onto the perch above the color wall](docs/screenshots/climb_perch.png)
![Swinging on the tongue from the beam over the gap](docs/screenshots/tongue_swing.png)
![The tongue taps a guard: only a "?"](docs/screenshots/tongue_guard.png)
![Camera settings menu](docs/screenshots/camera_settings_menu.png)
![Tuning menu, Detection tab](docs/screenshots/tuning_detection.png)
![Tuning menu, Lighting tab](docs/screenshots/tuning_lighting.png)

## Features

- **Chameleon camouflage**
  - **Color wheel** (hold Q): choose one of the 7 rainbow colors. Time slows while the wheel is open. Keys 1–7 pick a color directly.
  - **Color wall**: 7 colored boxes along the ground, one per rainbow color.
  - **Blend (B)**: press B while touching a box to blend into the wall. Press B again, move or jump to step out.
- **Chroma Guard**: a new enemy that judges your camouflage.
  - **Same color** as the wall: it never detects you.
  - **Close color** (a neighbour on the wheel, e.g. Orange on a Red wall): it detects you slowly, in 5 s.
  - **Any other color**, or not blended: it detects you in **X = 1.5 s**.
- **Lighting**: three guard areas are lit by lamps with wall switches.
  - **E** at a switch turns the lights on/off. **F** dims them: 100% → 75% → 50% → 25%.
  - Dimmer light makes every guard **slower to detect you**: detection time ÷ light level, so 50% = ×2 and 25% = ×4.
  - In **full dark** (lights off) no guard can detect you.
- **Audio detection**: every enemy hears you inside a hearing zone that depends on how loud you are.
  - **Big** noise: jumping, or landing after a fall. **Fair** noise: every running step.
  - **Small** noise: blending in or out, crouching down, and every crouch-walking step. Standing still or staying blended is silent.
  - A heard noise adds suspicion, turns the guard toward the sound and shows **?**. Hearing ignores light.
  - Zone sizes and suspicion per noise are set per enemy in the Tuning menu's **Hearing** tab. **H** shows every guard's zones.
- **Climbable walls**: tall rainbow-colored panels on the background.
  - **Hold W/↑** at one to grab it. W/S climb, A/D shuffle sideways, and at the top you hop onto the ledge. **Space** jumps off.
  - Every climbing move is a *small* noise. They are colored walls, so **B blends you in mid-climb** and the Chroma Guard judges the color.
  - Light switches still work while you're on a wall: one is mounted halfway up the ledge's Green wall.
  - Level 01 has Blue (start), Orange (to a new perch above the color wall), Green (to the ledge) and Indigo (to the overpass).
- **Tongue** (R or right mouse button), 7 m reach. Aimed up-forward by default; hold **W** for straight up, **S** for straight ahead.
  - **Ceiling or the underside of a platform**: it sticks and you hang like a rope. A/D swing, W/S reel in or out, Space or R let go and keep your momentum.
    Three high beams (over the gap, above the color wall, between the ledge and the overpass) and every platform underside are grapple points.
  - **Light switch**: turns it on or off (dimming stays on F).
  - **Fly**: pulls it in and eats it for its life.
  - **Guard**: only makes it show **?**. No damage and no suspicion.
  - Sticking to a ceiling is a *small* noise. Tongue and climbing values are in the Tuning menu's **Movement** tab.
- **Flies**: buzzing bonus pickups (6 in level 01). Touch one for **+15 life**. It comes back after 30 s. Both values are in the Tuning menu (Survival tab → Flies).
- **Hiding props**: press **E** in reach to get in, and E again to get out. Inside you are invisible to every guard and silent. Getting in or out is a *small* noise.
  - **Trap** below the ground: small oxygen (4 s). **Chest** on the ground: medium (8 s). **Wardrobe** against the back wall: big (15 s).
  - When the oxygen timer drops below 0, the chameleon **loses life** (20 per second). At 0 life it passes out and respawns with full life.
  - The HUD shows a life bar, plus an oxygen bar while you're hidden.
- **Stealth**: normal guards with vision cones, sight blocked by walls and crates, crouching inside shadow zones to hide.
- **Platforming**: run, variable-height jump, coyote time, jump buffering, crouch.
- **Tuning menu** (F2): live tweaking, organised in tabs.
  - **Detection**: the guard and Chroma Guard values, such as time to detect (X), close-color time, view distance and angle, suspicion decay, darkness strength and the full-dark threshold.
  - **Hearing**: zone size and suspicion per loudness for each enemy, plus the player's step timing and how hard a landing must be to count as loud.
  - **Movement**: climb speeds, tongue reach, aim angle, reel speed, swing push, let-go boost and hit radius.
  - **Survival**: max life, life regen, life per fly, fly respawn time, the trap, chest and wardrobe oxygen timers, and life lost per second without air.
  - **Lighting**: the dim steps. Edit any %, **add a new dim step** or remove one. Also the darkness when lights are off, and lamp brightness.
  - **Save** (loaded automatically next launch), **Export CSV…**, **Import CSV…**, **Reset tab to defaults**.
- **Horizontal-scrolling camera** with look-ahead and a vertical dead zone.
- **Camera settings menu** (Esc): zoom, X/Y/Z angles, lock to the character or to an anchor, reset. Your options are saved.

## Controls

| Action | Keys |
|---|---|
| Move | A / D or ← / → |
| Jump | Space, W or ↑ (hold for higher) |
| Crouch | S, ↓ or Ctrl |
| Color wheel | Hold Q, aim with the mouse, release (or click) |
| Pick color directly | 1–7 (Red … Violet) |
| Blend into wall / step out | B |
| Grab a climb wall / climb up, down | Hold W or ↑ / W, S |
| Tongue: shoot / let go (aim: W up, S ahead) | R or right mouse button |
| While hanging: swing / reel in, out / let go | A, D / W, S / Space or R |
| Get in / out of a trap, chest or wardrobe (in reach) | E |
| Light switch on/off (at a switch) | E |
| Dim light 100/75/50/25% (at a switch) | F |
| Camera settings menu | Esc |
| Tuning menu | F2 |
| Show/hide guards' hearing zones | H |
| Zoom | Mouse wheel |
| Toggle lock character/anchor | C |
| Next anchor | V |

## Getting started

1. Install [Godot 4.7.2](https://godotengine.org/download) (standard build, not .NET).
2. Clone this repo and open `project.godot` in Godot, or run it from the command line:

```powershell
godot --path . --windowed --resolution 1280x720
```

Launch options go after `--`, for example `godot --path . -- --spawn-x=37.5 --color=1 --blend`:

| Option | Effect |
|---|---|
| `--camera-menu` | Open the camera settings on start |
| `--anchor-mode` | Start locked to the first anchor |
| `--color-wheel` | Open the color wheel on start |
| `--spawn-x=<x>` | Start the player at this X (the color wall is at 35.5–47.5) |
| `--color=<i>` | Start wearing color i (0 = Red … 6 = Violet) |
| `--blend` | Blend into the wall at the spawn point |
| `--lights-off` | Start with every light zone off |
| `--lights-dim=<i>` | Start every light zone at dim step i (1 = 75%, 2 = 50%, 3 = 25%) |
| `--tuning-menu` | Open the Tuning menu on start |
| `--tuning-tab=<i>` | Tuning tab i (0 = Detection, 1 = Lighting, 2 = Hearing, 3 = Survival, 4 = Movement) |
| `--hearing-zones` | Show the guards' hearing zones on start |
| `--make-noise=<l>` | Make one noise after 0.6 s (0 small, 1 fair, 2 big). For tests and screenshots |
| `--spawn-y=<y>` | Start the player at this Y (the chest is on the ledge at x 57, y 3.1) |
| `--hide` | Get into the hiding prop in reach of the spawn point (trap x 19, chest x 57, wardrobe x 77) |
| `--climb` | Grab the climb wall at the spawn point |
| `--hold=<action>` | Hold an input action from 0.3 s on (e.g. `climb_up`). For automated checks |
| `--tongue` | Shoot the tongue after 0.4 s (aim with `--hold=climb_up` or `--hold=climb_down`) |
| `--no-guards` | Disable every guard. For automated movement checks |
| `--default-tuning` | Ignore tuning saved in `user://tuning.cfg` |
| `--default-camera` | Use default camera options and don't save them (for screenshots) |

## Tests

The tests have no dependencies and run headless:

```powershell
godot --headless --path . -s res://tests/unit/camera/camera_rig_test.gd
```

```powershell
godot --headless --path . -s res://tests/unit/color/chroma_detection_test.gd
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
godot --headless --path . -s res://tests/unit/hiding/oxygen_test.gd
```

```powershell
godot --headless --path . -s res://tests/unit/climbing/climb_and_fly_test.gd
```

```powershell
godot --headless --path . -s res://tests/unit/climbing/tongue_test.gd
```

```powershell
godot --headless --path . -s res://tests/integration/tuning/tuning_csv_file_test.gd
```

They cover:
- color distance on the wheel, including Violet wrapping round to Red;
- Chroma Guard detection times for a match, a close color, a wrong color and no blend;
- color wheel segment picking;
- light-scaled detection time (100/75/50/25% and full dark) and overlapping light zones;
- camera follow math and settings clamping;
- the guard vision cone test;
- noise rules (running, crouch-walking, landing, blended) and hearing zones;
- oxygen timers per prop and life lost without air;
- climbing speed and top-out, and fly healing;
- tongue aim, target picking and the rope constraint;
- tuning edits, dim-step add/remove, reset, and the CSV format (comma or semicolon) including a real file round-trip.

## Project layout

```
project.godot
assets/data/            Tuning resources (.tres): camera, player, guards, rainbow palette, lighting, tuning menu tabs
src/core/camera/        CameraRig + CameraSettings
src/core/tuning/        TuningStore, TuningCategory, TuningParam
src/gameplay/player/    Chameleon player controller and scene
src/gameplay/color/     ChromaPalette, ColorBox (blendable wall)
src/gameplay/climbing/  ClimbWall (climbable ColorBox)
src/gameplay/pickups/   FlyPickup, PickupTuning
src/gameplay/hiding/    HidingSpot (trap, chest, wardrobe), HidingTuning
src/gameplay/lighting/  LightZone, LightSwitch, LightingTuning
src/gameplay/stealth/   Guard, ChromaGuard, ShadowZone, StealthNoise, NoiseRings
src/gameplay/level/     Goal
src/levels/             Level scenes + level wiring script
src/ui/                 HUD, color wheel, camera settings menu, tuning menu
tests/unit/             Headless unit tests
tests/integration/      Headless integration tests (file I/O)
docs/                   Design and technical documentation
```

## Documentation

- [Game design](docs/game-design.md): the concept, mechanics, color and detection rules, and level layout
- [Camera system](docs/camera-system.md): how the rig works, its settings, anchors and tuning
- [Tuning](docs/tuning.md): the Tuning menu, the CSV format and how to add a tab
- [Architecture](docs/architecture.md): scenes, scripts, signals and data flow

## License

No license chosen yet. All rights reserved until one is added.
