class_name CartoonStyle
extends RefCounted

## Subway Surfers style matte cartoon shader material factory (zero plastic glare, no jagged outlines)

static var _toon_shader: Shader = null

static func _get_shader() -> Shader:
	if _toon_shader == null:
		_toon_shader = preload("res://shaders/subway_toon.gdshader")
	return _toon_shader

static func make_mat(color: Color, _roughness: float = 0.9, _metallic: float = 0.0, emission_strength: float = 0.0, _with_outline: bool = false, tex: Texture2D = null, uv_scale: Vector2 = Vector2.ONE) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _get_shader()
	mat.set_shader_parameter("albedo_color", color)
	mat.set_shader_parameter("emission_strength", emission_strength)
	mat.set_shader_parameter("rim_strength", 0.22)
	mat.set_shader_parameter("uv_scale", uv_scale)
	if tex != null:
		mat.set_shader_parameter("use_tex", true)
		mat.set_shader_parameter("albedo_tex", tex)
	else:
		mat.set_shader_parameter("use_tex", false)
	return mat
