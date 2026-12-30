shader_type spatial;
// Skinning in the shader: poses are baked into a texture (row = frame, 3 texels per bone). No CPU cost for animation.
uniform sampler2D bones : filter_nearest, repeat_disable;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
global uniform bool gentle;      // non-violent mode (Fx.gentle): nobody loses anything, no wounds
varying flat vec3 tint;
varying flat float flash;
// Cuts (Gore): COLOR.a holds the mask of lost parts; negative = only that part is visible (the flying piece).
uniform ivec2 part_bones[9];
uniform vec3 part_joint[9];
varying float gore;      // 0 = skin and cloth, towards 1 = inside the cut
varying float blood;
// Mouth (HordePose): x, y and half width at rest, half height of the slit. The opening is that of the jaw bone.
uniform vec4 mouth;
varying vec3 skin_at;
varying float open;

mat4 bone(int b, int f) {
	vec4 a = texelFetch(bones, ivec2(b * 3, f), 0);
	vec4 c = texelFetch(bones, ivec2(b * 3 + 1, f), 0);
	vec4 d = texelFetch(bones, ivec2(b * 3 + 2, f), 0);
	return transpose(mat4(a, c, d, vec4(0.0, 0.0, 0.0, 1.0)));
}
mat4 pose(ivec4 bi, vec4 bw, int f) {
	return bone(bi.x, f) * bw.x + bone(bi.y, f) * bw.y + bone(bi.z, f) * bw.z + bone(bi.w, f) * bw.w;
}
float rest_d(vec3 a, vec3 b) { return distance(a, b); }
void vertex() {
	ivec4 bi = ivec4(CUSTOM0 + 0.5);
	vec4 bw = CUSTOM1 / max(dot(CUSTOM1, vec4(1.0)), 0.001);
	float fa = INSTANCE_CUSTOM.x;
	int f0 = int(fa);
	float k = fract(fa);
	mat4 m = pose(bi, bw, f0) * (1.0 - k) + pose(bi, bw, f0 + 1) * k;
	if (INSTANCE_CUSTOM.z > 0.01) {
		m = m * (1.0 - INSTANCE_CUSTOM.z) + pose(bi, bw, int(INSTANCE_CUSTOM.y)) * INSTANCE_CUSTOM.z;
	}
	vec3 rest = VERTEX;
	skin_at = rest;
	open = 0.0;
	if (abs(rest.y - mouth.y) < 0.03 && abs(rest.x - mouth.x) < 0.06 && rest.z > 0.0) {
		open = clamp((1.0 - dot(normalize(bone(9, f0)[1].xyz), normalize(bone(7, f0)[1].xyz))) * 30.0, 0.0, 1.0);
	}
	VERTEX = (m * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize(mat3(m) * NORMAL);
	TANGENT = normalize(mat3(m) * TANGENT);
	BINORMAL = normalize(mat3(m) * BINORMAL);
	gore = 0.0;
	blood = 0.0;
	int mask = int(round(abs(COLOR.a)));
	if (mask > 0 && !(gentle && COLOR.a > 0.0)) {
		bool only = COLOR.a < 0.0;
		for (int p = 0; p < 9; p++) {
			if ((mask & (1 << p)) == 0) { continue; }
			ivec4 lo = ivec4(greaterThanEqual(bi, ivec4(part_bones[p].x)));
			ivec4 hi = ivec4(lessThanEqual(bi, ivec4(part_bones[p].y)));
			bool in_part = dot(vec4(lo * hi), bw) > 0.5;
			if (in_part != only) {      // disappears: everything onto the joint, and the hole closes by itself
				int b = part_bones[p].x;
				VERTEX = ((bone(b, f0) * (1.0 - k) + bone(b, f0 + 1) * k) * vec4(part_joint[p], 1.0)).xyz;
				if (INSTANCE_CUSTOM.z > 0.01) {
					VERTEX = mix(VERTEX, (bone(b, int(INSTANCE_CUSTOM.y)) * vec4(part_joint[p], 1.0)).xyz, INSTANCE_CUSTOM.z);
				}
				gore = 1.0;
				blood = 1.0;
			} else {
				blood = max(blood, 1.0 - smoothstep(0.07, 0.24, rest_d(rest, part_joint[p])));
			}
		}
	}
	tint = COLOR.rgb;
	flash = INSTANCE_CUSTOM.w;
}
void fragment() {
	ALBEDO = texture(albedo_tex, UV).rgb * tint;
	if (gentle) {      // the painted wounds: only what is far redder than skin
		vec3 raw = texture(albedo_tex, UV).rgb;
		float other = max(raw.g, raw.b);
		ALBEDO = mix(ALBEDO, vec3(1.35, 1.15, 1.0) * other * tint, smoothstep(2.1, 2.9, raw.r / max(other, 0.002)));
	}
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	ROUGHNESS = 0.85;
	if (open > 0.02 && skin_at.z > 0.0) {      // inside the mouth: darkness, gums, two rows of broken teeth
		vec2 q = vec2((skin_at.x - mouth.x) / mouth.z, (mouth.y - skin_at.y) / mouth.w);
		if (abs(q.x) < 1.0 && abs(q.y) < 1.0) {
			float d = q.y * 0.5 + 0.5;
			vec3 c = gentle ? vec3(0.03, 0.022, 0.022) : mix(vec3(0.05, 0.002, 0.003), vec3(0.16, 0.012, 0.014), smoothstep(0.55, 0.9, d));
			float cell = floor(skin_at.x * 170.0);
			float gap = smoothstep(0.03, 0.14, abs(fract(skin_at.x * 170.0) - 0.0)) * smoothstep(0.03, 0.14, 1.0 - fract(skin_at.x * 170.0));
			float len = 0.20 + 0.09 * fract(sin(cell * 12.9) * 437.5);
			float row = max(step(d, len) * step(0.03, d), step(1.0 - len * 0.8, d) * step(d, 0.96));
			c = mix(c, vec3(0.55, 0.46, 0.30), row * gap * step(0.12, fract(sin(cell * 7.7) * 91.7)) * step(abs(q.x), 0.86));
			ALBEDO = mix(ALBEDO, c, smoothstep(0.02, 0.12, open) * (1.0 - smoothstep(0.92, 1.0, abs(q.x))));
			ROUGHNESS = 0.35;
			NORMAL_MAP = vec3(0.5, 0.5, 1.0);
		}
	}
	if (blood > 0.01) {
		float n = fract(sin(dot(floor(UV * 420.0), vec2(12.99, 78.23))) * 43758.5);
		float wet = smoothstep(0.25, 0.6, blood + (n - 0.5) * 0.35);
		ALBEDO = mix(ALBEDO, vec3(0.13, 0.004, 0.006), wet * 0.9);
		ROUGHNESS = mix(0.85, 0.28, wet);
		if (gore > 0.03) {      // flesh, and the bone in the middle
			ALBEDO = mix(vec3(0.30, 0.012, 0.014), vec3(0.15, 0.003, 0.006), n);
			ALBEDO = mix(ALBEDO, vec3(0.80, 0.70, 0.55), smoothstep(0.70, 0.76, gore));
			NORMAL_MAP = vec3(0.5, 0.5, 1.0);
			ROUGHNESS = 0.22;
		}
	}
	EMISSION = (gentle ? vec3(0.45, 0.5, 0.55) : vec3(1.0, 0.25, 0.15)) * flash;
}
