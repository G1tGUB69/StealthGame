class_name ChromaPalette
extends Resource
## Ordered list of named colors (the rainbow) and the distance rule between them.
##
## Distance is the number of steps between two indices. With [member wraps]
## on, the list is a wheel: the last color is adjacent to the first.
## Example: Red(0) vs Orange(1) = 1 ("close"); Red vs Green(3) = 3.

@export var colors: Array[Color] = []
@export var names: PackedStringArray = []
## Treat the palette as a wheel (Violet is next to Red).
@export var wraps: bool = true


## Number of colors in the palette.
func count() -> int:
	return colors.size()


## Color at [param index], wrapped into range.
func get_color(index: int) -> Color:
	return colors[wrapi(index, 0, count())]


## Display name at [param index], wrapped into range.
func get_color_name(index: int) -> String:
	return names[wrapi(index, 0, count())]


## Steps between two palette indices. 0 = identical.
func distance(a: int, b: int) -> int:
	var d := absi(wrapi(a, 0, count()) - wrapi(b, 0, count()))
	if wraps:
		d = mini(d, count() - d)
	return d
