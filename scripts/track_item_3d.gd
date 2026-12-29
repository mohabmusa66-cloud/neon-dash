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
			top_y = 2.6
			bottom_y = 0.0
			has_ramp = (kind == Kind.RAMP_TRAIN)
			if randf() < 0.35 and not has_ramp:
				extra_speed = 8.0 # Moving subway train!

			var body_mat := StandardMaterial3D.new()
			body_mat.albedo_color = Color(0.14, 0.28, 0.55) if not has_ramp else Color(0.18, 0.45, 0.38)
			body_mat.roughness = 0.35
			body_mat.metallic = 0.3
			_add_box(Vector3(2.35, 2.6, 12.0), body_mat, Vector3(0, 1.3, 0))

			# Glowing roof stripe
			var stripe_mat := StandardMaterial3D.new()
			stripe_mat.albedo_color = Color(0.0, 0.95, 0.85)
			stripe_mat.emission_enabled = true
			stripe_mat.emission = Color(0.0, 0.95, 0.85)
			_add_box(Vector3(2.4, 0.14, 12.02), stripe_mat, Vector3(0, 2.53, 0))

			# Headlights on front (+Z)
			var light_mat := StandardMaterial3D.new()
			light_mat.albedo_color = Color(1.0, 0.95, 0.7)
			light_mat.emission_enabled = true
			light_mat.emission = Color(1.0, 0.9, 0.5) * 1.5
			_add_box(Vector3(0.45, 0.28, 0.15), light_mat, Vector3(-0.65, 0.8, 6.02))
			_add_box(Vector3(0.45, 0.28, 0.15), light_mat, Vector3(0.65, 0.8, 6.02))

			# Optional sloped ramp at front (+Z)
			if has_ramp:
				var ramp_mat := StandardMaterial3D.new()
				ramp_mat.albedo_color = Color(1.0, 0.7, 0.1)
				ramp_mat.emission_enabled = true
				ramp_mat.emission = Color(0.6, 0.35, 0.0)
				var ramp := _add_box(Vector3(2.3, 0.25, 5.2), ramp_mat, Vector3(0, 1.25, 8.2))
				ramp.rotation.x = deg_to_rad(30.0)

		Kind.LOW_BARRIER:
			half_width = 1.15
			half_length = 0.45
			top_y = 1.05
			bottom_y = 0.0
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(1.0, 0.2, 0.3)
			mat.emission_enabled = true
			mat.emission = Color(0.8, 0.1, 0.2)
			_add_box(Vector3(2.3, 1.0, 0.45), mat, Vector3(0, 0.5, 0))
			var top_mat := StandardMaterial3D.new()
			top_mat.albedo_color = Color(1.0, 0.9, 0.2)
			top_mat.emission_enabled = true
			top_mat.emission = Color(0.9, 0.8, 0.1)
			_add_box(Vector3(2.35, 0.2, 0.5), top_mat, Vector3(0, 0.95, 0))

		Kind.HIGH_BARRIER:
			# Overhead sign — must SLIDE UNDER!
			half_width = 1.15
			half_length = 0.45
			bottom_y = 1.25
			top_y = 3.6
			var sign_mat := StandardMaterial3D.new()
			sign_mat.albedo_color = Color(1.0, 0.55, 0.0)
			sign_mat.emission_enabled = true
			sign_mat.emission = Color(0.9, 0.4, 0.0)
			_add_box(Vector3(2.35, 1.35, 0.45), sign_mat, Vector3(0, 2.0, 0))
			# Side legs
			var leg_mat := StandardMaterial3D.new()
			leg_mat.albedo_color = Color(0.3, 0.35, 0.45)
			_add_box(Vector3(0.2, 2.7, 0.25), leg_mat, Vector3(-1.15, 1.35, 0))
			_add_box(Vector3(0.2, 2.7, 0.25), leg_mat, Vector3(1.15, 1.35, 0))

		Kind.COIN:
			half_width = 0.75
			half_length = 0.75
			var mi := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.42
			cyl.bottom_radius = 0.42
			cyl.height = 0.14
			mi.mesh = cyl
			mi.rotation.x = deg_to_rad(90.0)
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(1.0, 0.85, 0.1)
			mat.metallic = 0.8
			mat.roughness = 0.2
			mat.emission_enabled = true
			mat.emission = Color(0.8, 0.6, 0.0)
			mi.material_override = mat
			add_child(mi)

		Kind.MAGNET:
			_build_powerup(Color(1.0, 0.2, 0.45))

		Kind.SHIELD:
			_build_powerup(Color(0.2, 0.9, 1.0))

		Kind.MULTIPLIER:
			_build_powerup(Color(0.7, 0.3, 1.0))

func _build_powerup(col: Color) -> void:
	half_width = 0.85
	half_length = 0.85
	var mi := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.5
	sph.height = 1.0
	mi.mesh = sph
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col * 1.2
	mi.material_override = mat
	add_child(mi)

func _add_box(sz: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi

func is_pickup() -> bool:
	return kind >= Kind.COIN

func get_ramp_y_at(z_pos: float) -> float:
	# Ramp spans from z = position.z + 6.0 to position.z + 10.5
	var front_z := position.z + 10.5
	var train_front_z := position.z + 6.0
	if z_pos <= front_z and z_pos >= train_front_z:
		var t := (front_z - z_pos) / (front_z - train_front_z)
		return clampf(t, 0.0, 1.0) * 2.6
	return 0.0
