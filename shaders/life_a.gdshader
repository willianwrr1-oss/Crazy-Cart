shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, shadows_disabled;
uniform float alpha = 0.55;
// Criaturas e objetos vivos em lote: mode 0 parado, 1 asas, 2 nado, 3 patas, 4 medusa, 5 balanço. INSTANCE_CUSTOM.x = fase, .y = ritmo, .z = brilho extra.
uniform int mode = 0;
uniform float amp = 0.5;
uniform float speed = 6.0;
uniform float hip = 0.8;
uniform float glow = 1.6;
varying float em; varying float fl;
void vertex() {
	em = COLOR.a; fl = INSTANCE_CUSTOM.z;
	COLOR.rgb = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, step(COLOR.rgb, vec3(0.04045)));
	float t = TIME * speed * (0.6 + INSTANCE_CUSTOM.y) + INSTANCE_CUSTOM.x * 6.2832;
	if (mode == 1) { float k = max(abs(VERTEX.x) - 0.12, 0.0); float a = sin(t) * amp; VERTEX.y += k * a; VERTEX.x *= 1.0 - 0.18 * abs(a) * step(0.01, k); }
	else if (mode == 2) { float k = smoothstep(-hip * 0.4, hip, VERTEX.z) + 0.12; VERTEX.x += sin(t - VERTEX.z * 1.4 / max(hip, 0.3)) * amp * k; }
	else if (mode == 3) {
		float k = clamp((hip - VERTEX.y) / hip, 0.0, 1.0); float s = (VERTEX.x > 0.0) != (VERTEX.z > 0.0) ? 1.0 : -1.0;
		VERTEX.z += sin(t) * s * k * amp * step(0.02, k); VERTEX.y += max(0.0, cos(t) * s) * k * amp * 0.35 + abs(sin(t)) * amp * 0.10;
	}
	else if (mode == 4) { float k = 1.0 + sin(t - VERTEX.y * 1.2) * amp * 0.35; VERTEX.xz *= k; VERTEX.x += sin(t * 0.5 + VERTEX.y) * max(-VERTEX.y, 0.0) * amp * 0.25; }
	else if (mode == 5) { VERTEX.x += sin(t) * VERTEX.y * amp * 0.10; VERTEX.z += cos(t * 0.8) * VERTEX.y * amp * 0.06; VERTEX.y *= 1.0 + sin(t * 1.3) * amp * 0.03; }
}
void fragment() { vec3 c = COLOR.rgb; ALBEDO = c; ROUGHNESS = 0.75; SPECULAR = 0.3; EMISSION = c * (em * glow + fl); ALPHA = alpha; }
