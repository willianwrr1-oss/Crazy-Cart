shader_type sky;
void sky() {
	vec3 d = EYEDIR; float a = atan(d.x, d.z); float y = d.y;
	vec3 c = mix(vec3(0.10, 0.045, 0.34), vec3(0.018, 0.012, 0.075), smoothstep(-0.05, 0.6, y));
	c += vec3(0.55, 0.10, 0.45) * exp(-abs(y - 0.02) * 9.0) * 0.28; 
	float r = smoothstep(0.46, 0.5, abs(fract(a * 3.8197) - 0.5)); c += vec3(0.30, 0.16, 0.75) * r * smoothstep(0.7, 0.0, y) * step(0.0, y) * 0.35;
	if (AT_CUBEMAP_PASS) { c += vec3(1.0, 0.95, 0.9) * smoothstep(0.80, 0.86, y) * 1.8; c += vec3(0.9, 0.9, 1.0) * smoothstep(0.03, 0.0, abs(y - 0.35)) * 0.8; }
	COLOR = c;
}
