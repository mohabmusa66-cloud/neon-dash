extends Node3D

signal crashed

const LANES_X := [-3.0, 0.0, 3.0]
const LANE_SWITCH_SPEED := 15.0
const JUMP_VELOCITY := 14.2
const GRAVITY := 38.0
const SWIPE_THRESHOLD := 40.0

var current_lane: int = 1
var velocity_y: float = 0.0
var ground_y: float = 0.0
var is_grounded: bool = true
var is_sliding: bool = false
var slide_timer: float = 0.0
var is_invincible: bool = false
var has_shield: bool = false
var magnet_timer: float = 0.0
var multiplier_timer: float = 0.0

var _run_time: float = 0.0
var _touch_start: Vector2 = Vector2.ZERO
var _touch_active: bool = false
var _player_color: Color = Color(0.0, 0.96, 0.83)

# 3D Character Rig parts
var _rig: Node3D
var _torso: MeshInstance3D
var _head: MeshInstance3D
var _arm_l: MeshInstance3D
var _arm_r: MeshInstance3D
var _leg_l: MeshInstance3D
var _leg_r: MeshInstance3D
var _shield_mesh: MeshInstance3D

func _ready() -> void:
	_player_color = GameManager.get_selected_skin_color()
	position = Vector2.ZERO if false else Vector3(LANES_X[current_lane], 0.0, 0.0)
	_build_3d_character()

func _build_3d_character() -> void:
	_rig = Node3D.new()
	add_child(_rig)

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = _player_color
	body_mat.emission_enabled = true
	body_mat.emission = _player_color * 0.45
	body_mat.roughness = 0.3

	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color(0.12, 0.14, 0.2)
	dark_mat.roughness = 0.5

	var visor_mat := StandardMaterial3D.new()
	visor_mat.albedo_color = Color.WHITE
	visor_mat.emission_enabled = true
	visor_mat.emission = Color(0.8, 1.0, 1.0)

	# Torso
	_torso = _make_box(Vector3(0.75, 0.9, 0.45), body_mat, Vector3(0, 1.25, 0))
	_rig.add_child(_torso)

	# Head + Visor
	_head = _make_box(Vector3(0.55, 0.55, 0.55), body_mat, Vector3(0, 2.05, 0))
	var visor := _make_box(Vector3(0.46, 0.18, 0.12), visor_mat, Vector3(0, 0.04, -0.26))
	_head.add_child(visor)
	_rig.add_child(_head)

	# Arms
	_arm_l = _make_box(Vector3(0.24, 0.72, 0.24), dark_mat, Vector3(-0.55, 1.25, 0))
	_arm_r = _make_box(Vector3(0.24, 0.72, 0.24), dark_mat, Vector3(0.55, 1.25, 0))
	_rig.add_child(_arm_l)
	_rig.add_child(_arm_r)

	# Legs
	_leg_l = _make_box(Vector3(0.28, 0.78, 0.28), dark_mat, Vector3(-0.2, 0.42, 0))
	_leg_r = _make_box(Vector3(0.28, 0.78, 0.28), dark_mat, Vector3(0.2, 0.42, 0))
	_rig.add_child(_leg_l)
	_rig.add_child(_leg_r)

	# Hoverboard / Shield ring
	_shield_mesh = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.0
	_shield_mesh.mesh = torus
	var shield_mat := StandardMaterial3D.new()
	shield_mat.albedo_color = Color(0.2, 0.9, 1.0, 0.7)
	shield_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shield_mat.emission_enabled = true
	shield_mat.emission = Color(0.2, 0.9, 1.0)
	_shield_mesh.material_override = shield_mat
	_shield_mesh.position = Vector3(0, 1.1, 0)
	_shield_mesh.visible = false
	_rig.add_child(_shield_mesh)

func _make_box(sz: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	return mi

func update_player(delta: float, speed_factor: float, support_y: float) -> void:
	ground_y = support_y

	# Smooth lane switching + Subway-style lean
	var target_x: float = LANES_X[current_lane]
	var dx := target_x - position.x
	position.x = lerpf(position.x, target_x, clampf(delta * LANE_SWITCH_SPEED, 0.0, 1.0))
	_rig.rotation.z = clampf(-dx * 0.14, -0.35, 0.35)

	# Vertical physics (Jump + Train roof landing)
	velocity_y -= GRAVITY * delta
	position.y += velocity_y * delta
	if position.y <= ground_y:
		position.y = ground_y
		velocity_y = 0.0
		is_grounded = true
	else:
		is_grounded = false

	# Slide timer
	if is_sliding:
		slide_timer -= delta
		if slide_timer <= 0.0:
			is_sliding = false

	# Power-up timers
	if magnet_timer > 0.0:
		magnet_timer = maxf(0.0, magnet_timer - delta)
	if multiplier_timer > 0.0:
		multiplier_timer = maxf(0.0, multiplier_timer - delta)

	_shield_mesh.visible = has_shield
	if has_shield:
		_shield_mesh.rotation.y += delta * 3.0

	# Invincibility blink
	if is_invincible:
		_rig.visible = (int(Time.get_ticks_msec() / 70) % 2) == 0
	else:
		_rig.visible = true

	# Procedural running / jumping / sliding animation
	_animate_rig(delta, speed_factor)

func _animate_rig(delta: float, speed_factor: float) -> void:
	if is_sliding:
		_rig.scale = _rig.scale.lerp(Vector3(1.15, 0.45, 1.15), clampf(delta * 18.0, 0.0, 1.0))
		_rig.rotation.x = lerpf(_rig.rotation.x, 0.55, clampf(delta * 15.0, 0.0, 1.0))
		return

	_rig.scale = _rig.scale.lerp(Vector3.ONE, clampf(delta * 15.0, 0.0, 1.0))
	_rig.rotation.x = lerpf(_rig.rotation.x, 0.08, clampf(delta * 12.0, 0.0, 1.0))

	if not is_grounded:
		_leg_l.rotation.x = 0.55
		_leg_r.rotation.x = -0.45
		_arm_l.rotation.x = -0.8
		_arm_r.rotation.x = 0.6
		return

	_run_time += delta * (12.0 * speed_factor)
	var swing := sin(_run_time) * 0.85
	_leg_l.rotation.x = swing
	_leg_r.rotation.x = -swing
	_arm_l.rotation.x = -swing * 0.9
	_arm_r.rotation.x = swing * 0.9
	_rig.position.y = absf(cos(_run_time)) * 0.12

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left"):
		move_lane(-1)
	elif event.is_action_pressed("ui_right"):
		move_lane(1)
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_accept"):
		jump()
	elif event.is_action_pressed("ui_down"):
		slide()

	if event is InputEventScreenTouch:
		if event.pressed:
			_touch_start = event.position
			_touch_active = true
		elif _touch_active:
			_handle_touch_release(event.position)
			_touch_active = false
	elif event is InputEventScreenDrag and _touch_active:
		var diff: Vector2 = event.position - _touch_start
		if diff.length() >= SWIPE_THRESHOLD:
			_process_swipe(diff)
			_touch_active = false

func _handle_touch_release(end_pos: Vector2) -> void:
	var diff := end_pos - _touch_start
	if diff.length() >= SWIPE_THRESHOLD:
		_process_swipe(diff)
	else:
		var screen_mid := get_viewport().get_visible_rect().size.x * 0.5
		if end_pos.x < screen_mid:
			move_lane(-1)
		else:
			move_lane(1)

func _process_swipe(diff: Vector2) -> void:
	if absf(diff.x) > absf(diff.y):
		move_lane(-1 if diff.x < 0 else 1)
	else:
		if diff.y < 0:
			jump()
		else:
			slide()

func move_lane(dir: int) -> void:
	var next_lane := clampi(current_lane + dir, 0, LANES_X.size() - 1)
	if next_lane != current_lane:
		current_lane = next_lane

func jump() -> void:
	if is_grounded:
		is_sliding = false
		velocity_y = JUMP_VELOCITY
		is_grounded = false
		SoundManager.play("jump")

func slide() -> void:
	if not is_grounded:
		# Fast-fall like Subway Surfers!
		velocity_y = -28.0
	is_sliding = true
	slide_timer = 0.65

func activate_invincibility(duration: float = 2.5) -> void:
	is_invincible = true
	await get_tree().create_timer(duration).timeout
	if is_instance_valid(self):
		is_invincible = false

func get_player_height() -> float:
	return 1.0 if is_sliding else 2.2
