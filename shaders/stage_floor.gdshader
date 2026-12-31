shader_type spatial;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float r = length(wp.xz); vec2 q = floor(wp.xz / 1.2); float ch = mod(q.x + q.y, 2.0); float f = exp(-r * 0.10);
	ALBEDO = mix(vec3(0.030, 0.020, 0.10), vec3(0.075, 0.05, 0.24), ch) * (0.4 + f); ROUGHNESS = mix(0.22, 0.38, ch); SPECULAR = 0.6;
	float ring = smoothstep(0.06, 0.0, abs(fract(r * 0.18 - TIME * 0.10) - 0.5)) * f; EMISSION = vec3(0.45, 0.18, 1.0) * ring * 0.35 + vec3(0.35, 0.08, 0.40) * smoothstep(12.0, 60.0, r) * 0.25;
}
