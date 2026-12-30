shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
// Glass of a door: wear 0 = whole, then cracks from the blow outwards, then pieces missing, 1 = only splinters left in the frame.
uniform float wear = 0.0;
uniform float seed = 0.0;
uniform vec2 size = vec2(0.34, 0.80);
vec2 h2(vec2 p) {
	uvec2 q = uvec2(ivec2(round(p)) + ivec2(int(seed * 50.0) + 100)) * uvec2(1597334673u, 3812015801u);      // whole numbers: the same everywhere on the pane
	uint a = (q.x ^ q.y) * 1597334673u;
	uint b = (a ^ (a >> 15u)) * 3812015801u;
	return vec2(float(a >> 8u), float(b >> 8u)) / 16777216.0;
}
void fragment() {
	vec2 at = UV * size;
	vec2 p = at * 11.0;
	vec2 n = floor(p), f = fract(p), near = vec2(0.0), cell = vec2(0.0);
	float best = 9.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 g = vec2(float(i), float(j));
		vec2 r = g + h2(n + g) - f;
		float d = dot(r, r);
		if (d < best) { best = d; near = r; cell = g; }
	}
	float line = 9.0;      // distance from the nearest crack
	for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) {
		vec2 g = cell + vec2(float(i), float(j));
		vec2 r = g + h2(n + g) - f;
		if (dot(near - r, near - r) > 0.0001) { line = min(line, dot(0.5 * (near + r), normalize(r - near))); }
	}
	vec2 mid = (p + near) / 11.0;                                                   // centre of this piece, in metres
	vec2 blow = size * vec2(0.5, 0.45) + (h2(vec2(3.0, 7.0)) - 0.5) * vec2(0.12, 0.3);
	vec2 e = min(mid, size - mid);
	float hold = 0.45 * h2(n + cell).x + 0.9 * (1.0 - smoothstep(0.0, 0.10, min(e.x, e.y))) + 1.1 * distance(mid, blow);
	if (wear > 0.5 && hold < (wear - 0.5) * 2.1) { discard; }
	float crack = (1.0 - smoothstep(0.008, 0.035, line)) * step(distance(at, blow), wear * 1.1) * step(0.01, wear);
	ALBEDO = mix(vec3(0.20, 0.27, 0.29), vec3(0.85, 0.93, 0.95), crack);
	ALPHA = mix(0.42, 0.9, crack);
	ROUGHNESS = 0.12;
	SPECULAR = 0.7;
}
