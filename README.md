# Stealth Platformer

A 2.5D side-scrolling stealth platformer prototype built with **Godot 4.7.2** (GDScript).
The world is 3D, gameplay is locked to the X/Y plane, and a configurable
horizontal-scrolling camera can be zoomed, rotated on all three axes, and locked
either to the character or to fixed anchors.

![Follow camera](docs/screenshots/follow_camera.png)
![Camera settings menu](docs/screenshots/camera_settings_menu.png)

## Features

- **Platforming**: run, variable-height jump, coyote time, jump buffering, crouch (blocked under low ceilings).
- **Stealth**: patrolling guards with vision cones. Their sight is blocked by walls and crates. Crouching shortens their view range, and crouching inside a shadow zone hides you completely. A guard that sees you long enough sends you back to the start.
- **Horizontal-scrolling camera** with look-ahead and a vertical dead zone.
- **Camera settings menu** (Esc):
  - Zoom (distance to the character)
  - X angle (pitch), Y angle (yaw), Z angle (roll)
  - Lock to character / lock to an anchor (with anchor picker)
  - Reset to defaults. Your options are saved to `user://camera_settings.cfg`.

## Controls

| Action | Keys |
|---|---|
| Move | A / D or ← / → |
| Jump | Space, W or ↑ (hold for higher) |
| Crouch | S, ↓ or Ctrl |
| Camera settings menu | Esc |
| Zoom | Mouse wheel |
| Toggle lock character/anchor | C |
| Next anchor | V |

## Getting started

1. Install [Godot 4.7.2](https://godotengine.org/download) (standard build, not .NET).
2. Clone this repo and open `project.godot` in Godot, or run it from the command line:

```powershell
godot --path . --windowed --resolution 1280x720
```

Launch options (after `--`):

```powershell
godot --path . -- --camera-menu --anchor-mode
```

- `--camera-menu` opens the camera settings on start
- `--anchor-mode` starts locked to the first anchor

## Tests

The tests have no dependencies and run headless:

```powershell
godot --headless --path . -s res://tests/unit/camera/camera_rig_test.gd
```

They cover the camera follow and dead-zone math, settings clamping and wrapping, and the guard vision cone test.

## Project layout

```
project.godot
assets/data/            Tuning resources (.tres): camera, player, guards
src/core/camera/        CameraRig + CameraSettings
src/gameplay/player/    Player controller and scene
src/gameplay/stealth/   Guard, ShadowZone
src/gameplay/level/     Goal
src/levels/             Level scenes + level wiring script
src/ui/                 HUD, camera settings menu
tests/unit/             Headless unit tests
docs/                   Design and technical documentation
```

## Documentation

- [Game design](docs/game-design.md): the concept, core loop, mechanics and level layout
- [Camera system](docs/camera-system.md): how the rig works, its settings, anchors and tuning
- [Architecture](docs/architecture.md): scenes, scripts, signals and data flow

## License

No license chosen yet. All rights reserved until one is added.
