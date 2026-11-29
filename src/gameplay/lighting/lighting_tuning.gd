class_name LightingTuning
extends Resource
## Shared lighting values. Edit res://assets/data/lighting/lighting_tuning.tres.

## Brightness steps a switch cycles through with "dim" (1.0 = full light).
@export var dim_levels: PackedFloat32Array = PackedFloat32Array([1.0, 0.75, 0.5, 0.25])
## Light level anywhere not covered by a [LightZone] (outdoors).
@export var outdoor_light_level: float = 1.0
## Opacity of a zone's darkness overlay when its light is fully off.
@export var darkness_alpha: float = 0.85
## OmniLight3D energy of a lamp at 100%.
@export var lamp_energy: float = 2.5
## Extra lamp range beyond the zone's half-size, m.
@export var lamp_range_padding: float = 2.0
