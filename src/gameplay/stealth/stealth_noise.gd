class_name StealthNoise
extends RefCounted
## Loudness levels for sounds the player makes. Guards decide whether they
## hear a noise from their own hearing radius for that loudness
## ([method GuardTuning.hearing_radius_for]).

enum Loudness {
	TINY, ## crawling steps
	SMALL, ## blending in/out, crouching down, crouch-walking steps, quiet-wall climbing, tongue slap
	FAIR, ## running steps, normal-wall climbing, moving inside a bush
	BIG, ## jumping, hard landings
}

const NAMES: PackedStringArray = ["tiny", "small", "fair", "big"]


## Display name for [param loudness].
static func name_of(loudness: int) -> String:
	return NAMES[clampi(loudness, 0, NAMES.size() - 1)]
