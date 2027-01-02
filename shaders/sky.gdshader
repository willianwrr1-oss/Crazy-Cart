shader_type sky;
uniform vec3 top : source_color = vec3(0.1, 0.4, 0.9);
uniform vec3 hor : source_color = vec3(0.7, 0.9, 1.0);
uniform vec3 ground : source_color = vec3(0.6, 0.7, 0.6);
uniform vec3 suncol : source_color = vec3(1.0, 0.95, 0.8);
uniform float clouds = 0.4;
uniform float stars = 0.0;
uniform float dim = 0.0;     // nuvens escuras (fumaça)
uniform float around = 0.0;  // 1 = sem chão: o céu dá a volta por baixo
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 5; i++) { s += a * n(p); p = p * 2.03 + 7.1; a *= 0.5; } return s; }
void sky() {
	vec3 d = EYEDIR; if (around > 0.5) d.y = abs(d.y) + 0.02; float y = max(d.y, 0.0);
	vec3 c = mix(hor, top, pow(y, 0.55));
	if (LIGHT0_ENABLED) {
		float s = max(dot(d, LIGHT0_DIRECTION), 0.0);
		c += suncol * (pow(s, 900.0) * 6.0 + pow(s, 24.0) * 0.22 + pow(s, 5.0) * 0.10);
	}
	if (stars > 0.0 && d.y > 0.02) { vec2 q = d.xz / (d.y + 0.35) * 70.0; float r = h(floor(q)); c += vec3(step(0.985, r)) * smoothstep(0.45, 0.0, length(fract(q) - 0.5)) * stars * (0.4 + r * 0.6) * y * 2.5; }
	if (d.y > 0.0) {
		vec2 q = d.xz / (d.y + 0.16) * 1.15; float a = fbm(q + 3.0); float b = fbm(q + vec2(0.13, 0.10) + 3.0);
		float k = smoothstep(0.62 - clouds * 0.34, 0.80 - clouds * 0.18, a) * smoothstep(0.0, 0.16, d.y);
		vec3 cc = mix(mix(hor, vec3(1.0), 0.75), top * 0.45 + hor * 0.35, clamp((b - 0.40) * 1.6, 0.0, 0.75));
		if (stars > 0.0) cc *= 0.35;
		cc = mix(cc, hor * 0.28, dim);
		c = mix(c, cc, k * 0.92 * smoothstep(0.0, 0.12, clouds));
	}
	c = mix(c, ground, smoothstep(0.0, -0.10, d.y));
	COLOR = c;
}
