# Tuning Menu

Press **F2** in game. The game pauses and a tabbed panel opens. Every change
applies **live** to the shared tuning resources, so all guards and lights react at once.
Vision cones are rebuilt as you drag.

## Tabs

### Detection
| Group | Setting | Property | Range |
|---|---|---|---|
| Guard | Time to detect | `guard.detection_time` | 0.1 to 5 s |
| Guard | View distance | `guard.view_distance` | 2 to 20 m |
| Guard | View half-angle | `guard.view_half_angle_deg` | 5 to 90° |
| Guard | Range vs crouching | `guard.crouch_view_multiplier` | 0 to 1 × |
| Guard | Suspicion decay | `guard.suspicion_decay_rate` | 0 to 3 /s |
| Guard | Darkness strength | `guard.light_exponent` | 0 to 3 |
| Guard | Full-dark threshold | `guard.dark_threshold` | 0 to 0.5 |
| Chroma Guard | Time to detect (X) | `chroma_guard.detection_time` | 0.1 to 5 s |
| Chroma Guard | Close-color time | `chroma_guard.close_detection_time` | 0.5 to 20 s |
| Chroma Guard | Close-color range | `chroma_guard.close_max_distance` | 0 to 3 steps |
| Chroma Guard | View distance, half-angle, suspicion decay, darkness strength, full-dark threshold | same as Guard | |

### Lighting
| Group | Setting | Property | Notes |
|---|---|---|---|
| Light switches | Dim step 1…n | `lighting.dim_levels` | A list. Edit each %, **+ Add dim step** (new steps start at 60%), or ✕ to remove one (at least 1 remains). New steps are sorted from brightest to dimmest. **F** at a switch cycles through this list. |
| Look | Darkness when off | `lighting.darkness_alpha` | Opacity of the dark overlay at 0% |
| Look | Lamp brightness | `lighting.lamp_energy` | Lamp energy at 100% |

### Hearing
| Group | Setting | Property | Range |
|---|---|---|---|
| Guard / Chroma Guard | Zone size, small / fair / big noise | `<enemy>.hearing_radius_small/fair/big` | 0 to 20 / 25 / 30 m |
| Guard / Chroma Guard | Suspicion per small / fair / big noise | `<enemy>.hearing_suspicion_small/fair/big` | 0 to 1 |
| Player noise | Time between running steps | `player.run_step_interval` | 0.1 to 1 s |
| Player noise | Time between crouch steps | `player.crouch_step_interval` | 0.1 to 2 s |
| Player noise | Fall speed for loud landing | `player.landing_noise_min_speed` | 0 to 25 m/s |
| Guard / Chroma Guard | Zone size, tiny noise / Suspicion per tiny noise | `<enemy>.hearing_radius_tiny`, `hearing_suspicion_tiny` | 0 to 10 m, 0 to 1 |
| Player noise | Time between crawl steps (tiny noise) | `player.crawl_step_interval` | 0.1 to 2 s |
| Player noise | Time between bush rustles (fair noise) | `player.bush_step_interval` | 0.1 to 1.5 s |

Tip: press **H** in game to see each guard's three hearing zones while you tweak them. They resize live.

### Survival
| Group | Setting | Property | Range |
|---|---|---|---|
| Life | Max life | `player.max_life` | 10 to 300 |
| Life | Life regen | `player.life_regen_per_second` | 0 to 20 /s |
| Oxygen | Trap oxygen (small) | `hiding.oxygen_trap` | 0.5 to 30 s |
| Oxygen | Chest oxygen (medium) | `hiding.oxygen_chest` | 0.5 to 45 s |
| Oxygen | Wardrobe oxygen (big) | `hiding.oxygen_wardrobe` | 0.5 to 60 s |
| Oxygen | Life lost without air | `hiding.suffocation_damage_per_second` | 0 to 100 /s |

| Flies | Life per fly | `pickups.fly_life` | 0 to 100 |
| Flies | Fly comes back after (0 = never) | `pickups.fly_respawn_time` | 0 to 120 s |

Oxygen changes apply the next time you get into a prop.

### Movement
| Group | Setting | Property | Range |
|---|---|---|---|
| Climbing | Climb speed / Sideways speed on a wall / Top hop | `player.climb_speed`, `climb_side_speed`, `climb_top_hop` | 0.5 to 8, 0 to 5, 2 to 12 m/s |
| Climbing | Quiet wall climb speed / sideways speed | `player.quiet_climb_speed`, `quiet_climb_side_speed` | 0.3 to 6, 0 to 4 m/s |
| Crawling | Crawl speed | `player.crawl_speed` | 0.3 to 4 m/s |
| Bush | Speed while blended in a bush | `player.bush_move_speed` | 0.5 to 5 m/s |
| Tongue | Tongue reach | `player.tongue_max_length` | 2 to 15 m |
| Tongue | Default aim angle | `player.tongue_angle_deg` | 20 to 90° |
| Tongue | Reel speed | `player.tongue_reel_speed` | 0.5 to 8 m/s |
| Tongue | Swing push | `player.tongue_swing_accel` | 0 to 25 m/s² |
| Tongue | Let-go boost | `player.tongue_release_boost` | 0 to 12 m/s |
| Tongue | Hit radius (switch, fly, guard) | `player.tongue_target_radius` | 0.2 to 2 m |

### Interface
| Group | Setting | Property | Values |
|---|---|---|---|
| HUD | Show stealth indicator | `hud.show_stealth_meter` | on/off switch (CSV: `1`/`0`; `true`/`false` and `on`/`off` also accepted on import) |
| Stealth indicator thresholds | LOW below | `hud.visibility_low` | 5 to 100% |
| Stealth indicator thresholds | MEDIUM below (HIGH above) | `hud.visibility_medium` | 5 to 100% |

### Level
| Group | Setting | Property | Values |
|---|---|---|---|
| Timer | Level timer | `timer.timer_enabled` | on/off switch |
| Timer | Time limit (restarts the countdown) | `timer.time_limit` | 30 to 900 s |
| Timer | Red warning under | `timer.warning_time` | 0 to 120 s |
| Color doors | Door open time | `doors.open_time` | 0.05 to 2 s |
| Color doors | Door close delay | `doors.close_delay` | 0 to 5 s |

## Icons

Each tab and button has a white line icon (`assets/icons/ui/*.svg`, 24 px, drawn at 18 px).
A tab's icon is the `icon` field of its `TuningCategory` `.tres`; a new tab without one simply shows its title.

## Buttons

- **Save**: writes every value to `user://tuning.cfg`, which loads automatically at the next launch.
  On Windows that is `%APPDATA%\Godot\app_userdata\Chroma Chameleon\tuning.cfg`.
  Launch with `-- --default-tuning` to ignore it.
- **Export CSV…**: a file dialog (Documents by default) writes every value as CSV.
- **Import CSV…**: reads a CSV and applies every known row. The status line reports how many rows were applied and skipped.
  Imported values are live but **not saved** until you press Save.
- **Reset tab to defaults**: restores the current tab to the shipped `.tres` values. Not saved until you press Save.

## CSV format

```csv
category,target,property,value
Detection,guard,detection_time,0.6
Detection,chroma_guard,detection_time,1.5
Detection,chroma_guard,close_max_distance,1
Lighting,lighting,dim_levels,1|0.75|0.5|0.25
Lighting,lighting,darkness_alpha,0.85
```

- Values are stored raw: 0.75 means 75%. Lists use `|` between entries.
- Import also accepts **Excel's French/European format**, with `;` as the separator and a decimal comma.
  For example `Detection;guard;detection_time;0,6`.
- Rows are matched on `target` + `property`; the `category` column is only informative.
  Unknown properties and non-numeric values are skipped. Values are clamped to the slider range and snapped to its step.
- Blank lines and lines starting with `#` are ignored.

## Adding a setting or a tab

1. Add a `TuningParam` sub-resource to `assets/data/tuning/detection_category.tres` (or `lighting_category.tres`).
   Set `group`, `target`, `property`, `label`, `min_value`, `max_value`, `step`, `suffix`, and optionally `display_scale`, `is_list` or `is_toggle` (a bool property, shown as an on/off switch).
2. For a new tab, create a new `TuningCategory` `.tres` and add it to `tuning_categories` on the `Level01` root node.
3. For a new target resource, register it in the `targets` dictionary in `src/levels/level.gd`.
   If the game must react live, connect to the resource's `changed` signal.
