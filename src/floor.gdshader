shader_type spatial;
uniform vec2 room = vec2(18.0, 13.0);
uniform float grid = 0.0;
uniform sampler2D tint : filter_nearest, repeat_disable;
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	bool in_room = wp.x > 0.0 && wp.z > 0.0 && wp.x < room.x && wp.z < room.y;
	vec2 tile = floor(wp.xz);
	float n = h(floor(wp.xz * 90.0));
	vec3 c = texture(tint, wp.xz / room).rgb * mix(0.88, 1.14, h(tile)) * (0.82 + 0.36 * n);
	vec2 e = abs(fract(wp.xz) - 0.5);
	c *= 1.0 - 0.3 * step(0.488, max(e.x, e.y));
	vec2 g = abs(fract(wp.xz * 2.0) - 0.5);
	float line = smoothstep(0.465, 0.49, max(g.x, g.y));
	ALBEDO = in_room ? c : vec3(0.008, 0.008, 0.01) * (0.8 + 0.4 * n);
	EMISSION = in_room ? vec3(0.1, 0.45, 0.6) * line * grid * 0.16 : vec3(0.0);
	ROUGHNESS = 0.95;
}
