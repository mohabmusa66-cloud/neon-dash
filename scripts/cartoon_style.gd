class_name CartoonStyle
extends RefCounted

## Shared helper for vibrant cartoon PBR materials with optional crisp dark outlines

static var _outline_mat: StandardMaterial3D = null

static func get_outline_material() -> StandardMaterial3D:
	if _outline_mat == null:
		_outline_mat = StandardMaterial3D.new()
		_outline_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_outline_mat.cull_mode = BaseMaterial3D.CULL_FRONT
		_outline_mat.albedo_color = Color(0.05, 0.06, 0.1)
		_outline_mat.grow = true
		_outline_mat.grow_amount = 0.032
	return _outline_mat

static func make_mat(color: Color, roughness: float = 0.45, metallic: float = 0.05, emission_strength: float = 0.0, with_outline: bool = false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	mat.rim_enabled = true
	mat.rim = 0.35
	mat.rim_tint = 0.4
	if emission_strength > 0.0:
		mat.emission_enabled = true
		mat.emission = color * emission_strength
	if with_outline:
		mat.next_pass = get_outline_material()
	return mat
