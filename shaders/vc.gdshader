shader_type spatial;
// Cenário: cor por vértice (já com sombra de contato) e alfa = brilho próprio.
uniform vec3 tint : source_color = vec3(1.0);
uniform float glow = 2.2;
uniform float rough = 0.78;
uniform float sway = 0.0;
varying float em;
void vertex() {
	em = COLOR.a;
	COLOR.rgb = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, step(COLOR.rgb, vec3(0.04045)));
	if (sway > 0.0) {
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float k = max(VERTEX.y - 1.5, 0.0) * sway;
		VERTEX.x += sin(TIME * 1.4 + w.x * 0.21 + w.z * 0.17) * k;
		VERTEX.z += cos(TIME * 1.1 + w.z * 0.23 + VERTEX.x) * k * 0.7;
	}
}
void fragment() {
	vec3 c = COLOR.rgb * tint;
	ALBEDO = c; ROUGHNESS = rough; SPECULAR = 0.35;
	EMISSION = c * em * glow;
}
