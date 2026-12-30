shader_type spatial;
render_mode depth_draw_never, shadows_disabled;
global uniform bool gentle;
varying flat float seed;
void vertex() { seed = float(INSTANCE_ID) * 7.31; }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(12.99, 78.2)), dot(i + vec2(1, 0), vec2(12.99, 78.2)), dot(i + vec2(0, 1), vec2(12.99, 78.2)), dot(i + 1.0, vec2(12.99, 78.2)))) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p) + (n(p * 3.0 + seed) - 0.5) * 0.9 + (n(p * 9.0 + seed) - 0.5) * 0.35;
	ALBEDO = vec3(0.055, 0.003, 0.002);
	ROUGHNESS = 0.3;
	ALPHA = (1.0 - smoothstep(0.5, 0.62, d)) * (gentle ? 0.0 : 0.88);
}
