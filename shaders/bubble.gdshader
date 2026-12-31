shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
varying vec3 op;
void vertex() { op = VERTEX; }
void fragment() {
	float f = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.2);
	vec2 h = vec2(atan(op.x, op.z) * 3.0, op.y * 3.2); float hex = smoothstep(0.42, 0.5, max(abs(fract(h.x + floor(h.y) * 0.5) - 0.5), abs(fract(h.y) - 0.5)));
	ALBEDO = vec3(0.25, 0.75, 1.0) * (f * 1.5 + hex * 0.25 + 0.06 + 0.10 * sin(TIME * 5.0 + op.y * 4.0) * f); ALPHA = 0.9;
}
