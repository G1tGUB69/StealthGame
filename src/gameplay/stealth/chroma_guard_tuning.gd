class_name ChromaGuardTuning
extends GuardTuning
## Color-matching rules for [ChromaGuard]. Edit
## res://assets/data/stealth/chroma_guard_tuning.tres.
##
## The inherited [member GuardTuning.detection_time] is "X": the time to catch
## a player who is not blended, or blended in a wrong color.

## Time to catch a player blended in a color close to the wall's, s.
@export var close_detection_time: float = 5.0
## Palette steps that still count as "close" (1 = neighbours, e.g. Orange vs Red).
@export var close_max_distance: int = 1


## Seconds to detect a visible player whose blend color is
## [param color_distance] steps from the wall (-1 = not blended).
## Returns [constant @GDScript.INF] for a perfect match (never detected).
func detection_time_for(color_distance: int) -> float:
	if color_distance == 0:
		return INF
	if color_distance > 0 and color_distance <= close_max_distance:
		return close_detection_time
	return detection_time
