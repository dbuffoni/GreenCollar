shader_type spatial;
// Skinning in shader: le pose sono cotte in una texture (riga = fotogramma, 3 texel per osso). Nessun costo CPU per animazione.
uniform sampler2D bones : filter_nearest, repeat_disable;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
varying flat vec3 tint;
varying flat float flash;

mat4 bone(int b, int f) {
	vec4 a = texelFetch(bones, ivec2(b * 3, f), 0);
	vec4 c = texelFetch(bones, ivec2(b * 3 + 1, f), 0);
	vec4 d = texelFetch(bones, ivec2(b * 3 + 2, f), 0);
	return transpose(mat4(a, c, d, vec4(0.0, 0.0, 0.0, 1.0)));
}
mat4 pose(ivec4 bi, vec4 bw, int f) {
	return bone(bi.x, f) * bw.x + bone(bi.y, f) * bw.y + bone(bi.z, f) * bw.z + bone(bi.w, f) * bw.w;
}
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
	VERTEX = (m * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize(mat3(m) * NORMAL);
	TANGENT = normalize(mat3(m) * TANGENT);
	BINORMAL = normalize(mat3(m) * BINORMAL);
	tint = COLOR.rgb;
	flash = INSTANCE_CUSTOM.w;
}
void fragment() {
	ALBEDO = texture(albedo_tex, UV).rgb * tint;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	ROUGHNESS = 0.85;
	EMISSION = vec3(1.0, 0.25, 0.15) * flash;
}
