# Architecture

## Principles

- **Data-driven**: every gameplay value is in a `Resource` (`.tres`) under `assets/data/`.
- **Signals, not references, from gameplay to UI**: the HUD and menu listen to signals and own no game state.
- **Injection over singletons**: there are no autoloads. The level script wires its nodes together.
- **Pure, testable math**: the follow step (`CameraRig.compute_follow_focus`) and the cone test
  (`Guard.is_in_view_cone`) are static functions covered by `tests/unit/camera/camera_rig_test.gd`.

## Scene tree (level_01.tscn)

```
Level01 (level.gd)
├── WorldEnvironment, Sun
├── Geometry          CSGBox3D platforms, walls, crate (collision layer 1 = world)
├── ShadowZones       ShadowZone areas (mask 2 = player)
├── Guards            guard.tscn instances (group "guard")
├── CameraAnchors     Marker3D nodes (group "camera_anchor")
├── Goal              Goal area
├── Player            player.tscn (CharacterBody3D, layer 2, Z axis locked)
├── CameraRig         CameraRig → Camera3D (target = Player)
├── Hud               CanvasLayer
└── CameraSettingsMenu CanvasLayer (layer 10)
```

## Classes

| Class | File | Responsibility |
|---|---|---|
| `Player` | `src/gameplay/player/player.gd` | Movement, crouch, shadow count, respawn |
| `PlayerTuning` | `src/gameplay/player/player_tuning.gd` | Movement data |
| `Guard` | `src/gameplay/stealth/guard.gd` | Patrol, sight check, suspicion, cone visual |
| `GuardTuning` | `src/gameplay/stealth/guard_tuning.gd` | Guard data |
| `ShadowZone` | `src/gameplay/stealth/shadow_zone.gd` | Builds its own box, tells the player when they enter or leave |
| `Goal` | `src/gameplay/level/goal.gd` | Level exit trigger |
| `CameraRig` | `src/core/camera/camera_rig.gd` | Focus tracking, view transform, anchors, persistence |
| `CameraSettings` | `src/core/camera/camera_settings.gd` | Camera data, clamping, save and load |
| `CameraSettingsMenu` | `src/ui/camera_settings_menu.gd` | Options UI and pausing |
| `Hud` | `src/ui/hud.gd` | Status, camera mode, messages |

## Signals

| Emitter | Signal | Listener → effect |
|---|---|---|
| `Guard` | `player_spotted` | level → HUD "SPOTTED!", `Player.respawn()` |
| `Player` | `respawned` | `CameraRig.snap_to_focus()` |
| `Player` | `hidden_changed`, `crouch_changed` | HUD status |
| `CameraRig` | `settings_changed` | menu sync, HUD camera label |
| `Goal` | `reached` | level → HUD "Level complete!" |

## Physics layers

| Layer | Name | Used by |
|---|---|---|
| 1 | world | CSG geometry. It also blocks the guards' line of sight |
| 2 | player | Player body. Shadow zones and the goal detect it |

## Engine notes

- Godot 4.7.2, Forward+, **Jolt Physics** set explicitly in `project.godot`.
- `run/main_scene` = `res://src/levels/level_01.tscn`.
