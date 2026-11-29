class_name TuningParam
extends Resource
## One tweakable value shown in the Tuning menu: which resource ([member target])
## and which property, plus slider range and display info.

## Sub-heading inside the category (e.g. "Guard", "Chroma Guard").
@export var group: String = ""
## Key of the target resource registered in [TuningStore] (e.g. "guard").
@export var target: String = ""
## Property name on the target resource.
@export var property: StringName = &""
@export var label: String = ""
@export var min_value: float = 0.0
@export var max_value: float = 1.0
@export var step: float = 0.01
## Shown after the value (e.g. " s", " m", "°").
@export var suffix: String = ""
## Display multiplier (100 shows 0.5 as "50").
@export var display_scale: float = 1.0
## The property is a [PackedFloat32Array]: the menu shows one slider per
## entry with add/remove buttons, and CSV stores it as "a|b|c".
@export var is_list: bool = false
## Minimum number of entries for a list.
@export var min_items: int = 1
## Value given to a newly added list entry.
@export var new_item_value: float = 0.5
## The property is a [bool]: the menu shows an on/off switch; it is stored as 1/0.
@export var is_toggle: bool = false
