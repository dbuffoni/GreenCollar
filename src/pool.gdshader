shader_type spatial;
render_mode depth_draw_never, shadows_disabled;
// Chiazza sul pavimento: acqua (scura e lucida) o acido (verde, con bolle).
uniform vec4 tint : source_color;
uniform float acid = 0.0;
uniform float seed = 0.0;
uniform float grow = 1.0;
uniform float fade = 1.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233)) + seed) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float edge = 0.70 + 0.28 * n2(p * 2.6 + seed);
	float r = length(p) / max(grow, 0.05);
	float a = 1.0 - smoothstep(edge - 0.10, edge, r);
	vec2 c = p * 7.0 + seed;
	vec2 cell = floor(c), q = fract(c) - 0.5;
	float beat = fract(TIME * (0.5 + h(cell)) + h(cell + 3.0));
	float ring = smoothstep(0.06, 0.0, abs(length(q) - beat * 0.36)) * (1.0 - beat) * acid;
	float rip = n2(p * 9.0 + TIME * 0.35) * 0.5 + n2(p * 17.0 - TIME * 0.3) * 0.5;
	ALBEDO = tint.rgb * (0.65 + 0.55 * rip) + ring * vec3(0.5, 0.6, 0.15);
	EMISSION = tint.rgb * acid * (0.07 + 0.35 * ring);
	ROUGHNESS = mix(0.05, 0.3, acid);
	SPECULAR = 0.8;
	NORMAL_MAP = normalize(vec3((rip - 0.5) * 0.7 + 0.5, (n2(p * 9.0 + 7.0 - TIME * 0.3) - 0.5) * 0.7 + 0.5, 1.0));
	ALPHA = a * tint.a * fade;
}
