# Camera System

Files: `src/core/camera/camera_rig.gd`, `src/core/camera/camera_settings.gd`,
`src/ui/camera_settings_menu.gd`, defaults in `assets/data/camera/default_camera_settings.tres`.

## Rig structure

```
CameraRig (Node3D)   ← placed on the focus point, rotated by the X/Y/Z angles
└── Camera3D         ← local position (0, 0, zoom), looking down the rig's −Z
```

Because the camera is offset along the rig's local +Z, changing any angle
**orbits the camera around the focus point**, so the character stays centred.
Rotation uses Godot's default Euler order (YXZ).

| Setting | Meaning | Range |
|---|---|---|
| `zoom` | Distance from the focus point to the camera (m). Lower = closer to the character | `zoom_min` to `zoom_max` (4 to 40) |
| `angle_x` | Pitch. Negative looks down on the character | −89° to 89° |
| `angle_y` | Yaw. 0 = pure side view | −180° to 180° (wraps) |
| `angle_z` | Roll around the view axis | −180° to 180° (wraps) |
| `fov` | Vertical field of view | 10° to 120° (designer only) |
| `lock_mode` | `CHARACTER` or `ANCHOR` | |
| `anchor_index` | Which anchor to hold on (scene-tree order) | |

## Follow mode (lock to character)

Each frame `CameraRig.compute_follow_focus()` (static and unit-tested) does this:

- **X (horizontal scrolling)**: target X plus a look-ahead of
  `look_ahead × clamp(velocity.x / look_ahead_reference_speed, −1, 1)`.
  It eases toward that with rate `horizontal_smoothing`.
- **Y**: the character can move `vertical_dead_zone` metres up or down before
  the camera follows. It then eases toward the edge of the dead zone with rate `vertical_smoothing`.
- Easing is frame-rate independent: `weight = 1 − exp(−rate × delta)`. A rate of 0 snaps instantly.

## Anchor mode (lock to an anchor)

Any `Marker3D` (or other `Node3D`) in the **`camera_anchor` group** is an anchor.
Level 01 has `Start`, `Guard_Ledge` and `Exit` under `CameraAnchors`.
In anchor mode the focus eases to the selected anchor at `anchor_smoothing`.
Zoom and angles still apply, so an anchor can serve as a wide overview shot.

To add an anchor: add a `Marker3D` to the level, put it in the `camera_anchor`
group, and place it where you want the camera to aim.

## Options menu

- Esc toggles it. It **pauses gameplay**. The rig and menu use `PROCESS_MODE_ALWAYS`, so changes preview live.
- Sliders write to `CameraRig.settings` and call `notify_settings_changed()`, which clamps the values and emits `settings_changed`.
  The menu and the HUD listen to that signal, so mouse-wheel zoom and the C/V shortcuts also update the menu.
- When the menu closes, the player-facing keys (`zoom`, the three angles, `lock_mode` and `anchor_index`) are saved to
  `user://camera_settings.cfg`. **Reset to defaults** restores them from the `.tres`.

## Tuning knobs (designer, in the `.tres`)

`focus_height_offset`, `look_ahead`, `look_ahead_reference_speed`,
`horizontal_smoothing`, `vertical_smoothing`, `vertical_dead_zone`,
`anchor_smoothing`, `zoom_min`, `zoom_max`, `zoom_step`, `fov`.
