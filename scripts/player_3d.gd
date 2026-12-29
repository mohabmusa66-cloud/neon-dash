extends Node3D

signal crashed
signal landed

const LANES_X := [-3.0, 0.0, 3.0]
const LANE_SWITCH_SPEED := 22.0
const JUMP_VELOCITY := 16.5
const GRAVITY := 48.0
const SWIPE_THRESHOLD := 38.0

var char_id: String = "fox"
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
var _jump_spin: float = 0.0
var _lane_spin: float = 0.0
var _slide_roll: float = 0.0
var _squash: Vector3 = Vector3.ONE
var _touch_start: Vector2 = Vector2.ZERO
var _touch_active: bool = false
var _fur_color: Color = Color(0.98, 0.48, 0.14)
var _outfit_color: Color = Color(0.0, 0.88, 0.82)
var _accent_color: Color = Color(1.0, 0.25, 0.28)

var _rig: Node3D
var _head_group: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _cape_segments: Array[MeshInstance3D] = []
var _ear_l: Node3D
var _ear_r: Node3D
var _tail_group: Node3D
var _shield_mesh: MeshInstance3D
var _blob_shadow: MeshInstance3D

const GLB_TORSO := preload("res://assets/models/torso_hoodie.glb")
const GLB_LIMB := preload("res://assets/models/limb_tapered.glb")
const GLB_SHOE := preload("res://assets/models/sneaker.glb")
const GLB_HEAD := preload("res://assets/models/animal_head.glb")
const GLB_MANE := preload("res://assets/models/lion_mane.glb")

func _ready() -> void:
	char_id = GameManager.selected_character
	var info := GameManager.get_selected_character()
	_fur_color = info["fur"]
	_outfit_color = info["color"]
	_accent_color = info["accent"]
	position = Vector3(LANES_X[current_lane], 0.0, 0.0)
	_build_animal_hero()
	_build_blob_shadow()

func _build_blob_shadow() -> void:
	_blob_shadow = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.72
	cyl.bottom_radius = 0.72
	cyl.height = 0.02
	cyl.radial_segments = 20
	_blob_shadow.mesh = cyl
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.albedo_color = Color(0.05, 0.08, 0.18, 0.42)
	_blob_shadow.material_override = smat
	_blob_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_blob_shadow)

func _spawn_glb(scene: PackedScene, mat: Material, pos: Vector3, scl: Vector3 = Vector3.ONE) -> Node3D:
	var inst := scene.instantiate()
	inst.position = pos
	inst.scale = scl
	_apply_mat_recursive(inst, mat)
	return inst

func _apply_mat_recursive(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for c in node.get_children():
		_apply_mat_recursive(c, mat)

func _build_animal_hero() -> void:
	_rig = Node3D.new()
	add_child(_rig)

	var outfit_mat := CartoonStyle.make_mat(_outfit_color, 0.9, 0.0, 0.04)
	var accent_mat := CartoonStyle.make_mat(_accent_color, 0.9, 0.0, 0.06)
	var fur_mat := CartoonStyle.make_mat(_fur_color)
	var white_fur := CartoonStyle.make_mat(Color(0.98, 0.96, 0.92))
	var pants_mat := CartoonStyle.make_mat(Color(0.16, 0.22, 0.38) if char_id != "bunny" else _accent_color)
	var shoe_mat := CartoonStyle.make_mat(_accent_color)
	var eye_white := CartoonStyle.make_mat(Color.WHITE, 0.9, 0.0, 0.12)
	var eye_pupil := CartoonStyle.make_mat(Color(0.06, 0.08, 0.14))
	var dark_mat := CartoonStyle.make_mat(Color(0.12, 0.14, 0.2))
	var nose_mat := CartoonStyle.make_mat(Color(1.0, 0.45, 0.6) if (char_id == "cat" or char_id == "bunny") else Color(0.1, 0.1, 0.14))

	# Sculpted Humanoid Hoodie Torso
	_rig.add_child(_spawn_glb(GLB_TORSO, outfit_mat, Vector3(0, 1.24, 0)))
	# Hoodie Pocket
	_rig.add_child(_make_box(Vector3(0.32, 0.18, 0.08), accent_mat, Vector3(0, 1.02, -0.2)))

	# Sculpted Animal Head Group
	_head_group = Node3D.new()
	_head_group.position = Vector3(0, 2.04, 0)
	_head_group.scale = Vector3(1.08, 1.08, 1.08)
	_rig.add_child(_head_group)

	_head_group.add_child(_spawn_glb(GLB_HEAD, fur_mat, Vector3.ZERO))

	if char_id == "frog":
		for side in [-1.0, 1.0]:
			_head_group.add_child(_make_sphere(0.14, fur_mat, Vector3(side * 0.19, 0.32, -0.1)))
			_head_group.add_child(_make_sphere(0.11, eye_white, Vector3(side * 0.19, 0.34, -0.17)))
			_head_group.add_child(_make_sphere(0.06, eye_pupil, Vector3(side * 0.19, 0.34, -0.24)))
		_head_group.add_child(_make_box(Vector3(0.38, 0.06, 0.12), white_fur, Vector3(0, -0.08, -0.36)))
	else:
		# Nose at tip of sculpted snout
		_head_group.add_child(_make_sphere(0.062, nose_mat, Vector3(0, -0.04, -0.45)))
		for side in [-1.0, 1.0]:
			if char_id == "panda":
				var patch := _make_sphere(0.12, dark_mat, Vector3(side * 0.14, 0.08, -0.28))
				patch.scale = Vector3(1.1, 1.2, 0.45)
				_head_group.add_child(patch)
			var sclera := _make_sphere(0.088, eye_white, Vector3(side * 0.14, 0.08, -0.31))
			sclera.scale = Vector3(0.9, 1.2, 0.55)
			_head_group.add_child(sclera)
			_head_group.add_child(_make_sphere(0.05, eye_pupil, Vector3(side * 0.14, 0.08, -0.35)))
			_head_group.add_child(_make_sphere(0.018, eye_white, Vector3(side * 0.14 + 0.02, 0.11, -0.39)))

	match char_id:
		"fox":
			_ear_l = _build_pointed_ear(-0.22, 0.34, fur_mat, white_fur, -20.0)
			_ear_r = _build_pointed_ear(0.22, 0.34, fur_mat, white_fur, 20.0)
			_head_group.add_child(_ear_l)
			_head_group.add_child(_ear_r)
			var cap := _make_sphere(0.35, accent_mat, Vector3(0, 0.08, 0.04))
			cap.scale = Vector3(1.0, 0.75, 1.02)
			_head_group.add_child(cap)
			_head_group.add_child(_make_box(Vector3(0.4, 0.05, 0.26), accent_mat, Vector3(0, 0.08, 0.35)))
			for side in [-1.0, 1.0]:
				var cup := _make_cylinder(0.1, 0.08, dark_mat, Vector3(side * 0.36, 0.02, 0.0))
				cup.rotation.z = deg_to_rad(90.0)
				_head_group.add_child(cup)
			_rig.add_child(_make_box(Vector3(0.4, 0.44, 0.2), accent_mat, Vector3(0, 1.28, 0.26)))
			_build_connected_tail(fur_mat, white_fur, 0.14, 0.58)

		"cat":
			_ear_l = _build_pointed_ear(-0.22, 0.34, fur_mat, accent_mat, -16.0)
			_ear_r = _build_pointed_ear(0.22, 0.34, fur_mat, accent_mat, 16.0)
			_head_group.add_child(_ear_l)
			_head_group.add_child(_ear_r)
			_build_flowing_cape(accent_mat, 0.22, 1.62)
			_build_connected_tail(fur_mat, accent_mat, 0.07, 0.72)

		"panda":
			for side in [-1.0, 1.0]:
				_head_group.add_child(_make_sphere(0.13, dark_mat, Vector3(side * 0.26, 0.3, 0.0)))
			_head_group.add_child(_make_cylinder(0.36, 0.09, accent_mat, Vector3(0, 0.18, 0)))
			_rig.add_child(_make_box(Vector3(0.56, 0.12, 0.38), accent_mat, Vector3(0, 0.92, 0)))
			_build_connected_tail(dark_mat, dark_mat, 0.12, 0.22)

		"wolf":
			_ear_l = _build_pointed_ear(-0.22, 0.36, fur_mat, dark_mat, -15.0)
			_ear_r = _build_pointed_ear(0.22, 0.36, fur_mat, dark_mat, 15.0)
			_head_group.add_child(_ear_l)
			_head_group.add_child(_ear_r)
			_head_group.add_child(_make_box(Vector3(0.54, 0.13, 0.1), dark_mat, Vector3(0, 0.08, -0.36)))
			_rig.add_child(_make_box(Vector3(0.2, 0.2, 0.08), accent_mat, Vector3(0, 1.35, -0.26)))
			_build_flowing_cape(accent_mat, 0.54, 1.6)
			_build_connected_tail(fur_mat, white_fur, 0.13, 0.54)

		"bunny":
			_ear_l = _build_bunny_ear(-0.14, 0.34, fur_mat, accent_mat)
			_ear_r = _build_bunny_ear(0.14, 0.34, fur_mat, accent_mat)
			_head_group.add_child(_ear_l)
			_head_group.add_child(_ear_r)
			_rig.add_child(_make_cylinder(0.32, 0.12, white_fur, Vector3(0, 1.6, 0)))
			_build_connected_tail(white_fur, white_fur, 0.14, 0.2)

		"lion":
			# Continuous sculpted organic Lion Mane!
			_head_group.add_child(_spawn_glb(GLB_MANE, accent_mat, Vector3.ZERO))
			for side in [-1.0, 1.0]:
				_head_group.add_child(_make_sphere(0.11, fur_mat, Vector3(side * 0.28, 0.3, -0.02)))
			var gold_mat := CartoonStyle.make_mat(Color(1.0, 0.85, 0.15), 0.9, 0.0, 0.2)
			_rig.add_child(_make_cylinder(0.31, 0.09, gold_mat, Vector3(0, 1.56, -0.02)))
			_build_connected_tail(fur_mat, accent_mat, 0.075, 0.68)

		"frog":
			var cap := _make_sphere(0.33, accent_mat, Vector3(0, 0.08, 0.08))
			cap.scale = Vector3(1.0, 0.62, 1.0)
			_head_group.add_child(cap)
			_head_group.add_child(_make_box(Vector3(0.38, 0.05, 0.26), accent_mat, Vector3(0, 0.08, 0.36)))
			_rig.add_child(_make_box(Vector3(0.54, 0.16, 0.4), accent_mat, Vector3(0, 0.98, 0)))

	# Sculpted Humanoid Arms & Legs + Curved Sneakers
	_arm_l = _build_limb(-0.4, 1.54, outfit_mat, fur_mat)
	_arm_r = _build_limb(0.4, 1.54, outfit_mat, fur_mat)
	_rig.add_child(_arm_l)
	_rig.add_child(_arm_r)

	_leg_l = _build_leg(-0.17, 0.82, pants_mat, shoe_mat)
	_leg_r = _build_leg(0.17, 0.82, pants_mat, shoe_mat)
	_rig.add_child(_leg_l)
	_rig.add_child(_leg_r)

	_shield_mesh = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.92
	torus.outer_radius = 1.06
	_shield_mesh.mesh = torus
	var shield_mat := StandardMaterial3D.new()
	shield_mat.albedo_color = Color(0.2, 0.9, 1.0, 0.68)
	shield_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shield_mat.emission_enabled = true
	shield_mat.emission = Color(0.2, 0.9, 1.0) * 1.4
	_shield_mesh.material_override = shield_mat
	_shield_mesh.position = Vector3(0, 1.1, 0)
	_shield_mesh.visible = false
	_rig.add_child(_shield_mesh)

func _build_pointed_ear(x: float, y: float, outer_mat: Material, inner_mat: Material, tilt_deg: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(x, y, 0.0)
	pivot.rotation.z = deg_to_rad(tilt_deg)
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.01
	cm.bottom_radius = 0.13
	cm.height = 0.3
	cone.mesh = cm
	cone.material_override = outer_mat
	cone.position = Vector3(0, 0.14, 0)
	pivot.add_child(cone)
	var inner := MeshInstance3D.new()
	var icm := CylinderMesh.new()
	icm.top_radius = 0.01
	icm.bottom_radius = 0.075
	icm.height = 0.2
	inner.mesh = icm
	inner.material_override = inner_mat
	inner.position = Vector3(0, 0.12, -0.05)
	pivot.add_child(inner)
	return pivot

func _build_bunny_ear(x: float, y: float, fur_mat: Material, inner_mat: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(x, y, 0.0)
	pivot.add_child(_make_capsule(0.09, 0.54, fur_mat, Vector3(0, 0.25, 0)))
	pivot.add_child(_make_capsule(0.05, 0.4, inner_mat, Vector3(0, 0.24, -0.045)))
	return pivot

func _build_connected_tail(fur_mat: Material, tip_mat: Material, rad: float, len: float) -> void:
	_tail_group = Node3D.new()
	_tail_group.position = Vector3(0, 0.86, 0.2)
	var cap := _make_capsule(rad, len, fur_mat, Vector3(0, 0, len * 0.45))
	cap.rotation.x = deg_to_rad(90.0)
	_tail_group.add_child(cap)
	_tail_group.add_child(_make_sphere(rad * 1.15, tip_mat, Vector3(0, 0, len * 0.88)))
	_tail_group.rotation.x = deg_to_rad(25.0)
	_rig.add_child(_tail_group)

func _build_flowing_cape(mat: Material, width: float, start_y: float) -> void:
	for i in range(3):
		var seg := _make_box(Vector3(width - i * 0.04, 0.07, 0.34), mat, Vector3(0, start_y, 0.22 + i * 0.28))
		_rig.add_child(seg)
		_cape_segments.append(seg)

func _build_limb(x: float, y: float, sleeve_mat: Material, hand_mat: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(x, y, 0)
	pivot.add_child(_spawn_glb(GLB_LIMB, sleeve_mat, Vector3.ZERO))
	pivot.add_child(_make_sphere(0.115, hand_mat, Vector3(0, -0.54, 0)))
	return pivot

func _build_leg(x: float, y: float, leg_mat: Material, shoe_mat: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(x, y, 0)
	pivot.add_child(_spawn_glb(GLB_LIMB, leg_mat, Vector3.ZERO, Vector3(1.12, 1.28, 1.12)))
	pivot.add_child(_spawn_glb(GLB_SHOE, shoe_mat, Vector3(0, -0.74, -0.02)))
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

	var target_x: float = LANES_X[current_lane]
	var dx := target_x - position.x
	position.x = lerpf(position.x, target_x, clampf(delta * LANE_SWITCH_SPEED, 0.0, 1.0))

	var active_gravity := GRAVITY
	if not is_grounded and velocity_y < 0.0 and char_id == "bunny":
		active_gravity = GRAVITY * 0.68

	velocity_y -= active_gravity * delta
	position.y += velocity_y * delta
	if position.y <= ground_y:
		position.y = ground_y
		velocity_y = 0.0
		is_grounded = true
		_jump_spin = 0.0
		if not was_grounded:
			_squash = Vector3(1.26, 0.74, 1.26)
			landed.emit()
	else:
		is_grounded = false

	var height_above := maxf(0.0, position.y - ground_y)
	_blob_shadow.position = Vector3(0, ground_y - position.y + 0.03, 0)
	var shadow_scale := clampf(1.0 - height_above * 0.12, 0.4, 1.0)
	_blob_shadow.scale = Vector3(shadow_scale, 1.0, shadow_scale)

	if is_sliding:
		slide_timer -= delta
		if slide_timer <= 0.0:
			is_sliding = false
			_slide_roll = 0.0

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
	_animate_rig(delta, speed_factor, dx)

func _animate_rig(delta: float, speed_factor: float, dx: float) -> void:
	_wind_time += delta * (15.5 * speed_factor)

	for i in range(_cape_segments.size()):
		var seg := _cape_segments[i]
		var wave := sin(_wind_time - float(i) * 1.1) * (0.06 + float(i) * 0.05)
		seg.position.y = 1.62 + wave + float(i) * 0.02
		seg.position.x = cos(_wind_time * 0.8 - float(i) * 0.9) * (0.035 * float(i + 1))
		seg.rotation.x = wave * 1.6

	if _tail_group:
		_tail_group.rotation.y = sin(_wind_time * 0.95) * 0.38

	if char_id == "bunny" and _ear_l and _ear_r:
		var flap := sin(_wind_time * (1.8 if not is_grounded else 0.9)) * (0.45 if not is_grounded else 0.16)
		_ear_l.rotation.z = deg_to_rad(12.0) + flap
		_ear_r.rotation.z = deg_to_rad(-12.0) - flap

	if absf(_lane_spin) > 0.05:
		_lane_spin = lerpf(_lane_spin, 0.0, clampf(delta * 11.0, 0.0, 1.0))
	else:
		_lane_spin = 0.0
	_rig.rotation.y = _lane_spin
	_rig.rotation.z = clampf(-dx * 0.15, -0.35, 0.35)

	if is_sliding:
		_rig.scale = _rig.scale.lerp(Vector3(1.15, 0.45, 1.15), clampf(delta * 18.0, 0.0, 1.0))
		if char_id == "wolf":
			_slide_roll += delta * 14.0
			_rig.rotation.z = _slide_roll
		else:
			_rig.rotation.x = lerpf(_rig.rotation.x, 0.65, clampf(delta * 15.0, 0.0, 1.0))
		return

	_rig.scale = _rig.scale.lerp(_squash, clampf(delta * 16.0, 0.0, 1.0))

	if not is_grounded:
		if char_id == "fox":
			_jump_spin = minf(TAU, _jump_spin + delta * 12.5)
			_rig.rotation.x = -_jump_spin
		elif char_id == "wolf":
			_rig.rotation.x = lerpf(_rig.rotation.x, 0.42, clampf(delta * 12.0, 0.0, 1.0))
			_arm_r.rotation.x = -1.55
			_arm_l.rotation.x = 0.4
		else:
			_rig.rotation.x = lerpf(_rig.rotation.x, 0.12, clampf(delta * 10.0, 0.0, 1.0))
			_arm_l.rotation.x = -0.9
			_arm_r.rotation.x = 0.65
		_leg_l.rotation.x = 0.55
		_leg_r.rotation.x = -0.45
		return

	_rig.rotation.x = lerpf(_rig.rotation.x, 0.12, clampf(delta * 12.0, 0.0, 1.0))
	_run_time += delta * (16.0 * speed_factor)
	var swing := sin(_run_time) * 0.95
	_leg_l.rotation.x = swing
	_leg_r.rotation.x = -swing

	if char_id == "cat":
		_arm_l.rotation.x = 1.15 + sin(_run_time) * 0.15
		_arm_r.rotation.x = 1.15 - sin(_run_time) * 0.15
	else:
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
		if char_id == "cat":
			_lane_spin = TAU * float(dir)

func jump() -> void:
	if is_grounded:
		is_sliding = false
		_slide_roll = 0.0
		_jump_spin = 0.0
		var j_vel := JUMP_VELOCITY * (1.14 if (char_id == "panda" or char_id == "frog") else 1.0)
		velocity_y = j_vel
		_squash = Vector3(0.78, 1.32, 0.78) if char_id == "frog" else Vector3(0.82, 1.25, 0.82)
		is_grounded = false
		GameManager.record_mission("jumps", 1)
		SoundManager.play("jump")

func slide() -> void:
	if not is_grounded:
		velocity_y = -34.0
	is_sliding = true
	slide_timer = 0.55

func activate_invincibility(duration: float = 2.5) -> void:
	is_invincible = true
	await get_tree().create_timer(duration).timeout
	if is_instance_valid(self):
		is_invincible = false

func get_player_height() -> float:
	return 1.0 if is_sliding else 2.2
