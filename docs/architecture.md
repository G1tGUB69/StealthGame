# Architecture

## Principles

- **Data-driven**: every gameplay value is in a `Resource` (`.tres`) under `assets/data/`.
- **Signals, not references, from gameplay to UI**: the HUD, the color wheel and the camera menu listen to signals and own no game state.
  The level script forwards `ColorWheel.color_chosen` to `Player.set_color_index`.
- **Injection over singletons**: there are no autoloads. The level script wires its nodes together.
- **Pure, testable logic**: these static or pure functions are covered by `tests/unit/`:
  - `CameraRig.compute_follow_focus`
  - `Guard.is_in_view_cone`
  - `ChromaPalette.distance`
  - `ChromaGuardTuning.detection_time_for`
  - `ColorWheel.index_for_offset`

## Scene tree (level_01.tscn)

```
Level01 (level.gd)
├── WorldEnvironment, Sun
├── Geometry           CSGBox3D platforms, walls, crate (collision layer 1 = world)
├── ShadowZones        ShadowZone areas (mask 2 = player)
├── ColorWall          7 ColorBox areas (one per rainbow color)
├── Guards             guard.tscn ×3 + chroma_guard.tscn (group "guard")
├── CameraAnchors      Marker3D nodes (group "camera_anchor")
├── Goal               Goal area
├── Player             player.tscn (CharacterBody3D, layer 2, Z axis locked, chameleon visual)
├── CameraRig          CameraRig → Camera3D (target = Player)
├── Hud                CanvasLayer
├── CameraSettingsMenu CanvasLayer (layer 10)
└── ColorWheel         CanvasLayer (layer 5)
```

## Classes

| Class | File | Responsibility |
|---|---|---|
| `Player` | `src/gameplay/player/player.gd` | Movement, crouch, shadow count, color, blending, respawn |
| `PlayerTuning` | `src/gameplay/player/player_tuning.gd` | Movement and blend data |
| `ChromaPalette` | `src/gameplay/color/chroma_palette.gd` | Named colors and the distance rule (named so it doesn't clash with Godot's built-in `ColorPalette`) |
| `ColorBox` | `src/gameplay/color/color_box.gd` | Colored wall panel, a reach trigger and a label |
| `Guard` | `src/gameplay/stealth/guard.gd` | Patrol, sight check, suspicion, cone. The virtual `current_detection_time()` sets how fast it detects |
| `ChromaGuard` | `src/gameplay/stealth/chroma_guard.gd` | Overrides `current_detection_time()` using the player's blend color distance |
| `GuardTuning` / `ChromaGuardTuning` | `src/gameplay/stealth/` | Guard data. The Chroma version adds the close-color rules |
| `ShadowZone` | `src/gameplay/stealth/shadow_zone.gd` | Dark area. Crouching inside it hides the player |
| `Goal` | `src/gameplay/level/goal.gd` | Level exit trigger |
| `CameraRig` / `CameraSettings` | `src/core/camera/` | Camera focus, view and persistence |
| `ColorWheel` | `src/ui/color_wheel.gd` | Radial picker, slow motion, keys 1–7 |
| `CameraSettingsMenu` | `src/ui/camera_settings_menu.gd` | Camera options UI and pausing |
| `Hud` | `src/ui/hud.gd` | Status, color swatch, blend quality, camera mode, messages |

## Signals

| Emitter | Signal | Listener → effect |
|---|---|---|
| `ColorWheel` | `color_chosen(index)` | level → `Player.set_color_index` |
| `Player` | `color_changed`, `blend_changed`, `blend_failed` | HUD swatch, blend status, hint message |
| `Player` | `hidden_changed`, `crouch_changed` | HUD status |
| `Player` | `respawned` | `CameraRig.snap_to_focus()` |
| `Guard` / `ChromaGuard` | `player_spotted` | level → HUD "SPOTTED!", `Player.respawn()` |
| `CameraRig` | `settings_changed` | menu sync, HUD camera label |
| `Goal` | `reached` | level → HUD "Level complete!" |

## Physics layers

| Layer | Name | Used by |
|---|---|---|
| 1 | world | CSG geometry. It also blocks the guards' line of sight |
| 2 | player | Player body. Shadow zones, color boxes and the goal detect it |

## Engine notes

- Godot 4.7.2, Forward+, **Jolt Physics** set explicitly in `project.godot`.
- `run/main_scene` = `res://src/levels/level_01.tscn`.
- `docs/.gdignore` stops Godot from importing the documentation screenshots.
