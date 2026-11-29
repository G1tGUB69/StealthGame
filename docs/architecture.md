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
  - `Guard.detection_time_in_light`
  - `LightZone.combined_level`
  - `Player.footstep_loudness`, `Player.is_loud_landing`
  - `HidingTuning.step_oxygen`, `HidingTuning.oxygen_for`
  - `Tongue.aim_direction`, `Tongue.hit_distance`, `Tongue.constrain_to_rope`
  - `StealthMeter.compute_visibility`, `StealthMeter.tier_of`
  - `Guard.can_hear`, `GuardTuning.hearing_radius_for` / `hearing_suspicion_for`

## Scene tree (level_01.tscn)

```
Level01 (level.gd)
├── WorldEnvironment, Sun
├── Geometry           CSGBox3D platforms, walls, crate (collision layer 1 = world)
├── ShadowZones        ShadowZone areas (mask 2 = player)
├── ColorWall          7 ColorBox areas (one per rainbow color)
├── Lights             LightZone ×3 (lamp, OmniLight3D, darkness overlay)
├── Switches           LightSwitch ×3 (target_paths → zones)
├── ColorDoors         ColorDoor ×3 (Blue, Violet, Yellow)
├── ColorFloors        ColorFloor ×2 (Green, Yellow) over the pit
├── Signs              Label3D ×9 (section numbers)
├── Bushes             Bush ×4 (Green, Orange)
├── ClimbWalls         ClimbWall ×4 (Blue, Orange, Green, Indigo)
├── Flies              FlyPickup ×6
├── HidingSpots        HidingSpot ×3 (Trap, Chest, Wardrobe)
├── Guards             guard.tscn ×3 + chroma_guard.tscn (group "guard")
├── CameraAnchors      Marker3D nodes (group "camera_anchor")
├── NoiseRings         expanding rings for player noises
├── Goal               Goal area
├── Player             player.tscn (CharacterBody3D, layer 2, Z axis locked, chameleon visual)
├── CameraRig          CameraRig → Camera3D (target = Player)
├── Hud                CanvasLayer
├── CameraSettingsMenu CanvasLayer (layer 10)
├── ColorWheel         CanvasLayer (layer 5)
├── InputGlyphs        Node (input mode and prompt names)
├── StartMenu          CanvasLayer (layer 13)
└── TuningMenu         CanvasLayer (layer 11)
```

## Classes

| Class | File | Responsibility |
|---|---|---|
| `Player` | `src/gameplay/player/player.gd` | Movement, crouch, shadow count, color, blending, respawn |
| `PlayerTuning` | `src/gameplay/player/player_tuning.gd` | Movement and blend data |
| `ChromaPalette` | `src/gameplay/color/chroma_palette.gd` | Named colors and the distance rule (named so it doesn't clash with Godot's built-in `ColorPalette`) |
| `ColorBox` | `src/gameplay/color/color_box.gd` | Colored wall panel, a reach trigger and a label |
| `Guard` | `src/gameplay/stealth/guard.gd` | Patrol, sight check, suspicion, cone. `current_detection_time()` (virtual) is then scaled by the light via `detection_time_in_light()` |
| `ChromaGuard` | `src/gameplay/stealth/chroma_guard.gd` | Overrides `current_detection_time()` using the player's blend color distance |
| `GuardTuning` / `ChromaGuardTuning` | `src/gameplay/stealth/` | Guard data. The Chroma version adds the close-color rules |
| `LightZone` | `src/gameplay/lighting/light_zone.gd` | Lit area: on/off, dim steps, lamp, darkness overlay |
| `LightSwitch` | `src/gameplay/lighting/light_switch.gd` | Controls zones (E toggles, F dims). Indicator light |
| `LightingTuning` | `src/gameplay/lighting/lighting_tuning.gd` | Dim steps, outdoor light level, overlay and lamp values |
| `Tongue` | `src/gameplay/player/tongue.gd` | Tongue visual, plus pure `aim_direction`, `hit_distance` and `constrain_to_rope` |
| `ColorDoor` / `ColorDoorTuning` | `src/gameplay/color/` | Solid door that opens for the matching color. Pure `can_open`, `step_progress` |
| `ColorFloor` | `src/gameplay/color/color_floor.gd` | Slab solid only for the matching color (physics layer 3). Pure `is_solid_for` |
| `Bush` | `src/gameplay/color/bush.gd` | A walkable ColorBox (Green/Orange foliage). Pure `hides_from_all`, `covers_from_normal_guards` |
| `ClimbWall` | `src/gameplay/climbing/climb_wall.gd` | A climbable ColorBox: grip slats, top height, exit side |
| `FlyPickup` | `src/gameplay/pickups/fly_pickup.gd` | Bobbing fly. Heals on touch, respawns after a delay |
| `PickupTuning` | `src/gameplay/pickups/pickup_tuning.gd` | Fly life and respawn. Pure `heal()` |
| `HidingSpot` | `src/gameplay/hiding/hiding_spot.gd` | Trap, chest or wardrobe: builds its prop, reach trigger and open/close animation |
| `HidingTuning` | `src/gameplay/hiding/hiding_tuning.gd` | Oxygen per prop, suffocation damage, pure `step_oxygen()` |
| `StealthNoise` | `src/gameplay/stealth/stealth_noise.gd` | `Loudness` enum: SMALL / FAIR / BIG (named so it doesn't clash with Godot's built-in `Noise`) |
| `NoiseRings` | `src/gameplay/stealth/noise_rings.gd` | Noise ring visuals |
| `ShadowZone` | `src/gameplay/stealth/shadow_zone.gd` | Dark area. Crouching inside it hides the player |
| `Goal` | `src/gameplay/level/goal.gd` | Level exit trigger |
| `CameraRig` / `CameraSettings` | `src/core/camera/` | Camera focus, view and persistence |
| `ColorWheel` | `src/ui/color_wheel.gd` | Radial picker, slow motion, keys 1–7 |
| `CameraSettingsMenu` | `src/ui/camera_settings_menu.gd` | Camera options UI and pausing |
| `TuningStore` | `src/core/tuning/tuning_store.gd` | Live edits of the registered tuning resources. Save/load, CSV export/import, reset |
| `TuningCategory` / `TuningParam` | `src/core/tuning/` | Tab and slider definitions: Detection, Lighting, Hearing, Survival (data in `assets/data/tuning/*.tres`) |
| `TuningMenu` | `src/ui/tuning_menu.gd` | Tabbed tweaking UI, list editor for dim steps, file dialogs |
| `StealthMeter` | `src/ui/stealth_meter.gd` | Visibility bar and breakdown. Pure `compute_visibility`, `tier_of`, `close_color_factor` |
| `HudTuning` | `src/ui/hud_tuning.gd` | Interface options: stealth indicator on/off and thresholds |
| `LevelTimer` / `LevelTimerTuning` | `src/gameplay/level/` | Countdown, `expired` signal. Pure `step_countdown`, `format_time` |
| `PauseMenu` | `src/ui/pause_menu.gd` | P pause screen. Emits one signal per button; the level acts on them |
| `UiTheme` | `src/ui/ui_theme.gd` | Shared menu theme (panels, buttons, tabs, sliders, focus), `hud_panel()` backing panels, `header()` |
| `InputGlyphs` | `src/ui/input_glyphs.gd` | Keyboard vs joypad mode (Auto / Keyboard / Joypad, saved to `user://input.cfg`), and the on-screen name of each action. `mode_changed` drives every prompt |
| `StartMenu` | `src/ui/start_menu.gd` | Launch screen: choose the controls. Pauses until a choice is made; skipped headless |
| `Hud` | `src/ui/hud.gd` | HUD panels: status (state, color, light, notices), timer, life/oxygen/visibility, context prompt, hint, centre messages |

## Signals

| Emitter | Signal | Listener → effect |
|---|---|---|
| `ColorWheel` | `color_chosen(index)` | level → `Player.set_color_index` |
| `Player` | `color_changed`, `blend_changed`, `blend_failed` | HUD swatch, blend status, hint message |
| `Player` | `hidden_changed`, `crouch_changed` | HUD status |
| `Player` | `light_level_changed`, `switch_in_reach_changed` | HUD light readout, switch prompt |
| `LightZone` | `light_changed(level)` | LightSwitch indicator |
| `Player` | `noise_made(position, loudness)` | level → each `Guard.hear_noise()`, `NoiseRings.spawn()`, `Hud.show_noise()` |
| `Guard` | `heard_noise(guard, loudness)` | (available for audio/VFX hooks) |
| `Player` | `hiding_changed`, `hiding_in_reach_changed`, `oxygen_changed`, `life_changed` | HUD status, prompt, oxygen and life bars |
| `Player` | `died` | level → "Out of air!", `respawn()`, `restore_life()` |
| `Player` | `climbing_changed`, `swinging_changed`, `healed` | HUD status |
| `Player` | `tongue_used(kind)` | (available for audio/VFX hooks) |
| `FlyPickup` | `eaten` | level → "Yum! +15 life" |
| `Player` | `respawned` | `CameraRig.snap_to_focus()` |
| `Guard` / `ChromaGuard` | `player_spotted` | level → HUD "SPOTTED!", `Player.respawn()` |
| `CameraRig` | `settings_changed` | menu sync, HUD camera label |
| `GuardTuning` / `ChromaGuardTuning` | `changed` (emitted by TuningStore) | every guard rebuilds its vision cone |
| `LightingTuning` | `changed` | every LightZone clamps its dim step and re-applies |
| `LevelTimer` | `ticked`, `expired` | HUD timer; level → "Time's up!", respawn, restart |
| `PauseMenu` | `restart_requested`, `camera_requested`, `tuning_requested`, `quit_requested` | level → reload scene, open a menu, quit |
| `Goal` | `reached` | level → HUD "Level complete!" |

## Physics layers

| Layer | Name | Used by |
|---|---|---|
| 1 | world | CSG geometry. It also blocks the guards' line of sight |
| 2 | player | Player body. Shadow zones, color boxes, light zones, switches, doors and the goal detect it |
| 3 | color_floor | Color floors while solid. Only the player collides with this layer (mask 1 + 3) |

## Engine notes

- Godot 4.7.2, Forward+, **Jolt Physics** set explicitly in `project.godot`.
- `run/main_scene` = `res://src/levels/level_01.tscn`.
- `docs/.gdignore` stops Godot from importing the documentation screenshots.
