shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Cortina de luz no céu (k = 1) ou feixe descendo na água (k = 0).
uniform vec3 c1 : source_color = vec3(0.2, 1.0, 0.6);
uniform vec3 c2 : source_color = vec3(0.5, 0.3, 1.0);
uniform float h = 60.0;
uniform float k = 1.0;
uniform float force = 0.6;
varying vec3 p; varying vec3 wp;
void vertex() { p = VERTEX; if (k > 0.5) { VERTEX.z += sin(TIME * 0.25 + VERTEX.x * 0.03) * 14.0; VERTEX.y += sin(TIME * 0.4 + VERTEX.x * 0.05) * 4.0; } wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float y = clamp(p.y / h, 0.0, 1.0); float s = 0.55 + 0.45 * sin(p.x * 0.35 * k + TIME * 0.9 + sin(p.x * 0.11 + TIME * 0.3) * 3.0 + wp.x * 0.05 * (1.0 - k));
	float a = mix(smoothstep(0.0, 0.25, y) * (1.0 - y) * 0.5 * abs(dot(NORMAL, VIEW)), smoothstep(0.0, 0.18, y) * pow(1.0 - y, 1.3), k);
	ALBEDO = mix(c1, c2, y) * s * a * force;
}
