shader_type spatial;
// Pista: UV.x = distância do centro (m), UV.y = metros percorridos, UV2.x = meia largura, COLOR.r = zebra, COLOR.g = cor da zebra invertida
uniform vec3 road : source_color = vec3(0.3);
uniform vec3 curb1 : source_color = vec3(1, 0, 0);
uniform vec3 curb2 : source_color = vec3(1);
uniform vec3 mark : source_color = vec3(1);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float dirt = 0.0;   // 0 asfalto, 1 terra ou areia
uniform float wet = 0.0;
uniform float neon = 0.0;
uniform float ice = 0.0;
uniform float cut = 0.0;    // 1 = atalho
varying vec3 wp;
// Perto da câmera fwidth pode dar zero na precisão do celular; com as duas bordas iguais, smoothstep divide por zero e pinta pontos brancos.
float band(float x, float c, float w) { float f = max(fwidth(x), 0.004); return 1.0 - smoothstep(w - f * 0.2, w + f, abs(x - c)); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float ax = abs(UV.x); float hw = UV2.x;
	float a = texture(noise, wp.xz * 0.23).r; float b = texture(noise, wp.xz * 0.031 + 0.3).r;
	vec3 c = road * (0.80 + 0.26 * a + 0.24 * b);
	float line = clamp(1.0 - abs(ax - hw * 0.42) / (hw * 0.24), 0.0, 1.0);
	c *= 1.0 - line * mix(0.13, 0.22, dirt) * (0.6 + 0.4 * b);
	if (dirt > 0.5) { float r = texture(noise, vec2(UV.x * 0.32, UV.y * 0.012)).r; c *= 0.82 + 0.36 * r; }
	float rough = mix(0.88, 0.95, dirt); float met = 0.0; vec3 em = vec3(0.0);
	if (wet > 0.0) { float p = smoothstep(0.42, 0.62, b + a * 0.2) * mix(0.6, 1.0, wet); rough = mix(mix(0.75, 0.45, wet), 0.06, p); c *= mix(mix(0.92, 0.85, wet), 0.55, p); }
	if (ice > 0.0) { float p = smoothstep(0.40, 0.60, b); rough = mix(0.75, 0.10, p); c = mix(c, vec3(0.55, 0.78, 0.95), p * 0.6); }
	float paint = band(ax, hw - 0.55, 0.13) * (1.0 - dirt) + band(UV.x, 0.0, 0.11) * step(fract(UV.y / 9.0), 0.45) * (1.0 - dirt);
	paint *= (1.0 - cut) * (0.75 + 0.25 * a);
	if (neon > 0.0) {
		float g = max(band(fract(UV.y / 4.0), 0.5, 0.012), band(fract(UV.x / 3.0 + 0.5), 0.5, 0.012)); c = mix(c, curb1 * 0.5, g * 0.55); em += curb1 * g * 0.35;
		em += curb2 * band(ax, hw - 0.55, 0.12) * 2.2; rough = 0.28; paint = band(UV.x, 0.0, 0.10) * step(fract(UV.y / 9.0), 0.45);
		em += curb1 * paint * 1.6;
	}
	c = mix(c, mark, paint * 0.9);
	if (ax > hw && cut < 0.5) {
		float s = step(0.5, fract(UV.y / 4.0)); vec3 z = mix(curb1, curb2, s);
		c = mix(mix(c, road * 0.72, 0.5), z * (0.86 + 0.14 * a), COLOR.r); rough = 0.6;
		if (neon > 0.0) em += z * 0.9 * COLOR.r;
	}
	// largada quadriculada
	float d = UV.y; if (d < 2.4 && cut < 0.5 && ax < hw) { vec2 q = floor(vec2(UV.x, d) / 0.8); c = mix(vec3(0.03), vec3(0.95), mod(q.x + q.y, 2.0)); rough = 0.7; }
	ALBEDO = c; ROUGHNESS = rough; METALLIC = met; SPECULAR = mix(0.4, 0.6, max(wet, ice)); EMISSION = em;
}
