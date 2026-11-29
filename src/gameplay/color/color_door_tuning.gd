class_name ColorDoorTuning
extends Resource
## Values for color doors. Edit res://assets/data/doors/color_door_tuning.tres
## (or the Tuning menu, Level tab).

## Seconds for a door to slide fully open (or shut).
@export var open_time: float = 0.35
## Seconds a door stays open after the player leaves it.
@export var close_delay: float = 0.8
## Width of the zone in front of and behind a door where it reacts to the player, m.
@export var reach_width: float = 3.0
