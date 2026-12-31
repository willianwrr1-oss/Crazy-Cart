shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// Faixa de impulso: setas correndo para a frente
uniform vec3 c1 : source_color = vec3(1.0, 0.75, 0.0);
uniform vec3 c2 : source_color = vec3(1.0, 0.2, 0.3);
void fragment() {
	float v = fract(UV.y * 3.0 + abs(UV.x - 0.5) * 1.4 + TIME * 2.4); float m = smoothstep(0.42, 0.48, v) * smoothstep(0.98, 0.92, v);
	float e = smoothstep(0.5, 0.44, abs(UV.x - 0.5)); float bd = smoothstep(0.42, 0.46, abs(UV.x - 0.5));
	ALBEDO = mix(c2, c1 * 1.5, max(m, bd)); ALPHA = e * mix(0.75, 1.0, m);
}
