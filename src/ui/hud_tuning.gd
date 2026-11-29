class_name HudTuning
extends Resource
## Interface options. Edit res://assets/data/ui/hud_tuning.tres
## (or the Tuning menu, Interface tab).

## Show the stealth indicator (visibility from light and color).
@export var show_stealth_meter: bool = true
## Visibility below this reads LOW (0..1).
@export var visibility_low: float = 0.35
## Visibility below this reads MEDIUM; at or above, HIGH (0..1).
@export var visibility_medium: float = 0.7
