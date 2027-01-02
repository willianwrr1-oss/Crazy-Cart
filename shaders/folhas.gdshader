shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Folhagem da mata: recorte pela textura, luz passando pela folha e vento. Cor do vértice = tom; alfa = claridade (dentro da copa é escuro).
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float wind = 1.0;
uniform float snow = 0.0;    // neve acumulada sobre os ramos
varying float ao;
void vertex() {
	ao = COLOR.a;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = min(VERTEX.y * 0.012, 0.3) * wind;
	VERTEX.x += sin(TIME * 0.9 + w.x * 0.05 + w.z * 0.06) * k + sin(TIME * 2.7 + w.x * 0.9 + w.y * 0.7) * 0.05 * wind;
	VERTEX.y += sin(TIME * 2.2 + w.z * 0.8 + w.x * 0.5) * 0.05 * wind;
}
void fragment() {
	vec4 t = texture(tex, UV);
	ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.42;
	if (!FRONT_FACING) NORMAL = -NORMAL;      // a normal é a da copa, não a da folha
	vec3 c = t.rgb * COLOR.rgb;
	c = mix(c, vec3(0.86, 0.92, 1.0), snow * smoothstep(0.45, 0.95, ao) * smoothstep(0.02, 0.11, t.g));
	ALBEDO = c * ao; ROUGHNESS = 0.9;
	BACKLIGHT = t.rgb * vec3(0.55, 0.6, 0.2) * ao;
}
