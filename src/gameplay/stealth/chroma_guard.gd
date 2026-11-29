class_name ChromaGuard
extends Guard
## A guard that sees through bad camouflage.
##
## While the [Player] is in its cone and line of sight:
## - blended in the [b]same color[/b] as the wall → never detected;
## - blended in a [b]close color[/b] (e.g. Orange on Red) → detected slowly
##   ([member ChromaGuardTuning.close_detection_time]);
## - not blended, or a different color → detected in
##   [member GuardTuning.detection_time] ("X" seconds).
## [member tuning] must be a [ChromaGuardTuning].


## The Chroma Guard judges color, so leaves don't fool it: its color rules apply.
func sees_through_bush_cover() -> bool:
	return true


func current_detection_time() -> float:
	var chroma := tuning as ChromaGuardTuning
	return chroma.detection_time_for(player.get_blend_color_distance())
