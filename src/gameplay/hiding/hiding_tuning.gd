class_name HidingTuning
extends Resource
## Oxygen and suffocation values for hiding props. Edit
## res://assets/data/hiding/hiding_tuning.tres (or the Tuning menu, Survival tab).
##
## Getting into a [HidingSpot] starts an oxygen timer sized by the prop:
## trap = small, chest = medium, wardrobe = big. When the timer falls below 0
## the player loses [member suffocation_damage_per_second] life per second.

## Oxygen timer for a floor trap (small), s.
@export var oxygen_trap: float = 4.0
## Oxygen timer for a chest (medium), s.
@export var oxygen_chest: float = 8.0
## Oxygen timer for a wardrobe (big), s.
@export var oxygen_wardrobe: float = 15.0
## Life lost per second once the oxygen timer is below 0.
@export var suffocation_damage_per_second: float = 20.0
## Reach of a hiding prop's "get in" trigger around its front, m.
@export var reach_width: float = 1.6


## Oxygen timer (s) for a [enum HidingSpot.Kind].
func oxygen_for(kind: int) -> float:
	match kind:
		HidingSpot.Kind.WARDROBE:
			return oxygen_wardrobe
		HidingSpot.Kind.CHEST:
			return oxygen_chest
		_:
			return oxygen_trap


## Pure oxygen/life step, unit-testable. Counts [param oxygen] down by
## [param delta]; once it is below 0, removes [param damage_per_second] * the
## time spent below 0 from [param life] (never below 0).
## Returns Vector2(new_oxygen, new_life).
static func step_oxygen(oxygen: float, life: float, delta: float,
		damage_per_second: float) -> Vector2:
	var new_oxygen := oxygen - delta
	var time_without_air := clampf(-new_oxygen, 0.0, delta)
	var new_life := maxf(life - damage_per_second * time_without_air, 0.0)
	return Vector2(new_oxygen, new_life)
