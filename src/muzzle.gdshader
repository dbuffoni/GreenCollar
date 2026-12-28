shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// Fiammata di volata: lingua irregolare (kind 0) o stella frontale (kind 1).
instance uniform float seed = 0.0;
instance uniform float power = 1.0;
uniform sampler2D noise : repeat_enable;
uniform int kind = 0;
void fragment() {
	float n = texture(noise, UV * vec2(0.5, 0.9) + vec2(seed, seed * 1.7)).r;
	float f;
	if (kind == 0) {
		float x = 1.0 - UV.y;                       // 0 alla volata, 1 in punta
		float w = mix(0.16, 0.5, smoothstep(0.0, 0.35, x)) * (1.0 - x) * 1.5;
		f = smoothstep(w, w * 0.2, abs(UV.x - 0.5) + (n - 0.5) * 0.22) * (1.0 - smoothstep(0.55, 1.0, x + (n - 0.5) * 0.5));
	} else {
		vec2 p = UV * 2.0 - 1.0;
		float a = atan(p.y, p.x);
		float ray = 0.32 + 0.4 * pow(abs(sin(a * 2.5 + seed * 6.0)), 6.0) + (n - 0.5) * 0.4;
		f = smoothstep(ray, ray * 0.1, length(p));
	}
	ALBEDO = mix(vec3(1.0, 0.32, 0.05), vec3(1.0, 0.8, 0.42), f * f) * f * 1.9 * power;
	ALPHA = clamp(f * power, 0.0, 1.0);
}
