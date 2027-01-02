shader_type spatial;
uniform vec3 c1 : source_color = vec3(0.5, 0.7, 0.3);
uniform vec3 c2 : source_color = vec3(0.6, 0.5, 0.3);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float water_y = -999.0;
uniform float neon = 0.0;
uniform float caustic = 0.0;
uniform vec3 grid : source_color = vec3(0.1, 0.9, 1.0);
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; }
void fragment() {
	float a = texture(noise, wp.xz * 0.009).r; float b = texture(noise, wp.xz * 0.11).r; float d = texture(noise, wp.xz * 0.47).r;
	vec3 c = mix(c1, c2, smoothstep(0.46, 0.66, a * 0.75 + b * 0.25));
	c *= 0.78 + 0.26 * b + 0.20 * d;
	c *= mix(0.72, 1.0, smoothstep(0.55, 0.9, wn.y));
	if (water_y > -900.0) c *= mix(0.62, 1.0, smoothstep(water_y + 0.1, water_y + 1.6, wp.y));
	vec3 e = vec3(0.0);
	if (caustic > 0.0) { float u = texture(noise, wp.xz * 0.05 + TIME * 0.015).r; float w = texture(noise, wp.xz * 0.06 - TIME * 0.018).r; e += c * smoothstep(0.05, 0.0, abs(u - w)) * 0.9 * caustic; }
	if (neon > 0.0) { vec2 g = abs(fract(wp.xz / 8.0) - 0.5); vec2 f = fwidth(wp.xz / 8.0); float l = max(smoothstep(0.5 - f.x * 1.6 - 0.006, 0.5, g.x), smoothstep(0.5 - f.y * 1.6 - 0.006, 0.5, g.y)); e += grid * l * 0.8 * neon; }
	ALBEDO = c; ROUGHNESS = 0.95; SPECULAR = 0.15; EMISSION = e;
}
