shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

// Per-instance data (MultiMesh custom): rgb = tint for pure-white parts (flower petals),
// a = brightness jitter 0..1 for everything else.
uniform float sway = 1.0;

varying vec3 tint;

void vertex() {
	vec3 wpos = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float h = max(VERTEX.y, 0.0);
	float t = TIME * 1.4 + wpos.x * 0.045 + wpos.z * 0.06;
	float s = sin(t) * 0.6 + sin(t * 2.3 + 1.7) * 0.25;
	VERTEX.x += s * sway * h * h * 0.006;
	VERTEX.z += s * sway * h * h * 0.004;
	float k = 0.82 + INSTANCE_CUSTOM.a * 0.36;
	float white = step(0.9, min(COLOR.r, min(COLOR.g, COLOR.b)));
	tint = mix(COLOR.rgb * k, INSTANCE_CUSTOM.rgb, white);
}

void fragment() {
	ALBEDO = tint;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
