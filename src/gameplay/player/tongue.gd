class_name Tongue
extends Node3D
## The chameleon's tongue: draws the pink tongue between two points and holds
## the pure maths for aiming, picking what the tongue hits, and the rope
## constraint used while swinging. The [Player] owns the gameplay state.
##
## Set [code]top_level = true[/code] (done in [method _ready]) so the visual
## is placed in world space.

const TONGUE_COLOR := Color(1.0, 0.45, 0.6)

var _strand: MeshInstance3D
var _tip: MeshInstance3D


func _ready() -> void:
	top_level = true
	var strand_mesh := CylinderMesh.new()
	strand_mesh.top_radius = 0.045
	strand_mesh.bottom_radius = 0.06
	strand_mesh.height = 1.0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = TONGUE_COLOR
	mat.emission_enabled = true
	mat.emission = TONGUE_COLOR
	mat.emission_energy_multiplier = 0.3
	strand_mesh.material = mat
	_strand = MeshInstance3D.new()
	_strand.mesh = strand_mesh
	add_child(_strand)
	var tip_mesh := SphereMesh.new()
	tip_mesh.radius = 0.12
	tip_mesh.height = 0.24
	tip_mesh.material = mat
	_tip = MeshInstance3D.new()
	_tip.mesh = tip_mesh
	add_child(_tip)
	visible = false


## Draws the tongue from [param from] to [param to] (world space).
func show_between(from: Vector3, to: Vector3) -> void:
	var span := to - from
	var length := span.length()
	if length < 0.01:
		visible = false
		return
	var y := span / length
	var x := y.cross(Vector3.BACK).normalized()
	if x.is_zero_approx():
		x = Vector3.RIGHT
	var z := x.cross(y)
	_strand.global_transform = Transform3D(Basis(x, y * length, z), from + span * 0.5)
	_tip.global_position = to
	visible = true


## Aim direction for the tongue. [param facing] = ±1; [param straight_up] (W)
## wins over [param straight_ahead] (S); otherwise [param angle_deg] above
## horizontal toward the facing side.
static func aim_direction(facing: int, straight_up: bool, straight_ahead: bool, angle_deg: float) -> Vector3:
	if straight_up:
		return Vector3.UP
	if straight_ahead:
		return Vector3(signf(facing), 0.0, 0.0)
	var a := deg_to_rad(angle_deg)
	return Vector3(cos(a) * signf(facing), sin(a), 0.0)


## Distance along the segment [param a]→[param b] at which it passes within
## [param radius] of [param point] (measured in the X/Y play plane), or INF.
static func hit_distance(point: Vector3, a: Vector3, b: Vector3, radius: float) -> float:
	var p := Vector2(point.x, point.y)
	var start := Vector2(a.x, a.y)
	var seg := Vector2(b.x, b.y) - start
	var seg_len := seg.length()
	if seg_len < 0.0001:
		return INF
	var t := clampf((p - start).dot(seg) / seg_len, 0.0, seg_len)
	var closest := start + seg / seg_len * t
	return t if closest.distance_to(p) <= radius else INF


## Rope constraint for swinging: returns [param velocity] with the part that
## would stretch the rope beyond [param length] removed, plus a pull-back
## for any drift past it. Slack rope leaves the velocity unchanged.
static func constrain_to_rope(position: Vector3, velocity: Vector3, anchor: Vector3,
		length: float, delta: float) -> Vector3:
	var offset := Vector3(position.x - anchor.x, position.y - anchor.y, 0.0)
	var dist := offset.length()
	if dist < 0.0001 or delta <= 0.0:
		return velocity
	var next := offset + Vector3(velocity.x, velocity.y, 0.0) * delta
	if next.length() <= length:
		return velocity # slack
	var radial := offset / dist
	var v := velocity
	var outward := v.dot(radial)
	if outward > 0.0:
		v -= radial * outward
	if dist > length:
		v -= radial * ((dist - length) / delta) * 0.5
	return v
