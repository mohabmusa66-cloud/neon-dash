shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_toon, specular_disabled;

uniform vec4 albedo_color : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_tex = false;
uniform vec2 uv_scale = vec2(1.0, 1.0);
uniform float emission_strength = 0.0;
uniform float rim_strength = 0.25;
uniform vec4 rim_color : source_color = vec4(0.65, 0.88, 1.0, 1.0);

void fragment() {
	vec2 uv = UV * uv_scale;
	vec3 base = albedo_color.rgb;
	if (use_tex) {
		base *= texture(albedo_tex, uv).rgb;
	}
	ALBEDO = base;
	ROUGHNESS = 0.92;
	SPECULAR = 0.0;
	if (emission_strength > 0.0) {
		EMISSION = base * emission_strength;
	}
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION += rim_color.rgb * fresnel * rim_strength;
}

void light() {
	float ndotl = dot(NORMAL, LIGHT);
	// Soft Subway Surfers cartoon ramp: warm lit side, cool sky-tinted shadow
	float band = smoothstep(-0.15, 0.35, ndotl);
	vec3 shadow_tint = vec3(0.48, 0.56, 0.78);
	vec3 lit = mix(shadow_tint, vec3(1.0, 0.98, 0.94), band);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * ATTENUATION * lit * 0.85;
}
