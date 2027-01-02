shader_type spatial;
// Queda-d'água: espuma correndo para baixo. Também serve para lava e chocolate (tint, quente).
render_mode cull_disabled;
uniform vec3 tint : source_color = vec3(0.35, 0.78, 0.95);
uniform float hot = 0.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	float a = texture(noise, vec2(p.x * 0.07, p.y * 0.022 + TIME * 0.34)).r; float b = texture(noise, vec2(p.x * 0.16 + 0.3, p.y * 0.05 + TIME * 0.55)).r;
	float f = smoothstep(0.44, 0.62, a * 0.6 + b * 0.4); vec3 c = mix(tint, mix(vec3(1.0), vec3(1.0, 0.85, 0.35), hot), f * 0.8);
	ALBEDO = c; ROUGHNESS = 0.25; EMISSION = c * (0.22 + hot * 1.1);
}
