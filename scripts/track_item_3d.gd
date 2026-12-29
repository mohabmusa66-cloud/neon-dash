extends Node3D

enum Kind {
	TRAIN,
	RAMP_TRAIN,
	LOW_BARRIER,
	HIGH_BARRIER,
	COIN,
	MAGNET,
	SHIELD,
	MULTIPLIER
}

var kind: Kind = Kind.LOW_BARRIER
var lane: int = 1
var extra_speed: float = 0.0
var half_length: float = 0.6
var half_width: float = 1.1
var top_y: float = 0.0
var bottom_y: float = 0.0
var has_ramp: bool = false
var collected: bool = false

func setup(p_kind: Kind, p_lane: int, p_pos: Vector3) -> void:
	kind = p_kind
	lane = p_lane
	position = p_pos
	_build_mesh()

func _build_mesh() -> void:
	match kind:
		Kind.TRAIN, Kind.RAMP_TRAIN:
			half_width = 1.2
			half_length = 6.0
			top_y = 2.65
			bottom_y = 0.0
			has_ramp = (kind == Kind.RAMP_TRAIN)
			if randf() < 0.35 and not has_ramp:
				extra_speed = 8.0

			var palettes := [
				{"main": Color(0.16, 0.45, 0.88), "stripe": Color(1.0, 0.82, 0.14), "key": "tr_blue"},
				{"main": Color(0.86, 0.22, 0.25), "stripe": Color(1.0, 0.92, 0.85), "key": "tr_red"},
				{"main": Color(0.14, 0.64, 0.48), "stripe": Color(1.0, 0.65, 0.15), "key": "tr_green"},
				{"main": Color(0.88, 0.52, 0.14), "stripe": Color(0.2, 0.32, 0.65), "key": "tr_orange"}
			]
			var pal: Dictionary = palettes[randi() % palettes.size()]
			var body_mat := CartoonStyle.make_mat(Color.WHITE, 0.35, 0.2, 0.0, true)
			body_mat.albedo_texture = ProceduralTextures.get_train_side_tex(pal["main"], pal["stripe"], pal["key"])

			var roof_mat := CartoonStyle.make_mat(Color(0.92, 0.94, 0.98), 0.4, 0.15, 0.0, true)
			var win_mat := CartoonStyle.make_mat(Color(0.18, 0.34, 0.48), 0.08, 0.35, 0.22, false)
			var door_mat := CartoonStyle.make_mat(Color(0.76, 0.82, 0.9), 0.35, 0.25, 0.0, false)
			var dark_mat := CartoonStyle.make_mat(Color(0.16, 0.18, 0.24), 0.5, 0.4, 0.0, true)
			var light_mat := CartoonStyle.make_mat(Color(1.0, 0.95, 0.65), 0.1, 0.0, 1.8, false)

			# Main train carriage + undercarriage
			_add_box(Vector3(2.35, 2.25, 11.8), body_mat, Vector3(0, 1.38, 0))
			_add_box(Vector3(2.1, 0.28, 11.4), dark_mat, Vector3(0, 0.24, 0))

			# 3D Subway Wheels / Bogies
			for wz in [-4.2, -2.6, 2.6, 4.2]:
				for side in [-0.95, 0.95]:
					var wheel := MeshInstance3D.new()
					var cyl := CylinderMesh.new()
					cyl.top_radius = 0.22
					cyl.bottom_radius = 0.22
					cyl.height = 0.14
					wheel.mesh = cyl
					wheel.rotation.z = deg_to_rad(90.0)
					wheel.material_override = dark_mat
					wheel.position = Vector3(side, 0.22, wz)
					add_child(wheel)

			# Roof cap + AC vents
			_add_box(Vector3(2.15, 0.24, 11.6), roof_mat, Vector3(0, 2.56, 0))
			_add_box(Vector3(1.2, 0.18, 1.8), dark_mat, Vector3(0, 2.74, -2.8))
			_add_box(Vector3(1.2, 0.18, 1.8), dark_mat, Vector3(0, 2.74, 2.8))

			# Front windshield, destination board, bumper & headlights (+Z)
			_add_box(Vector3(1.75, 0.72, 0.1), win_mat, Vector3(0, 1.75, 5.92))
			_add_box(Vector3(1.2, 0.22, 0.12), dark_mat, Vector3(0, 2.26, 5.92))
			_add_box(Vector3(2.42, 0.3, 0.42), dark_mat, Vector3(0, 0.32, 5.96))
			_add_box(Vector3(0.42, 0.24, 0.14), light_mat, Vector3(-0.68, 0.85, 5.93))
			_add_box(Vector3(0.42, 0.24, 0.14), light_mat, Vector3(0.68, 0.85, 5.93))

			# Side passenger doors & windows
			for wz in [-3.8, 0.0, 3.8]:
				_add_box(Vector3(2.38, 1.75, 1.2), door_mat, Vector3(0, 1.22, wz))
				_add_box(Vector3(2.4, 0.72, 0.9), win_mat, Vector3(0, 1.62, wz))
			for wz in [-1.9, 1.9]:
				_add_box(Vector3(2.38, 0.68, 1.6), win_mat, Vector3(0, 1.66, wz))

			# Optional sloped Subway Ramp at front (+Z)
			if has_ramp:
				var ramp_mat := CartoonStyle.make_mat(Color.WHITE, 0.4, 0.1, 0.1, true)
				ramp_mat.albedo_texture = ProceduralTextures.get_hazard_stripe_tex(Color(1.0, 0.76, 0.12), Color(0.92, 0.42, 0.08), "ramp_stripe")
				var ramp := _add_box(Vector3(2.3, 0.25, 5.2), ramp_mat, Vector3(0, 1.28, 8.2))
				ramp.rotation.x = deg_to_rad(30.0)

		Kind.LOW_BARRIER:
			half_width = 1.15
			half_length = 0.45
			top_y = 1.05
			bottom_y = 0.0
			var stripe_mat := CartoonStyle.make_mat(Color.WHITE, 0.4, 0.0, 0.05, true)
			stripe_mat.albedo_texture = ProceduralTextures.get_hazard_stripe_tex(Color(0.96, 0.18, 0.22), Color(0.98, 0.98, 1.0), "rw_hazard")
			var leg_mat := CartoonStyle.make_mat(Color(0.25, 0.28, 0.35), 0.5, 0.2, 0.0, true)
			_add_box(Vector3(2.32, 0.52, 0.32), stripe_mat, Vector3(0, 0.78, 0))
			_add_box(Vector3(0.2, 0.6, 0.25), leg_mat, Vector3(-0.95, 0.3, 0))
			_add_box(Vector3(0.2, 0.6, 0.25), leg_mat, Vector3(0.95, 0.3, 0))

		Kind.HIGH_BARRIER:
			half_width = 1.15
			half_length = 0.45
			bottom_y = 1.25
			top_y = 3.6
			var sign_mat := CartoonStyle.make_mat(Color.WHITE, 0.35, 0.05, 0.08, true)
			sign_mat.albedo_texture = ProceduralTextures.get_hazard_stripe_tex(Color(1.0, 0.82, 0.12), Color(0.14, 0.16, 0.2), "yb_hazard")
			var leg_mat := CartoonStyle.make_mat(Color(0.28, 0.32, 0.4), 0.5, 0.2, 0.0, true)
			_add_box(Vector3(2.35, 1.25, 0.38), sign_mat, Vector3(0, 2.0, 0))
			_add_box(Vector3(0.22, 2.7, 0.24), leg_mat, Vector3(-1.15, 1.35, 0))
			_add_box(Vector3(0.22, 2.7, 0.24), leg_mat, Vector3(1.15, 1.35, 0))

		Kind.COIN:
			half_width = 0.75
			half_length = 0.75
			var mi := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.42
			cyl.bottom_radius = 0.42
			cyl.height = 0.14
			cyl.radial_segments = 16
			mi.mesh = cyl
			mi.rotation.x = deg_to_rad(90.0)
			mi.material_override = CartoonStyle.make_mat(Color(1.0, 0.86, 0.14), 0.2, 0.65, 0.4, true)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			add_child(mi)

		Kind.MAGNET:
			_build_powerup(Color(1.0, 0.22, 0.45))

		Kind.SHIELD:
			_build_powerup(Color(0.2, 0.88, 1.0))

		Kind.MULTIPLIER:
			_build_powerup(Color(0.68, 0.3, 1.0))

func _build_powerup(col: Color) -> void:
	half_width = 0.85
	half_length = 0.85
	var mi := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.46
	sph.height = 0.92
	sph.radial_segments = 16
	sph.rings = 10
	mi.mesh = sph
	mi.material_override = CartoonStyle.make_mat(col, 0.2, 0.1, 0.8, true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)

	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.56
	tor.outer_radius = 0.64
	ring.mesh = tor
	ring.material_override = CartoonStyle.make_mat(Color.WHITE, 0.2, 0.0, 0.6, false)
	ring.rotation.x = deg_to_rad(60.0)
	add_child(ring)

func _add_box(sz: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)
	return mi

func is_pickup() -> bool:
	return kind >= Kind.COIN

func get_ramp_y_at(z_pos: float) -> float:
	var front_z := position.z + 10.5
	var train_front_z := position.z + 6.0
	if z_pos <= front_z and z_pos >= train_front_z:
		var t := (front_z - z_pos) / (front_z - train_front_z)
		return clampf(t, 0.0, 1.0) * 2.65
	return 0.0
