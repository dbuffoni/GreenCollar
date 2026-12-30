shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Permanent marks: INSTANCE_CUSTOM.x = type (0 hole, 1 blood, 2 burn), .y = seed
global uniform bool gentle;
varying flat vec2 k;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + 1.0), f.x), f.y); }
void vertex() { k = INSTANCE_CUSTOM.xy; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float q = n(p * 4.0 + k.y * 50.0) * 0.6 + n(p * 11.0 + k.y * 90.0) * 0.4;
	if (k.x < 0.5) {
		float hole = 1.0 - smoothstep(0.16, 0.24, r + (q - 0.5) * 0.12);
		float crater = 1.0 - smoothstep(0.35, 0.75, r + (q - 0.5) * 0.7);
		ALBEDO = mix(vec3(0.5, 0.48, 0.45), vec3(0.01), hole);
		ALPHA = max(hole, crater * 0.75);
	} else if (k.x < 1.5) {
		float drip = smoothstep(0.1, 0.0, abs(p.x + (n(vec2(floor(p.x * 7.0), k.y * 9.0)) - 0.5) * 0.02) - 0.02) * step(0.0, p.y) * step(p.y, 0.85);
		float d = r + (q - 0.5) * 1.3;
		ALBEDO = vec3(0.16, 0.006, 0.004);
		ROUGHNESS = 0.25;
		ALPHA = max(1.0 - smoothstep(0.42, 0.55, d), drip * 0.7) * (gentle ? 0.0 : 0.9);
	} else {
		ALBEDO = vec3(0.012, 0.01, 0.009);
		ALPHA = (1.0 - smoothstep(0.15, 0.95, r + (q - 0.5) * 0.6)) * 0.85;
	}
}
