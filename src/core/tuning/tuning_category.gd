class_name TuningCategory
extends Resource
## A tab of the Tuning menu: a titled list of [TuningParam]s.

@export var title: String = ""
## Icon shown on the tab (white line icon, ~24 px).
@export var icon: Texture2D
@export var params: Array[TuningParam] = []
