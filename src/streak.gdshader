shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
// Proiettile in volo, sempre rivolto alla camera. CUSTOM.x: 0 = punta incandescente che sfuma dietro, 1 = scia d'aria che si disperde,
// 2 = raggio laser, 3 = lingua di fiamma, 4 = bagliore alla bocca. CUSTOM.y intensità, CUSTOM.z seme. Asse z dell'istanza = direzione × lunghezza, asse x = spessore.
uniform sampler2D noise : repeat_enable;
varying flat vec4 kind;
varying float along;
void vertex() {
	vec3 mid = MODEL_MATRIX[3].xyz;
	vec3 dir = MODEL_MATRIX[2].xyz;
	float w = length(MODEL_MATRIX[0].xyz);
	vec3 look = normalize(INV_VIEW_MATRIX[2].xyz);
	vec3 side = normalize(cross(dir, look)) * w;
	vec3 p = mid - dir * VERTEX.z + side * VERTEX.x;       // VERTEX.z = -0.5 in testa
	kind = INSTANCE_CUSTOM;
	along = length(dir);
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	float x = 1.0 - UV.y;                                  // 1 in testa, 0 in coda
	float r = abs(UV.x - 0.5) * 2.0;
	vec3 c = COLOR.rgb;
	float f;
	if (kind.x < 0.5) {
		float taper = mix(0.15, 1.0, x);                   // goccia: punta piena, coda sottile
		float body = smoothstep(taper, 0.0, r) * pow(x, 2.6) * smoothstep(1.0, 0.94, x);
		float core = smoothstep(taper * 0.4, 0.0, r) * pow(x, 5.0) * smoothstep(1.0, 0.94, x);
		c = mix(c, vec3(1.0, 0.97, 0.9) * 2.2, core);
		f = body;
	} else if (kind.x < 1.5) {
		float n = texture(noise, vec2(UV.x * 0.25 + kind.z, UV.y * along * 0.22 + kind.z * 3.0)).r;
		f = smoothstep(1.0, 0.0, r + (n - 0.5) * 0.9) * smoothstep(0.3, 0.6, n) * smoothstep(0.0, 0.12, x) * mix(0.35, 1.0, x);
	} else if (kind.x > 3.5) {
		vec2 p = UV * 2.0 - 1.0;
		float n = texture(noise, UV * 0.4 + kind.z).r;
		float d = length(p) + (n - 0.5) * 0.5;
		f = smoothstep(0.95, 0.0, d);
		f *= f;
		c = mix(c, vec3(1.0, 0.86, 0.66), smoothstep(0.35, 0.9, f)) * 1.5;
	} else if (kind.x > 2.5) {                             // nasce già larga alla bocca, si sfrangia e si arrossa in punta
		float n = texture(noise, vec2(UV.x * 0.35 + kind.z, UV.y * 0.5 + kind.z * 2.3)).r;
		float m = texture(noise, vec2(UV.x * 0.9 - kind.z, UV.y * 1.2 + kind.z)).r;
		float w = mix(0.4, 0.95, smoothstep(0.0, 0.3, x)) * sqrt(max(1.0 - x, 0.0)) * 1.1;
		float e = r + (n - 0.5) * 0.9 + (m - 0.5) * 0.5;
		f = smoothstep(w, w * 0.1, e) * (1.0 - smoothstep(0.35, 1.0, x + (m - 0.5) * 0.7));
		c = mix(c * vec3(1.0, 0.75, 0.6), vec3(1.0, 0.84, 0.6), smoothstep(0.45, 1.0, f) * (1.0 - x)) * 1.6;
	} else {
		f = smoothstep(1.0, 0.1, r) * 0.5 + smoothstep(0.3, 0.0, r);
	}
	f *= kind.y;
	ALBEDO = c * f;
	ALPHA = clamp(f, 0.0, 1.0);
}
