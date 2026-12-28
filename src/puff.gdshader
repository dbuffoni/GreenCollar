shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// Fumo, polvere, nebbia di sangue: sbuffo rumoroso che si sfalda con l'età. COLOR dalla rampa, INSTANCE_CUSTOM.y = età.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform float glow = 0.0;       // >0: fuoco, la densità accende il colore
varying float age;
varying float seed;
void vertex() {
	age = INSTANCE_CUSTOM.y;
	seed = fract(float(INSTANCE_ID) * 0.6180339);
	float s = length(MODEL_MATRIX[0].xyz);
	float a = INSTANCE_CUSTOM.x + seed * 6.28;
	mat4 m = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	m = m * mat4(vec4(cos(a), sin(a), 0, 0), vec4(-sin(a), cos(a), 0, 0), vec4(0, 0, 1, 0), vec4(0, 0, 0, 1));
	m = m * mat4(vec4(s, 0, 0, 0), vec4(0, s, 0, 0), vec4(0, 0, s, 0), vec4(0, 0, 0, 1));
	MODELVIEW_MATRIX = VIEW_MATRIX * m;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = 1.0 - dot(p, p);
	float n = texture(noise, UV * 0.45 + vec2(seed * 7.0, seed * 3.0 + age * 0.15)).r * 0.65 + texture(noise, UV * 1.1 + vec2(seed * 2.0, -age * 0.2)).r * 0.35;
	float d = clamp(r, 0.0, 1.0) * 1.35 + n - 0.95 - age * age * 0.55;
	float a = smoothstep(0.0, mix(1.05, 0.8, glow), d);
	vec4 w = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	a *= clamp((VERTEX.z - w.z / w.w) * 4.0, 0.0, 1.0);       // niente tagli netti contro pavimento e muri
	vec3 c = COLOR.rgb * (0.72 + 0.5 * n + 0.18 * p.y * -1.0);
	c = mix(c, COLOR.rgb * (0.35 + 1.1 * smoothstep(0.1, 1.0, d)) + vec3(0.55, 0.3, 0.08) * smoothstep(0.6, 1.2, d), glow);
	ALBEDO = c;
	EMISSION = c * glow * 0.35;
	ALPHA = a * COLOR.a;
}
