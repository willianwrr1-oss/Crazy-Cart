shader_type spatial;
// Casca: fissuras verticais, manchas de líquen e musgo perto do chão. UV em metros (volta, altura); alfa da cor = claridade.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying float h;
varying float ao;
void vertex() { h = VERTEX.y; ao = COLOR.a; }
void fragment() {
	float f = texture(noise, UV * vec2(0.42, 0.045)).r; float g = texture(noise, UV * vec2(0.11, 0.07) + 0.37).r; float d = texture(noise, UV * vec2(1.3, 0.3)).r;
	float fis = smoothstep(0.32, 0.6, f * 0.7 + d * 0.3);
	vec3 c = COLOR.rgb * mix(0.38, 1.12, fis);
	c = mix(c, vec3(0.36, 0.39, 0.30), smoothstep(0.56, 0.68, g) * 0.55);                                     // líquen
	c = mix(c, vec3(0.045, 0.10, 0.025), smoothstep(0.42, 0.62, g * 0.6 + d * 0.4 + 0.22 - h * 0.035) * 0.8);  // musgo
	ALBEDO = c * ao; ROUGHNESS = 0.95; SPECULAR = 0.15;
	NORMAL = normalize(NORMAL + vec3((d - 0.5) * 0.7 + (f - 0.5) * 0.5, 0.0, 0.0));
}
