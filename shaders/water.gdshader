shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx, diffuse_burley;

uniform vec3 shallow_color : source_color = vec3(0.23, 0.42, 0.38);
uniform vec3 deep_color : source_color = vec3(0.05, 0.13, 0.16);
uniform vec3 sky_tint : source_color = vec3(0.48, 0.60, 0.68);
uniform sampler2D normal_a : filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_b : filter_linear_mipmap, repeat_enable;
uniform float flow_speed = 0.035;
uniform float wave_scale = 0.11;
uniform float normal_strength = 0.55;
uniform float roughness_base = 0.07;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = world_pos.xz;
	vec2 ta = (uv - vec2(0.18, 0.97) * TIME * flow_speed * 9.0) * wave_scale;
	vec2 tb = (uv - vec2(-0.22, 0.92) * TIME * flow_speed * 6.0) * wave_scale * 1.9;
	vec2 na = texture(normal_a, ta).rg * 2.0 - 1.0;
	vec2 nb = texture(normal_b, tb).rg * 2.0 - 1.0;
	vec2 slope = (na + nb * 0.7) * normal_strength;
	// лёгкая рябь от ветра
	slope += vec2(sin(uv.x * 0.35 + TIME * 0.7), cos(uv.y * 0.28 - TIME * 0.5)) * 0.045;
	vec3 nw = normalize(vec3(slope.x, 1.0, slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(normalize(VIEW), normalize(NORMAL)), 0.0, 1.0), 4.0);
	float ripple = clamp(0.5 + slope.x * 0.9 + slope.y * 0.6, 0.0, 1.0);
	vec3 base = mix(deep_color, shallow_color, 0.45 + 0.30 * ripple);
	ALBEDO = mix(base, sky_tint, fres * 0.62);
	ROUGHNESS = roughness_base;
	METALLIC = 0.15;
	SPECULAR = 0.72;
}