class_name PickupTuning
extends Resource
## Values for bonus pickups. Edit res://assets/data/pickups/pickup_tuning.tres
## (or the Tuning menu, Survival tab → Flies).

## Life given by one fly.
@export var fly_life: float = 15.0
## Seconds before an eaten fly comes back (0 = never).
@export var fly_respawn_time: float = 30.0
## Height of the fly's hovering bob, m.
@export var fly_bob_height: float = 0.25
## Radius of the fly's pickup trigger, m.
@export var fly_pickup_radius: float = 0.6


## Pure heal step, unit-testable: [param life] + [param amount], capped at [param max_life].
static func heal(life: float, max_life: float, amount: float) -> float:
	return clampf(life + maxf(amount, 0.0), 0.0, max_life)
