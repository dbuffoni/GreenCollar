shader_type spatial;
// Walls: each room has its own finish, and the damage map says how far paint, plaster and brick have gone.
// UV = metres along the face and height; UV2 = place in the damage map; COLOR.r = its layer (1 = this face takes no damage)
uniform vec2 room = vec2(18.0, 13.0);
uniform sampler2D tint : filter_nearest, repeat_disable;                  // .a = theme of the room, -1 = none
uniform sampler2DArray harm : filter_linear, repeat_disable;              // r = depth, g = soot, b = blood, a = bullet holes
uniform vec2 texel = vec2(0.001, 0.012);
uniform vec3 low[8];
uniform vec3 high[8];
uniform int finish[8];                                                    // 0 paint, 1 wood panels, 2 tiles, 3 metal sheets
global uniform bool gentle;
varying vec3 wp;
varying vec3 wn;

float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13 + p.y); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + 1.0), f.x), f.y); }
float depth_at(vec2 uv, vec2 uv2, float layer) {
	float d = textureLod(harm, vec3(uv2, layer), 0.0).r;
	return d * 1.2 + ((n(uv * 9.0) - 0.5) * 0.42 + (n(uv * 31.0) - 0.5) * 0.26) * smoothstep(0.0, 0.25, d);
}
// a line every `step` metres, `w` wide
float seam(float x, float every, float w) { float f = abs(fract(x / every + 0.5) - 0.5) * every; return 1.0 - smoothstep(w * 0.5, w, f); }

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }

void fragment() {
	float u = UV.x, y = UV.y;
	ROUGHNESS = 0.9;
	if (abs(wn.y) > 0.5) {                                                 // the cut through the wall: plaster outside, dark inside
		ALBEDO = vec3(0.030, 0.036, 0.048) * (0.85 + 0.3 * n(wp.xz * 6.0));
	} else {
		vec2 at = (wp.xz + wn.xz * 0.28) / room;
		int t = -1;
		if (at.x > 0.0 && at.y > 0.0 && at.x < 1.0 && at.y < 1.0) { t = int(round(texture(tint, at).a)); }
		float grime = n(vec2(u * 0.7, y * 0.9)) * 0.6 + n(vec2(u * 3.1, y * 1.6)) * 0.4;
		vec3 c;
		if (t < 0) {
			c = vec3(0.085, 0.088, 0.092) * (0.7 + 0.6 * n(vec2(u, y) * 5.0)) * (1.0 - 0.4 * seam(y, 0.65, 0.012));
		} else {
			bool under = y < 1.0;
			c = under ? low[t] : high[t];
			int f = finish[t];
			if (f == 1 && under) {                                         // panels of wood
				float g = n(vec2(u * 26.0, y * 1.7)) * 0.6 + n(vec2(u * 70.0, y * 4.0)) * 0.4;
				vec2 p = abs(vec2(fract(u / 0.62) - 0.5, (y - 0.54) / 0.86));
				float frame = max(p.x * 0.62 - 0.215, p.y * 0.86 - 0.315);
				c *= (0.65 + 0.7 * g) * (1.0 - 0.65 * (1.0 - smoothstep(0.004, 0.014, abs(frame)))) * (1.0 + 0.5 * (1.0 - smoothstep(0.003, 0.008, abs(frame - 0.018))));
				ROUGHNESS = 0.45;
			} else if (f == 2 && under) {                                  // tiles
				vec2 k = floor(vec2(u, y) / 0.143);
				c *= 0.86 + 0.26 * h(k + 3.0);
				float j = max(seam(u, 0.143, 0.008), seam(y, 0.143, 0.008));
				c = mix(c, vec3(0.10, 0.10, 0.09), j);
				ROUGHNESS = mix(0.22, 0.9, j);
			} else if (f == 3) {                                           // sheets of metal with rivets
				float j = max(seam(u, 1.0, 0.014), max(seam(y, 1.0, 0.012), 0.0));
				vec2 r = vec2(abs(fract(u + 0.5) - 0.5) - 0.06, abs(fract(y * 5.0) - 0.5) / 5.0);
				c *= (0.8 + 0.4 * h(vec2(floor(u + 0.5), floor(y)))) * (0.9 + 0.2 * n(vec2(u * 2.0, y * 60.0)));
				c = mix(c, c * 1.9, 1.0 - smoothstep(0.008, 0.013, length(r)));
				c *= 1.0 - 0.75 * j;
				METALLIC = 0.35; ROUGHNESS = 0.5;
			} else {
				c *= 0.95 + 0.1 * n(vec2(u, y) * 45.0);
			}
			if (f != 3) {                                                  // rail and skirting board
				float rail = step(abs(y - 0.99), 0.035);
				vec3 trim = f == 1 ? low[t] * 1.5 : (f == 2 ? low[t] * 0.45 : mix(low[t], high[t], 0.35) * 0.8);
				c = mix(c, trim * (y > 1.012 ? 1.7 : (y < 0.965 ? 0.45 : 1.0)), rail);
			}
			float skirt = step(y, 0.13);
			c = mix(c, vec3(0.028, 0.030, 0.034) * (y > 0.117 ? 3.0 : 1.0), skirt);
			c *= mix(0.62, 1.0, smoothstep(0.0, 0.55, y - 0.13 + grime * 0.25)) * (0.78 + 0.36 * grime);
			float leak = smoothstep(0.62, 0.9, n(vec2(u * 0.55 + 7.0, 3.0))) * n(vec2(u * 9.0, y * 0.8)) * smoothstep(0.9, 2.6, y);      // old damp from the ceiling
			c = mix(c, c * vec3(0.60, 0.50, 0.36), leak * 0.8);
		}
		float layer = floor(COLOR.r * 255.0 + 0.5);
		if (layer < 200.0) {
			vec4 d = textureLod(harm, vec3(UV2, layer), 0.0);
			vec2 uv = vec2(u, y);
			float big = n(uv * 9.0), fine = n(uv * 31.0);
			if (d.r > 0.01) {
				float e = depth_at(uv, UV2, layer);
				float ex = depth_at(uv + vec2(0.016, 0.0), UV2 + vec2(0.5 * texel.x, 0.0), layer);
				float ey = depth_at(uv + vec2(0.0, 0.016), UV2 + vec2(0.0, 0.5 * texel.y), layer);
				float plaster = smoothstep(0.20, 0.23, e), brick = smoothstep(0.52, 0.56, e), deep = smoothstep(0.86, 1.05, e);
				vec3 pc = vec3(0.33, 0.315, 0.28) * (0.7 + 0.45 * fine);
				vec2 b = vec2(u / 0.23, y / 0.078);
				b.x += 0.5 * mod(floor(b.y), 2.0);
				vec2 g = abs(fract(b) - 0.5);
				float mortar = max(smoothstep(0.455, 0.475, g.x), smoothstep(0.38, 0.43, g.y));
				vec3 bc = mix(vec3(0.215, 0.066, 0.036) * (0.55 + 0.8 * h(floor(b))) * (0.7 + 0.5 * fine), vec3(0.16, 0.15, 0.13), mortar);
				bool sheet = t >= 0 && finish[t] == 3;
				if (sheet) { pc = vec3(0.30, 0.31, 0.32) * (0.6 + 0.6 * fine); }
				c *= 1.0 - 0.35 * smoothstep(0.08, 0.20, e);                  // cracks and dust around it
				c = mix(c, pc, plaster);
				c = mix(c, bc, brick);
				c = mix(c, vec3(0.012, 0.009, 0.008), deep * (0.55 + 0.45 * big));
				float lip = (smoothstep(0.17, 0.21, e) - smoothstep(0.23, 0.29, e)) + (smoothstep(0.48, 0.53, e) - smoothstep(0.56, 0.64, e));
				float up = clamp((ey - e) * 9.0, -1.0, 1.0);                  // the upper edge throws a shadow, the lower one catches the light
				c *= 1.0 - 0.75 * lip * max(-up, 0.0) ;
				c += pc * 0.55 * lip * max(up, 0.0);
				vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), wn));
				vec3 bump = (side * (ex - e) + vec3(0.0, 1.0, 0.0) * (ey - e)) * 3.2 * plaster;
				NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(clamp(bump, vec3(-0.8), vec3(0.8)), 0.0)).xyz);
				ROUGHNESS = mix(ROUGHNESS, 0.96, plaster);
				METALLIC *= 1.0 - plaster;
			}
			float hole = smoothstep(0.42, 0.55, d.a + (fine - 0.5) * 0.12);
			c = mix(c, vec3(0.007, 0.0065, 0.006), clamp(d.g * (0.75 + 0.5 * big), 0.0, 0.94));
			float wet = smoothstep(0.34, 0.42, d.b + (big - 0.5) * 0.5 * step(0.01, d.b) + (fine - 0.5) * 0.2 * step(0.01, d.b));
			wet = gentle ? 0.0 : wet;
			c = mix(c, vec3(0.13, 0.005, 0.003), wet * 0.9);
			ROUGHNESS = mix(ROUGHNESS, 0.25, wet);
			c = mix(c, vec3(0.006), hole);
		}
		ALBEDO = c;
	}
}
