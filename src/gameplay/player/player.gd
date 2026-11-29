class_name Player
extends CharacterBody3D
## Side-scrolling stealth character: run, jump, crouch, hide in shadow,
## change color and blend into colored walls.
##
## Movement is locked to the X/Y plane. The player is hidden from all guards
## when crouching inside a [ShadowZone]. Pressing [code]blend[/code] while
## touching a [ColorBox] presses the body into the wall; [ChromaGuard]s then
## judge the player by how well [member color_index] matches the box.
## Pressing [code]interact[/code] (E) at a [HidingSpot] gets in or out: inside,
## the player is hidden and silent while an oxygen timer runs; below 0 the
## player loses life, and at 0 life [signal died] is emitted.
## Holding [code]climb_up[/code] (W/↑) at a [ClimbWall] grabs it: climb with
## W/S, shuffle with A/D, Space jumps off, and at the top the player hops
## onto the ledge. Light switches stay usable on a wall (climbing or blended).
## [code]tongue[/code] (R / right click) shoots the tongue (up-forward; W = up,
## S = ahead): it sticks to ceilings to swing like a rope (A/D swing, W/S reel,
## Space/R let go), toggles light switches on/off, eats flies, and only makes
## guards show "?" (no damage, no suspicion).

signal crouch_changed(is_crouching: bool)
## Started or stopped crawling (hold X; the posture below crouching).
signal crawl_changed(is_crawling: bool)
signal hidden_changed(is_hidden: bool)
signal color_changed(index: int)
## [param box] is null when unblending.
signal blend_changed(is_blended: bool, box: ColorBox)
## Blend was pressed with no colored wall in reach.
signal blend_failed
## Light at the player's position changed (0 = full dark, 1 = full light).
signal light_level_changed(level: float)
## A [LightSwitch] came into or went out of reach (null = none in reach).
signal switch_in_reach_changed(light_switch: LightSwitch)
## The player made a sound at [param position] ([enum StealthNoise.Loudness]).
signal noise_made(position: Vector3, loudness: int)
## Got into a hiding prop ([param spot]) or out of one (null).
signal hiding_changed(spot: HidingSpot)
## A hiding prop came into or went out of reach (null = none in reach).
signal hiding_in_reach_changed(spot: HidingSpot)
## A color door came into or went out of reach (null = none in reach).
signal door_in_reach_changed(door: ColorDoor)
## Oxygen timer while hidden: seconds left (negative = suffocating) out of [param capacity].
signal oxygen_changed(oxygen: float, capacity: float)
signal life_changed(life: float, max_life: float)
## Life reached 0.
signal died
## Started ([param wall]) or stopped (null) climbing.
signal climbing_changed(wall: ClimbWall)
## Life gained from a pickup (e.g. a fly).
signal healed(amount: float)
## The tongue hit something: "ceiling", "switch", "fly", "guard" or "miss".
signal tongue_used(kind: String)
## Started (true) or stopped (false) hanging from the tongue.
signal swinging_changed(is_swinging: bool)
signal respawned

@export var tuning: PlayerTuning
@export var palette: ChromaPalette
@export var hiding_tuning: HidingTuning

## True while crouching or crawling (any lowered posture).
var is_crouching: bool = false
## True while crawling: lowest posture, TINY-noise steps, guards see you at a shorter range.
var is_crawling: bool = false
var is_blended: bool = false
## Index into [member palette].
var color_index: int = 0
## +1 facing right, -1 facing left.
var facing: int = 1
var spawn_position: Vector3
## Light level where no [LightZone] covers the player. Injected by the level.
var ambient_light_level: float = 1.0
## Current light level at the player (see [method get_light_level]).
var light_level: float = 1.0
## Current life (0..[member PlayerTuning.max_life]).
var life: float = 100.0
## Prop the player is hiding in, or null.
var hiding_spot: HidingSpot
## Oxygen timer while hidden, s (negative = suffocating).
var oxygen: float = 0.0
var oxygen_capacity: float = 0.0
## True while holding onto a [ClimbWall].
var is_climbing: bool = false
## True while hanging from the tongue.
var is_swinging: bool = false

var _anchor: Vector3
var _rope_length: float = 0.0
var _tongue: Tongue
var _tongue_flash_timer: float = 0.0
var _tongue_flash_end: Vector3

var _climb_walls: Array[ClimbWall] = []
var _climb_wall: ClimbWall
var _regrab_timer: float = 0.0
var _climb_step_timer: float = 0.0
## Keeps the top-out hop's sideways speed for a moment (no air braking).
var _top_out_timer: float = 0.0

var _hiding_spots: Array[HidingSpot] = []
var _doors: Array[ColorDoor] = []

var _shadow_zone_count: int = 0
var _light_zones: Array[LightZone] = []
var _zone_levels: PackedFloat32Array = PackedFloat32Array()
var _switches: Array[LightSwitch] = []
var _step_timer: float = 0.0
var _was_on_floor: bool = true
var _color_boxes: Array[ColorBox] = []
var _blend_box: ColorBox
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _was_hidden: bool = false
var _capsule: CapsuleShape3D
var _body_material: StandardMaterial3D

@onready var _shape_node: CollisionShape3D = $CollisionShape3D
@onready var _visual: Node3D = $Visual
## Every mesh under this node is chameleon skin and takes the current color.
@onready var _skin: Node3D = $Visual/Skin


func _ready() -> void:
	spawn_position = global_position
	_capsule = _shape_node.shape as CapsuleShape3D
	_body_material = StandardMaterial3D.new()
	_body_material.roughness = 0.55
	_body_material.emission_enabled = true
	_body_material.emission_energy_multiplier = tuning.skin_emission_energy
	for part: Node in _skin.get_children():
		if part is MeshInstance3D:
			(part as MeshInstance3D).material_override = _body_material
	_set_body_height(tuning.stand_height)
	set_color_index(tuning.start_color_index)
	life = tuning.max_life
	_tongue = Tongue.new()
	add_child(_tongue)
	tuning.changed.connect(func() -> void: set_life(life)) # re-clamp if max life is tweaked


func _physics_process(delta: float) -> void:
	_regrab_timer = maxf(_regrab_timer - delta, 0.0)
	_top_out_timer = maxf(_top_out_timer - delta, 0.0)
	if not is_climbing:
		_apply_gravity(delta)
	_update_timers(delta)

	var axis := Input.get_axis(&"move_left", &"move_right")
	if hiding_spot != null:
		_process_hidden(delta)
		return
	# Light switches work in every state outside a prop: on foot, climbing or blended.
	var light_switch := get_switch_in_reach()
	var spot: HidingSpot = null if is_climbing else get_hiding_spot_in_reach()
	if Input.is_action_just_pressed(&"interact"):
		if spot != null:
			enter_hiding(spot)
			return
		if light_switch != null:
			light_switch.toggle()
	elif light_switch != null and Input.is_action_just_pressed(&"dim_light"):
		light_switch.cycle_dim()
	_regenerate_life(delta)
	if Input.is_action_just_pressed(&"tongue"):
		if is_swinging:
			release_tongue()
		elif not is_blended:
			fire_tongue()
	_update_tongue_visual(delta)

	var climb_input := Input.get_axis(&"climb_down", &"climb_up")
	if Input.is_action_just_pressed(&"blend") and not is_swinging:
		toggle_blend()
	elif is_blended and (Input.is_action_just_pressed(&"jump")
			or (not is_zero_approx(axis) and not is_blended_in_bush()) # bushes allow walking
			or (is_climbing and not is_zero_approx(climb_input))):
		unblend()

	if not is_climbing and not is_blended and not is_swinging and _can_grab_wall():
		start_climbing(get_climb_wall_in_reach())

	if is_blended:
		if is_blended_in_bush():
			velocity.x = move_toward(velocity.x, axis * tuning.bush_move_speed, tuning.ground_accel * delta)
			_face(axis)
		else:
			velocity.x = 0.0
		if is_climbing:
			velocity.y = 0.0
		_jump_buffer_timer = 0.0
	elif is_climbing:
		_process_climbing(delta, axis, climb_input)
	elif is_swinging:
		_process_swinging(delta, axis, climb_input)
	else:
		_update_posture(Input.is_action_pressed(&"crouch"), Input.is_action_pressed(&"crawl"))
		var max_speed := tuning.run_speed
		if is_crawling:
			max_speed = tuning.crawl_speed
		elif is_crouching:
			max_speed = tuning.crouch_speed
		var accel := tuning.ground_accel if is_on_floor() else tuning.air_accel
		if _top_out_timer <= 0.0 or not is_zero_approx(axis):
			velocity.x = move_toward(velocity.x, axis * max_speed, accel * delta)
		if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0 and not is_crouching:
			velocity.y = tuning.jump_velocity
			_jump_buffer_timer = 0.0
			_coyote_timer = 0.0
			make_noise(StealthNoise.Loudness.BIG) # jump
		if Input.is_action_just_released(&"jump") and velocity.y > 0.0:
			velocity.y *= tuning.jump_cut_multiplier
		_face(axis)
	velocity.z = 0.0

	var fall_speed := -velocity.y
	move_and_slide()
	if is_on_floor() and not _was_on_floor and is_loud_landing(fall_speed, tuning.landing_noise_min_speed):
		make_noise(StealthNoise.Loudness.BIG) # hard landing
	_was_on_floor = is_on_floor()
	_update_footsteps(delta)

	if global_position.y < tuning.kill_height:
		respawn()
	_update_hidden()
	_update_light_level()


## Mouth position: where the tongue starts.
func get_mouth_position() -> Vector3:
	return global_position + Vector3(0.35 * facing, _capsule.height * 0.8, 0.0)


## Shoots the tongue along the current aim and acts on the first thing hit:
## ceiling → hang (swing); light switch → on/off; fly → eat; guard → "?".
func fire_tongue() -> void:
	var origin := get_mouth_position()
	var dir := Tongue.aim_direction(facing, Input.is_action_pressed(&"climb_up"),
		Input.is_action_pressed(&"climb_down"), tuning.tongue_angle_deg)
	var reach := tuning.tongue_max_length
	var end := origin + dir * reach
	var kind := "miss"
	var best := reach
	var target: Node = null
	var query := PhysicsRayQueryParameters3D.create(origin, end, 1) # world layer
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		best = origin.distance_to(hit["position"])
		var normal: Vector3 = hit["normal"]
		kind = "ceiling" if normal.y < -0.5 else "miss"
	var radius := tuning.tongue_target_radius
	for node: Node in get_tree().get_nodes_in_group(&"light_switch"):
		var sw := node as LightSwitch
		var d := Tongue.hit_distance(sw.get_plate_position(), origin, end, radius)
		if d < best:
			best = d
			kind = "switch"
			target = sw
	for node: Node in get_tree().get_nodes_in_group(&"fly"):
		var fly := node as FlyPickup
		if not fly.is_available():
			continue
		var d := Tongue.hit_distance(fly.global_position, origin, end, radius)
		if d < best:
			best = d
			kind = "fly"
			target = fly
	for node: Node in get_tree().get_nodes_in_group(&"guard"):
		var guard := node as Guard
		if not guard.visible:
			continue
		var d := Tongue.hit_distance(guard.get_body_center(), origin, end, radius * 1.3)
		if d < best:
			best = d
			kind = "guard"
			target = guard
	var point := origin + dir * best
	match kind:
		"ceiling":
			_attach_tongue(point)
		"switch":
			(target as LightSwitch).toggle() # on/off only; dimming stays on F
		"fly":
			(target as FlyPickup).eat(self)
		"guard":
			(target as Guard).show_question_mark()
	if kind != "ceiling":
		_tongue_flash_end = point
		_tongue_flash_timer = tuning.tongue_show_time
	tongue_used.emit(kind)


## Lets go of the tongue rope, adding [member PlayerTuning.tongue_release_boost] upward.
func release_tongue(boost: bool = true) -> void:
	if not is_swinging:
		return
	is_swinging = false
	_tongue.visible = false
	if boost:
		velocity.y = maxf(velocity.y, 0.0) + tuning.tongue_release_boost
		_top_out_timer = tuning.climb_top_assist_time # keep the swing's momentum briefly
	swinging_changed.emit(false)


func _attach_tongue(anchor: Vector3) -> void:
	stop_climbing()
	_update_crouch(false)
	is_swinging = true
	_anchor = anchor
	_rope_length = clampf(global_position.distance_to(anchor) - _capsule.height * 0.5,
		tuning.tongue_min_length, tuning.tongue_max_length)
	_jump_buffer_timer = 0.0
	make_noise(StealthNoise.Loudness.SMALL) # tongue slap on the ceiling
	swinging_changed.emit(true)


func _process_swinging(delta: float, axis: float, climb_input: float) -> void:
	if Input.is_action_just_pressed(&"jump"):
		release_tongue()
		return
	velocity.x += axis * tuning.tongue_swing_accel * delta
	_rope_length = clampf(_rope_length - climb_input * tuning.tongue_reel_speed * delta,
		tuning.tongue_min_length, tuning.tongue_max_length)
	var hold_point := global_position + Vector3.UP * (_capsule.height * 0.5)
	velocity = Tongue.constrain_to_rope(hold_point, velocity, _anchor, _rope_length, delta)
	_face(axis)


func _update_tongue_visual(delta: float) -> void:
	if is_swinging:
		_tongue.show_between(get_mouth_position(), _anchor)
	elif _tongue_flash_timer > 0.0:
		_tongue_flash_timer -= delta
		_tongue.show_between(get_mouth_position(), _tongue_flash_end)
		if _tongue_flash_timer <= 0.0:
			_tongue.visible = false


## The climbable wall the player can grab right now, or null.
func get_climb_wall_in_reach() -> ClimbWall:
	return null if _climb_walls.is_empty() else _climb_walls.back()


## Called by [ClimbWall] on enter.
func enter_climb_wall(wall: ClimbWall) -> void:
	if not _climb_walls.has(wall):
		_climb_walls.append(wall)


## Called by [ClimbWall] on exit. Leaving the wall being climbed drops the player.
func exit_climb_wall(wall: ClimbWall) -> void:
	_climb_walls.erase(wall)
	if wall == _climb_wall and is_climbing:
		stop_climbing()


## Grabs [param wall]: no gravity, W/S climb, A/D shuffle.
func start_climbing(wall: ClimbWall) -> void:
	if wall == null or is_climbing:
		return
	_update_crouch(false)
	is_climbing = true
	_climb_wall = wall
	velocity = Vector3.ZERO
	_jump_buffer_timer = 0.0
	_coyote_timer = 0.0
	_climb_step_timer = 0.0
	climbing_changed.emit(wall)


## Lets go of the wall. It can't be grabbed again for [member PlayerTuning.climb_regrab_delay].
func stop_climbing() -> void:
	if not is_climbing:
		return
	if is_blended:
		unblend(true)
	is_climbing = false
	_climb_wall = null
	_regrab_timer = tuning.climb_regrab_delay
	climbing_changed.emit(null)


## Adds [param amount] life (capped at max) and emits [signal healed].
func heal(amount: float) -> void:
	set_life(PickupTuning.heal(life, tuning.max_life, amount))
	healed.emit(amount)


## Vertical climbing speed for an input of -1 (down) to 1 (up).
static func climb_vertical_speed(climb_input: float, speed: float) -> float:
	return clampf(climb_input, -1.0, 1.0) * speed


## True when a player climbing up with feet at [param feet_y] should hop off
## the top of a wall whose top is at [param top_y].
static func should_top_out(feet_y: float, top_y: float, moving_up: bool, margin: float = 0.6) -> bool:
	return moving_up and feet_y >= top_y - margin


## The color door the player is standing at, or null.
func get_door_in_reach() -> ColorDoor:
	return null if _doors.is_empty() else _doors.back()


## Called by [ColorDoor] on enter.
func enter_door(door: ColorDoor) -> void:
	if not _doors.has(door):
		_doors.append(door)
	door_in_reach_changed.emit(get_door_in_reach())


## Called by [ColorDoor] on exit.
func exit_door(door: ColorDoor) -> void:
	_doors.erase(door)
	door_in_reach_changed.emit(get_door_in_reach())


## True while inside a [HidingSpot].
func is_in_hiding() -> bool:
	return hiding_spot != null


## The hiding prop the player can get into right now, or null.
func get_hiding_spot_in_reach() -> HidingSpot:
	return null if _hiding_spots.is_empty() else _hiding_spots.back()


## Called by [HidingSpot] on enter.
func enter_hiding_reach(spot: HidingSpot) -> void:
	if not _hiding_spots.has(spot):
		_hiding_spots.append(spot)
	hiding_in_reach_changed.emit(get_hiding_spot_in_reach())


## Called by [HidingSpot] on exit.
func exit_hiding_reach(spot: HidingSpot) -> void:
	_hiding_spots.erase(spot)
	hiding_in_reach_changed.emit(get_hiding_spot_in_reach())


## Gets into [param spot]: hidden, silent, still; starts its oxygen timer.
## Makes a SMALL noise.
func enter_hiding(spot: HidingSpot) -> void:
	if hiding_spot != null:
		return
	release_tongue(false)
	unblend(true)
	_update_crouch(false)
	hiding_spot = spot
	oxygen_capacity = spot.get_oxygen()
	oxygen = oxygen_capacity
	velocity = Vector3.ZERO
	global_position.x = spot.global_position.x
	_visual.visible = false
	spot.animate_use()
	hiding_changed.emit(spot)
	oxygen_changed.emit(oxygen, oxygen_capacity)
	make_noise(StealthNoise.Loudness.SMALL)


## Gets out of the current hiding prop (a SMALL noise unless [param silent]).
func exit_hiding(silent: bool = false) -> void:
	if hiding_spot == null:
		return
	var spot := hiding_spot
	hiding_spot = null
	_visual.visible = true
	spot.animate_use()
	hiding_changed.emit(null)
	if not silent:
		make_noise(StealthNoise.Loudness.SMALL)


## Sets life (clamped to 0..max) and emits [signal life_changed] on change.
func set_life(value: float) -> void:
	var clamped := clampf(value, 0.0, tuning.max_life)
	if not is_equal_approx(clamped, life):
		life = clamped
		life_changed.emit(life, tuning.max_life)


## Refills life to the maximum (after death).
func restore_life() -> void:
	life = -1.0 # force the change signal
	set_life(tuning.max_life)


## Light level at the player: the brightest [LightZone] covering them, or
## [member ambient_light_level] outside every zone. 0 = full dark.
func get_light_level() -> float:
	return light_level


## Called by [LightZone] on enter.
func enter_light_zone(zone: LightZone) -> void:
	if not _light_zones.has(zone):
		_light_zones.append(zone)
	_update_light_level()


## Called by [LightZone] on exit.
func exit_light_zone(zone: LightZone) -> void:
	_light_zones.erase(zone)
	_update_light_level()


## The light switch the player can use right now, or null.
func get_switch_in_reach() -> LightSwitch:
	return null if _switches.is_empty() else _switches.back()


## Called by [LightSwitch] on enter.
func enter_switch(light_switch: LightSwitch) -> void:
	if not _switches.has(light_switch):
		_switches.append(light_switch)
	switch_in_reach_changed.emit(get_switch_in_reach())


## Called by [LightSwitch] on exit.
func exit_switch(light_switch: LightSwitch) -> void:
	_switches.erase(light_switch)
	switch_in_reach_changed.emit(get_switch_in_reach())


## True while every guard is unable to see the player (crouched in shadow).
func is_hidden() -> bool:
	return (hiding_spot != null or (is_crouching and _shadow_zone_count > 0)
		or (is_blended_in_bush() and Bush.hides_from_all(get_blend_color_distance())))


## True while overlapping at least one [ShadowZone].
func is_in_shadow() -> bool:
	return _shadow_zone_count > 0


## World-space centre of the body, used as the guards' sight target.
func get_center() -> Vector3:
	return global_position + Vector3.UP * (_capsule.height * 0.5)


## Sets the body color to [param index] of [member palette].
func set_color_index(index: int) -> void:
	color_index = wrapi(index, 0, palette.count())
	_body_material.albedo_color = palette.get_color(color_index)
	_body_material.emission = palette.get_color(color_index)
	color_changed.emit(color_index)


## The wall the player is blended into, or null.
func get_blend_box() -> ColorBox:
	return _blend_box if is_blended else null


## Palette steps between the player's color and the wall they are blended
## into. -1 when not blended (no camouflage at all).
func get_blend_color_distance() -> int:
	if not is_blended or _blend_box == null:
		return -1
	return palette.distance(color_index, _blend_box.color_index)


## Blends into the nearest touched [ColorBox], or unblends if already blended.
func toggle_blend() -> void:
	if is_blended:
		unblend()
	elif _color_boxes.is_empty():
		blend_failed.emit()
	else:
		_blend_into(_pick_blend_target())


## Steps out of the wall (a SMALL noise unless [param silent]).
func unblend(silent: bool = false) -> void:
	if not is_blended:
		return
	is_blended = false
	_blend_box = null
	_visual.position.z = 0.0
	_visual.scale.z = 1.0
	blend_changed.emit(false, null)
	if not silent:
		make_noise(StealthNoise.Loudness.SMALL)


## Emits [signal noise_made] at the body centre.
func make_noise(loudness: StealthNoise.Loudness) -> void:
	noise_made.emit(get_center(), loudness)


## Loudness of a footstep in the current state, or -1 for silent.
## Moving inside a bush = FAIR (rustling, blended or not); running = FAIR;
## crouch-walking = SMALL; standing, airborne or blended on a wall = silent.
static func footstep_loudness(on_floor: bool, crouching: bool, blended: bool,
		speed_x: float, min_speed: float, in_bush: bool = false, crawling: bool = false) -> int:
	if not on_floor or absf(speed_x) < min_speed:
		return -1
	if in_bush:
		return StealthNoise.Loudness.FAIR
	if blended:
		return -1
	if crawling:
		return StealthNoise.Loudness.TINY
	return StealthNoise.Loudness.SMALL if crouching else StealthNoise.Loudness.FAIR


## True while overlapping at least one [Bush].
func is_in_bush() -> bool:
	for box: ColorBox in _color_boxes:
		if box is Bush:
			return true
	return false


## True while blended into a [Bush] (the player can walk).
func is_blended_in_bush() -> bool:
	return is_blended and _blend_box is Bush


## True while blended in a bush close enough in color that normal guards
## can't see through the leaves ([method Bush.covers_from_normal_guards]).
func is_bush_covered() -> bool:
	return is_blended_in_bush() and Bush.covers_from_normal_guards(get_blend_color_distance())


## True when touching down at [param fall_speed] (m/s, positive = down) is a BIG landing.
static func is_loud_landing(fall_speed: float, min_speed: float) -> bool:
	return fall_speed >= min_speed


## Called by [ShadowZone] on enter.
func enter_shadow() -> void:
	_shadow_zone_count += 1


## Called by [ShadowZone] on exit.
func exit_shadow() -> void:
	_shadow_zone_count = maxi(_shadow_zone_count - 1, 0)


## Called by [ColorBox] when the player comes within reach of it.
func enter_color_box(box: ColorBox) -> void:
	if not _color_boxes.has(box):
		_color_boxes.append(box)


## Called by [ColorBox] when the player leaves it.
func exit_color_box(box: ColorBox) -> void:
	_color_boxes.erase(box)
	if box == _blend_box:
		unblend()


## Sends the player back to [member spawn_position].
func respawn() -> void:
	release_tongue(false)
	exit_hiding(true)
	stop_climbing()
	unblend(true)
	global_position = spawn_position
	velocity = Vector3.ZERO
	respawned.emit()


## The box to blend into: a [Bush] wins over a wall when both are in reach.
func _pick_blend_target() -> ColorBox:
	for i: int in range(_color_boxes.size() - 1, -1, -1):
		if _color_boxes[i] is Bush:
			return _color_boxes[i]
	return _color_boxes.back()


func _blend_into(box: ColorBox) -> void:
	is_blended = true
	_blend_box = box
	if box is Bush:
		_update_crouch(true) # duck down inside the leaves; keep walking
	else:
		_update_crouch(false)
		velocity.x = 0.0
		_visual.position.z = tuning.blend_depth
		_visual.scale.z = tuning.blend_flatten
	blend_changed.emit(true, box)
	make_noise(StealthNoise.Loudness.SMALL)


func _can_grab_wall() -> bool:
	var wall := get_climb_wall_in_reach()
	return (wall != null and _regrab_timer <= 0.0 and Input.is_action_pressed(&"climb_up")
		and global_position.y < wall.get_top_y() - 0.1)


func _process_climbing(delta: float, axis: float, climb_input: float) -> void:
	var quiet := _climb_wall.quiet
	velocity.y = climb_vertical_speed(climb_input, tuning.quiet_climb_speed if quiet else tuning.climb_speed)
	velocity.x = axis * (tuning.quiet_climb_side_speed if quiet else tuning.climb_side_speed)
	_face(axis)
	if Input.is_action_just_pressed(&"jump") and not Input.is_action_pressed(&"climb_up"):
		stop_climbing() # Space jumps off the wall
		velocity.y = tuning.jump_velocity
		velocity.x = axis * tuning.run_speed
		make_noise(StealthNoise.Loudness.BIG)
		return
	if should_top_out(global_position.y, _climb_wall.get_top_y(), climb_input > 0.0):
		var side := _climb_wall.top_exit_side
		stop_climbing() # hop onto the ledge
		velocity.y = tuning.climb_top_hop
		velocity.x = side * tuning.climb_top_push
		_top_out_timer = tuning.climb_top_assist_time
		return
	if climb_input < 0.0 and is_on_floor():
		stop_climbing() # stepped off at the bottom
		return
	if is_zero_approx(climb_input) and is_zero_approx(axis):
		_climb_step_timer = 0.0
		return
	_climb_step_timer -= delta
	if _climb_step_timer <= 0.0:
		make_noise(climb_noise(_climb_wall.quiet)) # fair on a normal wall, small on a quiet one
		_climb_step_timer = tuning.climb_step_interval


func _face(axis: float) -> void:
	if not is_zero_approx(axis):
		facing = 1 if axis > 0.0 else -1
		_visual.rotation.y = 0.0 if facing > 0 else PI


func _process_hidden(delta: float) -> void:
	velocity = Vector3.ZERO
	_update_hidden()
	if Input.is_action_just_pressed(&"interact"):
		exit_hiding()
		return
	var step := HidingTuning.step_oxygen(oxygen, life, delta, hiding_tuning.suffocation_damage_per_second)
	oxygen = step.x
	oxygen_changed.emit(oxygen, oxygen_capacity)
	set_life(step.y)
	if life <= 0.0:
		died.emit()


func _regenerate_life(delta: float) -> void:
	if tuning.life_regen_per_second > 0.0 and life < tuning.max_life:
		set_life(life + tuning.life_regen_per_second * delta)


func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		return
	var g := tuning.gravity
	if velocity.y < 0.0:
		g *= tuning.fall_gravity_multiplier
	velocity.y = maxf(velocity.y - g * delta, -tuning.max_fall_speed)


func _update_timers(delta: float) -> void:
	_coyote_timer = tuning.coyote_time if is_on_floor() else maxf(_coyote_timer - delta, 0.0)
	if Input.is_action_just_pressed(&"jump"):
		_jump_buffer_timer = tuning.jump_buffer_time
	else:
		_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)


func _update_crouch(wants_crouch: bool) -> void:
	_update_posture(wants_crouch, false)


## Stand / crouch / crawl. Rising checks headroom; from a crawl under a low
## ceiling it rises to a crouch if only that fits. Crouching down is a SMALL
## noise, going down to a crawl a TINY one.
func _update_posture(wants_crouch: bool, wants_crawl: bool) -> void:
	var target := posture_height(wants_crouch, wants_crawl, tuning)
	var current := _capsule.height
	if is_equal_approx(target, current):
		return
	if target > current and not _has_headroom(target - current):
		if is_crawling and _has_headroom(tuning.crouch_height - current):
			target = tuning.crouch_height # only room to crouch
		else:
			return # ceiling overhead: stay low
	var was_crouching := is_crouching
	var was_crawling := is_crawling
	is_crawling = is_equal_approx(target, tuning.crawl_height)
	is_crouching = target < tuning.stand_height - 0.01
	_set_body_height(target)
	if is_crouching != was_crouching:
		crouch_changed.emit(is_crouching)
	if is_crawling != was_crawling:
		crawl_changed.emit(is_crawling)
	if is_crawling and not was_crawling:
		make_noise(StealthNoise.Loudness.TINY) # lying down
	elif is_crouching and not was_crouching:
		make_noise(StealthNoise.Loudness.SMALL) # crouching down


## Body height for a posture request; crawl wins over crouch.
static func posture_height(wants_crouch: bool, wants_crawl: bool, t: PlayerTuning) -> float:
	if wants_crawl:
		return t.crawl_height
	if wants_crouch:
		return t.crouch_height
	return t.stand_height


## Climbing noise: FAIR on a normal wall, SMALL on a quiet wall.
static func climb_noise(quiet_wall: bool) -> int:
	return StealthNoise.Loudness.SMALL if quiet_wall else StealthNoise.Loudness.FAIR


func _update_footsteps(delta: float) -> void:
	if is_climbing:
		return # climbing moves make their own noise
	var in_bush := is_in_bush()
	var loudness := footstep_loudness(is_on_floor(), is_crouching, is_blended,
		velocity.x, tuning.step_min_speed, in_bush, is_crawling)
	if loudness < 0:
		_step_timer = 0.0 # the first step after starting to move sounds at once
		return
	_step_timer -= delta
	if _step_timer <= 0.0:
		make_noise(loudness)
		if in_bush:
			_step_timer = tuning.bush_step_interval # rustling leaves
		elif loudness == StealthNoise.Loudness.TINY:
			_step_timer = tuning.crawl_step_interval
		elif loudness == StealthNoise.Loudness.SMALL:
			_step_timer = tuning.crouch_step_interval
		else:
			_step_timer = tuning.run_step_interval


func _has_headroom(extra_height: float) -> bool:
	return not test_move(global_transform, Vector3.UP * extra_height)


func _set_body_height(height: float) -> void:
	_capsule.height = height
	_shape_node.position.y = height * 0.5
	_visual.scale.y = height / tuning.stand_height
	_visual.scale.x = 1.3 if is_equal_approx(height, tuning.crawl_height) else 1.0 # stretched out when crawling


func _update_light_level() -> void:
	_zone_levels.resize(_light_zones.size()) # reused buffer, no per-frame allocation
	for i: int in _light_zones.size():
		_zone_levels[i] = _light_zones[i].get_light_level()
	var level := LightZone.combined_level(_zone_levels, ambient_light_level)
	if not is_equal_approx(level, light_level):
		light_level = level
		light_level_changed.emit(level)


func _update_hidden() -> void:
	var hidden := is_hidden()
	if hidden != _was_hidden:
		_was_hidden = hidden
		hidden_changed.emit(hidden)
