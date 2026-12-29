extends Node3D

signal crashed
signal landed

const LANES_X := [-3.0, 0.0, 3.0]
const LANE_SWITCH_SPEED := 15.0
const JUMP_VELOCITY := 14.4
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
var _wind_time: float = 0.0
var _squash: Vector3 = Vector3.ONE
var _touch_start: Vector2 = Vector2.ZERO
var _touch_active: bool = false
var _player_color: Color = Color(0.0, 0.96, 0.83)

# 3D Cartoon Character Rig parts
var _rig: Node3D
var _torso: MeshInstance3D
var _head_group: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _scarf_segments: Array[MeshInstance3D] = []
var _shield_mesh: MeshInstance3D
var _blob_shadow: MeshInstance3D

func _ready() -> void:
	_player_color = GameManager.get_selected_skin_color()
	position = Vector3(LANES_X[current_lane], 0.0, 0.0)
	_build_cartoon_character()
	_build_blob_shadow()

func _build_blob_shadow() -> void:
	_blob_shadow = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.68
	cyl.bottom_radius = 0.68
	cyl.height = 0.02
	cyl.radial_segments = 20
	_blob_shadow.mesh = cyl
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.albedo_color = Color(0.02, 0.03, 0.08, 0.45)
	_blob_shadow.material_override = smat
	_blob_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_blob_shadow)

func _build_cartoon_character() -> void:
	_rig = Node3D.new()
	add_child(_rig)

	var jacket_mat := CartoonStyle.make_mat(_player_color, 0.4, 0.05, 0.08, true)
	var skin_mat := CartoonStyle.make_mat(Color(1.0, 0.82, 0.68), 0.55, 0.0, 0.0, true)
	var pants_mat := CartoonStyle.make_mat(Color(0.16, 0.22, 0.36), 0.6, 0.0, 0.0, true)
	var shoe_mat := CartoonStyle.make_mat(Color(0.96, 0.97, 1.0), 0.35, 0.0, 0.0, true)
	var accent_mat := CartoonStyle.make_mat(Color(1.0, 0.32, 0.22), 0.35, 0.0, 0.1, true)
	var hair_mat := CartoonStyle.make_mat(Color(0.14, 0.1, 0.12), 0.5, 0.0, 0.0, false)
	var eye_white := CartoonStyle.make_mat(Color.WHITE, 0.2, 0.0, 0.1, false)
	var eye_pupil := CartoonStyle.make_mat(Color(0.06, 0.08, 0.14), 0.1, 0.0, 0.0, false)

	# Torso (Rounded cartoon hoodie)
	_torso = _make_capsule(0.32, 0.88, jacket_mat, Vector3(0, 1.25, 0))
	_rig.add_child(_torso)

	# Cartoon Backpack on back (+Z)
	var pack := _make_box(Vector3(0.46, 0.52, 0.24), accent_mat, Vector3(0, 1.28, 0.28))
	_rig.add_child(pack)

	# Head Group
	_head_group = Node3D.new()
	_head_group.position = Vector3(0, 1.98, 0)
	_rig.add_child(_head_group)

	var head := _make_sphere(0.34, skin_mat, Vector3.ZERO)
	_head_group.add_child(head)

	# Cartoon Eyes (facing -Z)
	for side in [-1.0, 1.0]:
		var sclera := _make_sphere(0.085, eye_white, Vector3(side * 0.13, 0.03, -0.27))
		sclera.scale = Vector3(0.9, 1.2, 0.6)
		_head_group.add_child(sclera)
		var pupil := _make_sphere(0.045, eye_pupil, Vector3(side * 0.13, 0.03, -0.32))
		_head_group.add_child(pupil)

	# Backwards Cartoon Baseball Cap
	var cap := _make_sphere(0.35, accent_mat, Vector3(0, 0.08, 0.02))
	cap.scale = Vector3(1.02, 0.85, 1.05)
	_head_group.add_child(cap)
	var brim := _make_box(Vector3(0.42, 0.06, 0.28), accent_mat, Vector3(0, 0.08, 0.34))
	brim.rotation.x = deg_to_rad(-10.0)
	_head_group.add_child(brim)

	# Headphones
	for side in [-1.0, 1.0]:
		var cup := _make_cylinder(0.12, 0.08, hair_mat, Vector3(side * 0.35, 0.02, 0.0))
		cup.rotation.z = deg_to_rad(90.0)
		_head_group.add_child(cup)

	# Flowing Wind Scarf (3 segments trailing in +Z wind direction)
	for i in range(3):
		var seg := _make_box(Vector3(0.24 - i * 0.03, 0.09, 0.34), accent_mat, Vector3(0, 1.66, 0.22 + i * 0.28))
		_rig.add_child(seg)
		_scarf_segments.append(seg)

	# Articulated Arms (pivoting at shoulder)
	_arm_l = _build_limb(-0.42, 1.56, 0.11, 0.48, jacket_mat, skin_mat, 0.12)
	_arm_r = _build_limb(0.42, 1.56, 0.11, 0.48, jacket_mat, skin_mat, 0.12)
	_rig.add_child(_arm_l)
	_rig.add_child(_arm_r)

	# Articulated Legs + Cartoon Sneakers (pivoting at hip)
	_leg_l = _build_leg(-0.18, 0.82, pants_mat, shoe_mat)
	_leg_r = _build_leg(0.18, 0.82, pants_mat, shoe_mat)
	_rig.add_child(_leg_l)
	_rig.add_child(_leg_r)

	# Hoverboard / Shield ring
	_shield_mesh = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.9
	torus.outer_radius = 1.04
	_shield_mesh.mesh = torus
	var shield_mat := StandardMaterial3D.new()
	shield_mat.albedo_color = Color(0.2, 0.9, 1.0, 0.72)
	shield_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shield_mat.emission_enabled = true
	shield_mat.emission = Color(0.2, 0.9, 1.0) * 1.4
	_shield_mesh.material_override = shield_mat
	_shield_mesh.position = Vector3(0, 1.1, 0)
	_shield_mesh.visible = false
	_rig.add_child(_shield_mesh)

func _build_limb(x: float, y: float, rad: float, len: float, sleeve_mat: Material, hand_mat: Material, hand_rad: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(x, y, 0)
	var sleeve := _make_capsule(rad, len, sleeve_mat, Vector3(0, -len * 0.5, 0))
	pivot.add_child(sleeve)
	var hand := _make_sphere(hand_rad, hand_mat, Vector3(0, -len - 0.04, 0))
	pivot.add_child(hand)
	return pivot

func _build_leg(x: float, y: float, leg_mat: Material, shoe_mat: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(x, y, 0)
	var leg := _make_capsule(0.13, 0.56, leg_mat, Vector3(0, -0.32, 0))
	pivot.add_child(leg)
	var shoe := _make_box(Vector3(0.24, 0.18, 0.42), shoe_mat, Vector3(0, -0.72, -0.07))
	pivot.add_child(shoe)
	return pivot

func _make_box(sz: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mi

func _make_sphere(rad: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = rad
	sm.height = rad * 2.0
	sm.radial_segments = 16
	sm.rings = 10
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mi

func _make_capsule(rad: float, h: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = rad
	cm.height = h
	cm.radial_segments = 14
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mi

func _make_cylinder(rad: float, h: float, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rad
	cm.bottom_radius = rad
	cm.height = h
	cm.radial_segments = 14
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mi

func update_player(delta: float, speed_factor: float, support_y: float) -> void:
	ground_y = support_y
	var was_grounded := is_grounded

	# Smooth lane switching + Cartoon lean
	var target_x: float = LANES_X[current_lane]
	var dx := target_x - position.x
	position.x = lerpf(position.x, target_x, clampf(delta * LANE_SWITCH_SPEED, 0.0, 1.0))
	_rig.rotation.z = clampf(-dx * 0.16, -0.38, 0.38)

	# Vertical physics
	velocity_y -= GRAVITY * delta
	position.y += velocity_y * delta
	if position.y <= ground_y:
		position.y = ground_y
		velocity_y = 0.0
		is_grounded = true
		if not was_grounded:
			_squash = Vector3(1.22, 0.78, 1.22)
			landed.emit()
	else:
		is_grounded = false

	# Update Blob Shadow directly onto ground/train roof below player
	var height_above := maxf(0.0, position.y - ground_y)
	_blob_shadow.position = Vector3(0, ground_y - position.y + 0.03, 0)
	var shadow_scale := clampf(1.0 - height_above * 0.12, 0.4, 1.0)
	_blob_shadow.scale = Vector3(shadow_scale, 1.0, shadow_scale)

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
		_shield_mesh.rotation.y += delta * 3.5

	if is_invincible:
		_rig.visible = (int(Time.get_ticks_msec() / 70) % 2) == 0
	else:
		_rig.visible = true

	_squash = _squash.lerp(Vector3.ONE, clampf(delta * 14.0, 0.0, 1.0))
	_animate_rig(delta, speed_factor)

func _animate_rig(delta: float, speed_factor: float) -> void:
	# Animate flowing wind scarf (-Z to +Z wind direction)
	_wind_time += delta * (14.0 * speed_factor)
	for i in range(_scarf_segments.size()):
		var seg := _scarf_segments[i]
		var wave := sin(_wind_time - float(i) * 1.1) * (0.06 + float(i) * 0.04)
		seg.position.y = 1.66 + wave + float(i) * 0.02
		seg.position.x = cos(_wind_time * 0.8 - float(i) * 0.9) * (0.03 * float(i + 1))
		seg.rotation.x = wave * 1.5

	if is_sliding:
		_rig.scale = _rig.scale.lerp(Vector3(1.15, 0.45, 1.15), clampf(delta * 18.0, 0.0, 1.0))
		_rig.rotation.x = lerpf(_rig.rotation.x, 0.6, clampf(delta * 15.0, 0.0, 1.0))
		return

	_rig.scale = _rig.scale.lerp(_squash, clampf(delta * 16.0, 0.0, 1.0))
	_rig.rotation.x = lerpf(_rig.rotation.x, 0.1, clampf(delta * 12.0, 0.0, 1.0))

	if not is_grounded:
		_leg_l.rotation.x = 0.6
		_leg_r.rotation.x = -0.5
		_arm_l.rotation.x = -0.9
		_arm_r.rotation.x = 0.65
		return

	_run_time += delta * (13.0 * speed_factor)
	var swing := sin(_run_time) * 0.95
	_leg_l.rotation.x = swing
	_leg_r.rotation.x = -swing
	_arm_l.rotation.x = -swing * 0.95
	_arm_r.rotation.x = swing * 0.95
	_rig.position.y = absf(cos(_run_time)) * 0.14
	_head_group.rotation.y = sin(_run_time * 0.5) * 0.08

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
		move_lane(-1 if end_pos.x < screen_mid else 1)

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
		_squash = Vector3(0.82, 1.24, 0.82)
		is_grounded = false
		SoundManager.play("jump")

func slide() -> void:
	if not is_grounded:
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
