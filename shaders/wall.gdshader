shader_type spatial;
uniform vec3 c1 : source_color = vec3(1.0);
uniform vec3 c2 : source_color = vec3(0.1, 0.4, 0.9);
uniform float glow = 0.0;
void fragment() {
	float s = step(0.5, fract(UV.x / 8.0)); vec3 c = mix(c1, c2, s);
	float cap = smoothstep(0.80, 0.84, UV.y); c = mix(c, c1 * 0.9 + 0.1, cap);
	float ch = step(abs(fract(UV.x / 2.0) - 0.5 + (UV.y - 0.45) * 0.5), 0.13) * step(0.18, UV.y) * step(UV.y, 0.72);
	c = mix(c, mix(c2, c1, s), ch * 0.85);
	ALBEDO = c * mix(0.62, 1.0, smoothstep(0.0, 0.35, UV.y)); ROUGHNESS = 0.6;
	EMISSION = c2 * (ch * (1.0 - s) + cap) * glow;
}
