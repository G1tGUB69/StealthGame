class_name NoiseRings
extends Node3D
## Visual feedback for player noises: an expanding, fading ring at the
## noise position, sized and coloured by loudness. Display only; guards use
## their own hearing radii. Call [method setup], then [method spawn].

const COLORS: Array[Color] = [Color(0.78, 0.82, 0.92), Color(0.5, 0.85, 1.0), Color(1.0, 0.85, 0.3), Color(1.0, 0.45, 0.25)]
const DURATION := 0.45

var _tuning: PlayerTuning
var _ring_mesh: TorusMesh


## [param tuning] provides the ring radius per loudness.
func setup(tuning: PlayerTuning) -> void:
	_tuning = tuning
	_ring_mesh = TorusMesh.new()
	_ring_mesh.inner_radius = 0.94
	_ring_mesh.outer_radius = 1.0
	_ring_mesh.rings = 48


## Shows a ring for a noise of [param loudness] at [param pos].
func spawn(pos: Vector3, loudness: int) -> void:
	var radius := _radius_for(loudness)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(COLORS[loudness], 0.8)
	var ring := MeshInstance3D.new()
	ring.mesh = _ring_mesh
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.rotation.x = PI * 0.5 # torus lies in XZ; stand it up in the XY play plane
	ring.scale = Vector3.ONE * 0.2
	add_child(ring)
	ring.global_position = pos
	var tween := ring.create_tween().set_parallel()
	tween.tween_property(ring, "scale", Vector3(radius, 1.0, radius), DURATION)
	tween.tween_property(mat, "albedo_color:a", 0.0, DURATION)
	tween.chain().tween_callback(ring.queue_free)


func _radius_for(loudness: int) -> float:
	match loudness:
		StealthNoise.Loudness.BIG:
			return _tuning.noise_ring_radius_big
		StealthNoise.Loudness.FAIR:
			return _tuning.noise_ring_radius_fair
		StealthNoise.Loudness.TINY:
			return _tuning.noise_ring_radius_tiny
		_:
			return _tuning.noise_ring_radius_small
