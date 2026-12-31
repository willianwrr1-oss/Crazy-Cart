shader_type spatial;
// Pintura dos carros: acabamento, segunda cor e adesivos desenhados no espaço do modelo.
uniform vec3 base : source_color = vec3(0.9, 0.1, 0.1);
uniform vec3 second : source_color = vec3(1.0);
uniform int decal = 0;
uniform int finish = 0; // 0 brilho, 1 metálico, 2 fosco, 3 perolado, 4 cromado
varying vec3 op;
varying vec3 on;
void vertex() { op = VERTEX; on = NORMAL; }
float h1(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
float edge(float d) { float w = fwidth(d) + 0.002; return smoothstep(-w, w, d); }
void fragment() {
	float m = 0.0; float ax = abs(op.x); float side = step(abs(on.y), 0.62);
	if (decal == 1) { m = edge(0.10 - abs(ax - 0.17)) * step(0.0, on.y + 0.2); }
	else if (decal == 2) { float t = op.z + 0.35; float f = 0.22 * sin(op.y * 21.0 + ax * 9.0) + 0.16 * sin(op.y * 11.0 - ax * 17.0 + 1.0); m = edge(-(t + f)); }
	else if (decal == 3) { vec2 q = floor(vec2(op.z, mix(op.x, op.y, side)) * 6.5); m = mod(q.x + q.y, 2.0) * edge(op.z - 0.45); }
	else if (decal == 4) { float z = op.z * 1.5; float zig = (abs(fract(z) - 0.5) * 2.0 - 0.5) * 0.30; m = side > 0.5 ? edge(0.07 - abs(op.y - 0.50 - zig * 0.5)) : edge(0.08 - abs(ax - 0.28 - zig * 0.6)); }
	else if (decal == 5) { float n = vn(op.xz * 4.0 + op.y * 3.0) * 0.65 + vn(op.xz * 9.0 + 4.0) * 0.35; m = edge(n - 0.52); }
	else if (decal == 6) { m = clamp(smoothstep(-1.1, 1.2, op.z), 0.0, 1.0); }
	else if (decal == 7) { float s = op.z * 5.5 + ax * 4.0 + sin(op.y * 9.0) * 0.6; m = edge(abs(fract(s) - 0.5) - 0.33 + 0.10 * op.z * 0.5); }
	else if (decal == 8) { vec2 g = fract(vec2(op.z, mix(op.x, op.y, side)) * 5.0) - 0.5; m = edge(0.23 - length(g)); }
	vec3 c = mix(base, second, m);
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ROUGHNESS = 0.22; METALLIC = 0.0; SPECULAR = 0.6;
	if (finish == 1) { METALLIC = 0.55; ROUGHNESS = 0.30; c *= 1.15; }
	else if (finish == 2) { ROUGHNESS = 0.75; SPECULAR = 0.25; }
	else if (finish == 3) { c = mix(c, second.gbr * 0.6 + 0.4, fr * 0.7); METALLIC = 0.35; }
	else if (finish == 4) { METALLIC = 0.95; ROUGHNESS = 0.12; c = mix(c, vec3(0.9), 0.35); }
	if (finish != 2) { CLEARCOAT = 0.8; CLEARCOAT_ROUGHNESS = 0.08; }
	ALBEDO = c * mix(0.35, 1.0, COLOR.r); AO = COLOR.r; AO_LIGHT_AFFECT = 0.4;
}
