shader_type spatial;
uniform vec3 deep : source_color = vec3(0.05, 0.5, 0.7);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float lava = 0.0;
uniform float soft = 0.0;    // mar de nuvens
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float t = TIME;
	float a = texture(noise, wp.xz * 0.018 + vec2(t * 0.010, t * 0.006)).r; float b = texture(noise, wp.xz * 0.031 - vec2(t * 0.008, t * 0.012)).r;
	if (lava > 0.5) {
		float k = smoothstep(0.40, 0.62, a * 0.6 + b * 0.4); vec3 hot = mix(vec3(1.0, 0.18, 0.02), vec3(1.0, 0.72, 0.15), k);
		ALBEDO = mix(vec3(0.10, 0.03, 0.03), hot, smoothstep(0.34, 0.50, a * 0.5 + b * 0.5)); EMISSION = ALBEDO * 1.6; ROUGHNESS = 0.8;
	} else if (soft > 0.5) {
		float k = smoothstep(0.35, 0.7, a * 0.6 + b * 0.4); ALBEDO = mix(deep, vec3(1.0), k); ROUGHNESS = 1.0; SPECULAR = 0.0; EMISSION = ALBEDO * 0.18;
	} else {
		float f = abs(a - b); float foam = smoothstep(0.035, 0.0, f) * 0.35;
		ALBEDO = mix(deep, deep * 1.7 + 0.05, a) + foam; ROUGHNESS = 0.08 + foam; SPECULAR = 0.7;
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4((a - 0.5) * 0.35, 0.0, (b - 0.5) * 0.35, 0.0)).xyz);
	}
}
