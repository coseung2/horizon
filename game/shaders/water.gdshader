shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform vec4 deep : source_color = vec4(0.10, 0.33, 0.42, 1.0);
uniform vec4 sky_tint : source_color = vec4(0.62, 0.80, 0.86, 1.0);
uniform float clarity = 0.72;

varying vec3 world_pos;

float wave(vec2 p, vec2 dir, float freq, float speed) {
	return sin(dot(p, dir) * freq + TIME * speed);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += (wave(world_pos.xz, vec2(0.8, 0.6), 0.05, 0.9) + wave(world_pos.xz, vec2(-0.4, 0.9), 0.08, 1.3)) * 0.12;
}

void fragment() {
	vec2 p = world_pos.xz;
	float dx = cos(dot(p, vec2(0.8, 0.6)) * 0.21 + TIME * 1.4) * 0.8 + cos(dot(p, vec2(-0.5, 0.85)) * 0.37 + TIME * 1.9) * 0.5;
	float dz = cos(dot(p, vec2(0.3, -0.95)) * 0.27 + TIME * 1.1) * 0.7 + cos(dot(p, vec2(0.9, 0.2)) * 0.43 + TIME * 2.2) * 0.4;
	vec3 n = normalize(vec3(dx * 0.08, 1.0, dz * 0.08));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(deep.rgb, sky_tint.rgb, fres * 0.6);
	ALPHA = clamp(clarity + fres * 0.25, 0.0, 0.97);
	ROUGHNESS = 0.06;
	SPECULAR = 0.7;
	METALLIC = 0.0;
}
