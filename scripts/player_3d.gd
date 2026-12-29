extends Node3D

signal crashed
signal landed

const LANES_X := [-3.0, 0.0, 3.0]
const LANE_SWITCH_SPEED := 15.0
const JUMP_VELOCITY := 14.5
const GRAVITY := 38.0
const SWIPE_THRESHOLD := 40.0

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

# 3D Humanoid-Animal Rig parts
var _rig: Node3D
var _torso: MeshInstance3D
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
	smat.albedo_color = Color(0.02, 0.03, 0.08, 0.45)
	_blob_shadow.material_override = smat
	_blob_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_blob_shadow)

func _build_animal_hero() -> void:
	_rig = Node3D.new()
	add_child(_rig)

	var outfit_mat := CartoonStyle.make_mat(_outfit_color, 0.4, 0.05, 0.08, true)
	var accent_mat := CartoonStyle.make_mat(_accent_color, 0.35, 0.05, 0.12, true)
	var fur_mat := CartoonStyle.make_mat(_fur_color, 0.55, 0.0, 0.0, true)
	var white_fur := CartoonStyle.make_mat(Color(0.98, 0.96, 0.92), 0.55, 0.0, 0.0, true)
	var pants_mat := CartoonStyle.make_mat(Color(0.14, 0.18, 0.32) if char_id != "bunny" else accent_mat.albedo_color, 0.55, 0.0, 0.0, true)
	var shoe_mat := CartoonStyle.make_mat(Color(0.98, 0.98, 1.0), 0.3, 0.0, 0.0, true)
	var eye_white := CartoonStyle.make_mat(Color.WHITE, 0.2, 0.0, 0.15, false)
	var eye_pupil := CartoonStyle.make_mat(Color(0.05, 0.06, 0.12), 0.1, 0.0, 0.0, false)
	var dark_mat := CartoonStyle.make_mat(Color(0.1, 0.1, 0.15), 0.4, 0.1, 0.0, true)
	var nose_mat := CartoonStyle.make_mat(Color(1.0, 0.45, 0.6) if (char_id == "cat" or char_id == "bunny") else Color(0.08, 0.08, 0.12), 0.25, 0.0, 0.0, false)

	# Humanoid Torso + Outfit Details
	_torso = _make_capsule(0.34, 0.88, outfit_mat, Vector3(0, 1.24, 0))
	_rig.add_child(_torso)
	_rig.add_child(_make_box(Vector3(0.36, 0.24, 0.12), accent_mat, Vector3(0, 1.08, -0.28)))

	# Head Group (Stylized Cartoon Animal Head on Humanoid Body)
	_head_group = Node3D.new()
	_head_group.position = Vector3(0, 2.02, 0)
	_head_group.scale = Vector3(1.12, 1.12, 1.12)
	_rig.add_child(_head_group)

	var head := _make_sphere(0.36, fur_mat, Vector3.ZERO)
	_head_group.add_child(head)

	# Eyes (Frog has big bulging eyes on top of head; others have expressive front eyes!)
	if char_id == "frog":
		for side in [-1.0, 1.0]:
			var bulge := _make_sphere(0.15, fur_mat, Vector3(side * 0.2, 0.34, -0.08))
			_head_group.add_child(bulge)
			var sclera := _make_sphere(0.12, eye_white, Vector3(side * 0.2, 0.36, -0.15))
			_head_group.add_child(sclera)
			var pupil := _make_sphere(0.065, eye_pupil, Vector3(side * 0.2, 0.36, -0.23))
			_head_group.add_child(pupil)
		# Wide frog smile
		_head_group.add_child(_make_box(Vector3(0.42, 0.07, 0.14), white_fur, Vector3(0, -0.08, -0.34)))
	else:
		# Animal Snout + Nose
		var snout := _make_sphere(0.16, white_fur if char_id != "lion" else fur_mat, Vector3(0, -0.08, -0.3))
		snout.scale = Vector3(1.2, 0.85, 1.0)
		_head_group.add_child(snout)
		var nose := _make_sphere(0.065, nose_mat, Vector3(0, -0.02, -0.43))
		_head_group.add_child(nose)

		for side in [-1.0, 1.0]:
			if char_id == "panda":
				var patch := _make_sphere(0.13, dark_mat, Vector3(side * 0.14, 0.06, -0.25))
				patch.scale = Vector3(1.1, 1.2, 0.5)
				_head_group.add_child(patch)
			var sclera := _make_sphere(0.092, eye_white, Vector3(side * 0.14, 0.07, -0.28))
			sclera.scale = Vector3(0.9, 1.2, 0.6)
			_head_group.add_child(sclera)
			var pupil := _make_sphere(0.052, eye_pupil, Vector3(side * 0.14, 0.07, -0.33))
			_head_group.add_child(pupil)
			var shine := _make_sphere(0.02, eye_white, Vector3(side * 0.14 + 0.022, 0.1, -0.37))
			_head_group.add_child(shine)

	# Animal Ears, Tails & Distinct Outfits
	match char_id:
		"fox":
			_ear_l = _build_pointed_ear(-0.22, 0.36, fur_mat, white_fur, -20.0)
			_ear_r = _build_pointed_ear(0.22, 0.36, fur_mat, white_fur, 20.0)
			_head_group.add_child(_ear_l)
			_head_group.add_child(_ear_r)
			# Skater Cap + Headphones + Backpack
			var cap := _make_sphere(0.36, accent_mat, Vector3(0, 0.08, 0.04))
			cap.scale = Vector3(1.0, 0.78, 1.04)
			_head_group.add_child(cap)
			_head_group.add_child(_make_box(Vector3(0.42, 0.06, 0.28), accent_mat, Vector3(0, 0.08, 0.36)))
			for side in [-1.0, 1.0]:
				var cup := _make_cylinder(0.11, 0.08, dark_mat, Vector3(side * 0.37, 0.02, 0.0))
				cup.rotation.z = deg_to_rad(90.0)
				_head_group.add_child(cup)
			_rig.add_child(_make_box(Vector3(0.44, 0.5, 0.22), accent_mat, Vector3(0, 1.28, 0.28)))
			_build_tail(fur_mat, white_fur, 0.18, 0.65)

		"cat":
			_ear_l = _build_pointed_ear(-0.22, 0.36, fur_mat, accent_mat, -16.0)
			_ear_r = _build_pointed_ear(0.22, 0.36, fur_mat, accent_mat, 16.0)
			_head_group.add_child(_ear_l)
			_head_group.add_child(_ear_r)
			# Ninja Sash Ribbons + Long Cat Tail
			_build_flowing_cape(accent_mat, 0.24, 1.66)
			_build_tail(fur_mat, accent_mat, 0.08, 0.85)

		"panda":
			# Round Black Panda Ears + Headband + Varsity Belt
			for side in [-1.0, 1.0]:
				var ear := _make_sphere(0.14, dark_mat, Vector3(side * 0.26, 0.32, 0.0))
				_head_group.add_child(ear)
			var band := _make_cylinder(0.37, 0.1, accent_mat, Vector3(0, 0.18, 0))
			_head_group.add_child(band)
			_rig.add_child(_make_box(Vector3(0.62, 0.14, 0.42), accent_mat, Vector3(0, 0.92, 0)))
			_build_tail(dark_mat, dark_mat, 0.14, 0.28)

		"wolf":
			_ear_l = _build_pointed_ear(-0.22, 0.38, fur_mat, dark_mat, -15.0)
			_ear_r = _build_pointed_ear(0.22, 0.38, fur_mat, dark_mat, 15.0)
			_head_group.add_child(_ear_l)
			_head_group.add_child(_ear_r)
			# Hero Sunglasses + Chest Star + Flowing Golden Cape + Wolf Tail
			_head_group.add_child(_make_box(Vector3(0.56, 0.14, 0.12), dark_mat, Vector3(0, 0.07, -0.35)))
			_rig.add_child(_make_box(Vector3(0.22, 0.22, 0.08), accent_mat, Vector3(0, 1.38, -0.32)))
			_build_flowing_cape(accent_mat, 0.56, 1.62)
			_build_tail(fur_mat, white_fur, 0.15, 0.6)

		"bunny":
			# Tall Floppy Bunny Ears + Fluffy Cotton Tail + Sport Collar
			_ear_l = _build_bunny_ear(-0.15, 0.36, fur_mat, accent_mat)
			_ear_r = _build_bunny_ear(0.15, 0.36, fur_mat, accent_mat)
			_head_group.add_child(_ear_l)
			_head_group.add_child(_ear_r)
			_rig.add_child(_make_cylinder(0.35, 0.14, white_fur, Vector3(0, 1.62, 0)))
			_build_tail(white_fur, white_fur, 0.16, 0.26)

		"lion":
			# Big Fluffy Lion Mane Ring + Round Ears + Gold Chain + Tufted Tail
			for a in range(10):
				var ang := float(a) * TAU / 10.0
				var tuft := _make_sphere(0.19, accent_mat, Vector3(cos(ang) * 0.32, sin(ang) * 0.32, 0.05))
				_head_group.add_child(tuft)
			for side in [-1.0, 1.0]:
				_head_group.add_child(_make_sphere(0.11, fur_mat, Vector3(side * 0.28, 0.3, 0.0)))
			var gold_mat := CartoonStyle.make_mat(Color(1.0, 0.85, 0.15), 0.2, 0.7, 0.3, false)
			_rig.add_child(_make_cylinder(0.34, 0.1, gold_mat, Vector3(0, 1.56, -0.02)))
			_build_tail(fur_mat, accent_mat, 0.08, 0.8)

		"frog":
			# Hip-Hop Backwards Cap + Gold Chain
			var cap := _make_sphere(0.34, accent_mat, Vector3(0, 0.1, 0.08))
			cap.scale = Vector3(1.0, 0.65, 1.0)
			_head_group.add_child(cap)
			_head_group.add_child(_make_box(Vector3(0.4, 0.06, 0.28), accent_mat, Vector3(0, 0.1, 0.38)))
			_rig.add_child(_make_box(Vector3(0.58, 0.18, 0.44), accent_mat, Vector3(0, 1.0, 0)))

	# Humanoid Arms & Legs (with Animal Fur Hands + Chunky Sneakers)
	_arm_l = _build_limb(-0.44, 1.56, 0.115, 0.48, outfit_mat, fur_mat, 0.125)
	_arm_r = _build_limb(0.44, 1.56, 0.115, 0.48, outfit_mat, fur_mat, 0.125)
	_rig.add_child(_arm_l)
	_rig.add_child(_arm_r)

	_leg_l = _build_leg(-0.19, 0.82, pants_mat, shoe_mat)
	_leg_r = _build_leg(0.19, 0.82, pants_mat, shoe_mat)
	_rig.add_child(_leg_l)
	_rig.add_child(_leg_r)

	# Hoverboard / Shield ring
	_shield_mesh = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.92
	torus.outer_radius = 1.06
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

func _build_pointed_ear(x: float, y: float, outer_mat: Material, inner_mat: Material, tilt_deg: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(x, y, 0.0)
	pivot.rotation.z = deg_to_rad(tilt_deg)
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.01
	cm.bottom_radius = 0.14
	cm.height = 0.32
	cone.mesh = cm
	cone.material_override = outer_mat
	cone.position = Vector3(0, 0.14, 0)
	pivot.add_child(cone)
	var inner := MeshInstance3D.new()
	var icm := CylinderMesh.new()
	icm.top_radius = 0.01
	icm.bottom_radius = 0.08
	icm.height = 0.22
	inner.mesh = icm
	inner.material_override = inner_mat
	inner.position = Vector3(0, 0.12, -0.05)
	pivot.add_child(inner)
	return pivot

func _build_bunny_ear(x: float, y: float, fur_mat: Material, inner_mat: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(x, y, 0.0)
	pivot.add_child(_make_capsule(0.095, 0.56, fur_mat, Vector3(0, 0.26, 0)))
	pivot.add_child(_make_capsule(0.055, 0.42, inner_mat, Vector3(0, 0.25, -0.05)))
	return pivot

func _build_tail(fur_mat: Material, tip_mat: Material, rad: float, len: float) -> void:
	_tail_group = Node3D.new()
	_tail_group.position = Vector3(0, 0.85, 0.28)
	_tail_group.add_child(_make_capsule(rad, len, fur_mat, Vector3(0, 0.08, len * 0.42)))
	_tail_group.add_child(_make_sphere(rad * 1.1, tip_mat, Vector3(0, 0.08, len * 0.85)))
	_tail_group.rotation.x = deg_to_rad(30.0)
	_rig.add_child(_tail_group)

func _build_flowing_cape(mat: Material, width: float, start_y: float) -> void:
	for i in range(3):
		var seg := _make_box(Vector3(width - i * 0.04, 0.08, 0.36), mat, Vector3(0, start_y, 0.24 + i * 0.3))
		_rig.add_child(seg)
		_cape_segments.append(seg)

func _build_limb(x: float, y: float, rad: float, len: float, sleeve_mat: Material, hand_mat: Material, hand_rad: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(x, y, 0)
	pivot.add_child(_make_capsule(rad, len, sleeve_mat, Vector3(0, -len * 0.5, 0)))
	pivot.add_child(_make_sphere(hand_rad, hand_mat, Vector3(0, -len - 0.04, 0)))
	return pivot

func _build_leg(x: float, y: float, leg_mat: Material, shoe_mat: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(x, y, 0)
	pivot.add_child(_make_capsule(0.135, 0.54, leg_mat, Vector3(0, -0.32, 0)))
	var upper_mat := CartoonStyle.make_mat(_accent_color, 0.35, 0.0, 0.05, true)
	pivot.add_child(_make_box(Vector3(0.28, 0.09, 0.48), shoe_mat, Vector3(0, -0.77, -0.08)))
	pivot.add_child(_make_box(Vector3(0.26, 0.14, 0.42), upper_mat, Vector3(0, -0.66, -0.06)))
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

	# Bunny & Frog gentle glide / high hop feel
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
	_wind_time += delta * (14.5 * speed_factor)

	for i in range(_cape_segments.size()):
		var seg := _cape_segments[i]
		var wave := sin(_wind_time - float(i) * 1.1) * (0.06 + float(i) * 0.05)
		seg.position.y = 1.62 + wave + float(i) * 0.02
		seg.position.x = cos(_wind_time * 0.8 - float(i) * 0.9) * (0.035 * float(i + 1))
		seg.rotation.x = wave * 1.6

	if _tail_group:
		_tail_group.rotation.y = sin(_wind_time * 0.95) * 0.45

	if char_id == "bunny" and _ear_l and _ear_r:
		var flap := sin(_wind_time * (1.8 if not is_grounded else 0.9)) * (0.45 if not is_grounded else 0.16)
		_ear_l.rotation.z = deg_to_rad(12.0) + flap
		_ear_r.rotation.z = deg_to_rad(-12.0) - flap

	if absf(_lane_spin) > 0.05:
		_lane_spin = lerpf(_lane_spin, 0.0, clampf(delta * 10.0, 0.0, 1.0))
	else:
		_lane_spin = 0.0
	_rig.rotation.y = _lane_spin
	_rig.rotation.z = clampf(-dx * 0.16, -0.38, 0.38)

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
			_jump_spin = minf(TAU, _jump_spin + delta * 11.5)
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
	_run_time += delta * (13.5 * speed_factor)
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
	_head_group.rotation.y = sin(_run_time * 0.5) * 0.09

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
