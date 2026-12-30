shader_type spatial;
// One plane for the whole floor: each room has its own covering, outside there is a bare landing that fades into the dark
uniform vec2 room = vec2(18.0, 13.0);
uniform float grid = 0.0;
uniform sampler2D tint : filter_nearest, repeat_disable;      // .a = theme of the room, -1 = none
uniform int cover[8];                                         // 0 carpet tiles, 1 parquet, 2 chequered lino, 3 metal panels
uniform vec4 rugs[8];                                         // centre and half size; x half = 0: none
uniform vec3 rug_colour[8];
varying vec3 wp;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13 + p.y); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + 1.0), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	bool in_room = p.x > 0.0 && p.y > 0.0 && p.x < room.x && p.y < room.y;
	float dirt = n(p * 0.55) * 0.55 + n(p * 1.9) * 0.3 + n(p * 6.5) * 0.15;
	float grain = h(floor(p * 90.0));
	ROUGHNESS = 0.95;
	if (!in_room) {
		vec2 o = max(max(-p, p - room), vec2(0.0));
		float far = length(o);
		vec3 c = vec3(0.050, 0.052, 0.058) * (0.6 + 0.5 * dirt + 0.25 * grain);
		vec2 e = abs(fract(p / 1.6) - 0.5) * 1.6;
		c *= 1.0 - 0.5 * step(0.785, max(e.x, e.y));
		ALBEDO = mix(vec3(0.008, 0.008, 0.01) * (0.8 + 0.4 * grain), c, exp(-far * 0.85));
	} else {
		vec4 k = texture(tint, p / room);
		int t = int(round(k.a));
		vec3 c = k.rgb;
		int f = t >= 0 ? cover[t] : -1;
		if (f == 0) {
			vec2 tile = floor(p);
			vec2 q = mod(tile.x + tile.y, 2.0) < 0.5 ? p : p.yx;                 // the pile turns with every tile
			c *= mix(0.86, 1.14, h(tile)) * (0.80 + 0.25 * grain + 0.16 * n(vec2(q.x * 60.0, q.y * 9.0)));
			vec2 e = abs(fract(p) - 0.5);
			c *= 1.0 - 0.3 * step(0.490, max(e.x, e.y));
		} else if (f == 1) {                                                      // herringbone of planks
			vec2 q = vec2(p.x + p.y, p.y - p.x) * 0.7071;
			float col = floor(q.x / 0.62);
			q.y += (mod(col, 2.0) < 0.5 ? 1.0 : -1.0) * fract(q.x / 0.62) * 0.62;
			float row = floor(q.y / 0.13);
			float g = n(vec2(q.x * 5.0, q.y * 85.0) + h(vec2(col, row)) * 40.0);
			c *= vec3(1.25, 0.95, 0.68) * (0.68 + 0.5 * h(vec2(col, row) + 9.0)) * (0.72 + 0.5 * g);
			float j = max(1.0 - smoothstep(0.004, 0.010, abs(fract(q.y / 0.13 + 0.5) - 0.5) * 0.13), 1.0 - smoothstep(0.005, 0.011, abs(fract(q.x / 0.62 + 0.5) - 0.5) * 0.62));
			c *= 1.0 - 0.6 * j;
			ROUGHNESS = 0.42 + 0.35 * dirt;
		} else if (f == 2) {
			vec2 tile = floor(p * 2.0);
			c *= (mod(tile.x + tile.y, 2.0) < 0.5 ? 1.28 : 0.72) * (0.92 + 0.14 * h(tile)) * (0.93 + 0.12 * n(p * 22.0));
			vec2 e = abs(fract(p * 2.0) - 0.5);
			c *= 1.0 - 0.4 * step(0.488, max(e.x, e.y));
			ROUGHNESS = 0.35 + 0.5 * dirt;
		} else if (f == 3) {
			vec2 tile = floor(p);
			vec2 e = abs(fract(p) - 0.5);
			float m = max(e.x, e.y);
			c *= (0.88 + 0.24 * h(tile)) * (0.9 + 0.2 * n(vec2(p.x * 4.0, p.y * 70.0)));
			if (h(tile + 5.0) > 0.68) {                                           // a grille where the cold air comes up
				vec2 g = abs(fract(p * 12.0) - 0.5);
				c *= m < 0.42 && max(g.x, g.y) < 0.33 ? 0.18 : 1.0;
			}
			c *= 1.0 - 0.7 * smoothstep(0.484, 0.490, m) + 0.5 * (smoothstep(0.470, 0.476, m) - smoothstep(0.480, 0.486, m));
			c = mix(c, c * 2.0, 1.0 - smoothstep(0.012, 0.017, length(e - 0.45)));
			METALLIC = 0.3;
			ROUGHNESS = 0.5;
		} else {                                                                  // thresholds
			c = vec3(0.062, 0.064, 0.070) * (0.8 + 0.4 * n(p * 40.0));
		}
		for (int i = 0; i < 8; i++) {
			vec2 r = rugs[i].zw - abs(p - rugs[i].xy);
			float in_rug = min(r.x, r.y);
			if (rugs[i].z > 0.0 && in_rug > -0.05) {
				if (in_rug < 0.0) { c *= 0.55; }
				else {
					float weave = 0.75 + 0.3 * grain + 0.2 * n(vec2(p.x * 80.0, p.y * 14.0));
					bool band = (in_rug > 0.10 && in_rug < 0.16) || (in_rug > 0.20 && in_rug < 0.22);
					c = (band ? vec3(0.23, 0.17, 0.085) : rug_colour[i] * (in_rug < 0.10 ? 0.6 : 1.0)) * weave;
					ROUGHNESS = 0.98; METALLIC = 0.0;
				}
			}
		}
		c *= 0.72 + 0.5 * dirt;                                                   // years of shoes
		c = mix(c, c * vec3(0.42, 0.36, 0.30), smoothstep(0.80, 0.86, n(p * 2.7 + 31.0) * 0.85 + n(p * 9.0) * 0.15) * 0.45);      // spilt coffee
		ALBEDO = c;
	}
	vec2 g = abs(fract(p * 2.0) - 0.5);
	float line = smoothstep(0.465, 0.49, max(g.x, g.y));
	EMISSION = in_room ? vec3(0.1, 0.45, 0.6) * line * grid * 0.16 : vec3(0.0);
}
