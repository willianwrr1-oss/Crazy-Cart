shader_type canvas_item;
void fragment() {
	vec2 p = UV; float d = p.x * 1.78 + p.y * 0.45; vec3 c = mix(vec3(0.085, 0.060, 0.27), vec3(0.040, 0.030, 0.145), p.y);
	float s = step(0.5, fract(d * 3.0 - TIME * 0.015)); c += vec3(0.020, 0.014, 0.060) * s;
	vec2 q = floor(vec2(p.x * 1.78 * 14.0 + p.y * 3.0, p.y * 14.0)); float ch = mod(q.x + q.y, 2.0); c += vec3(0.05, 0.035, 0.12) * ch * smoothstep(0.72, 1.05, p.y) * 0.9;
	c += vec3(0.30, 0.05, 0.25) * smoothstep(0.9, 0.0, distance(p, vec2(1.0, 0.0))) * 0.45; COLOR = vec4(c, 1.0);
}
