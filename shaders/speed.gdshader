shader_type canvas_item;
uniform float amount = 0.0;
float h(float x) { return fract(sin(x * 91.7) * 47453.5); }
void fragment() {
	vec2 p = (UV - vec2(0.5, 0.46)) * vec2(1.9, 1.0); float a = atan(p.y, p.x) / 6.28318; float r = length(p);
	float n = floor(a * 90.0); float s = h(n + floor(TIME * 22.0) * 13.0); float l = step(0.80, s) * smoothstep(0.5, 0.0, abs(fract(a * 90.0) - 0.5));
	COLOR = vec4(1.0, 1.0, 1.0, l * smoothstep(0.42, 0.95, r) * amount * 0.55);
}
