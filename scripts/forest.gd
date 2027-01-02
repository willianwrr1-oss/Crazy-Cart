extends RefCounted
class_name Forest
## Árvores das pistas especiais e mata fechada (Amazônia, Dinossauros, Árvores Gigantes, Cachoeiras, Floresta Mágica). Árvores montadas por código: tronco com raízes tabulares, galhos e cachos de folhas
## recortadas de assets/folhas.bin (tools/make_folhas.py). Medidas em metros. Cada espécie tem a versão de longe ("_l").
const KINDS := {
	# copa: altura, tronco, raízes, raio da copa, início da copa, cachos, tamanho do cacho, célula, tom, casca, [altura do cacho/raio, galhos só no topo]
	f_sumauma = [44.0, 1.55, 7, 13.5, .74, 96, 6.4, 1, "#dfe6c0", "#a59a86"],     # emergente, passa por cima do dossel
	f_castanha = [33.0, 1.0, 4, 9.0, .62, 84, 5.2, 0, "#cfe0ae", "#6f5a48"],
	f_dossel = [26.0, .72, 5, 8.6, .52, 84, 4.8, 0, "#e6efba", "#7d6c58"],
	f_ipe = [22.0, .5, 3, 6.8, .46, 64, 4.3, 1, "#d2eaa6", "#5d4b3c"],
	f_gigante = [62.0, 3.1, 9, 15.0, .55, 104, 7.4, 1, "#dfeab4", "#7a4f36"],    # árvore gigante
	f_encantada = [21.0, .8, 5, 7.6, .5, 76, 4.6, 7, "#a070ff", "#4f3f66"],
	f_encantada_r = [17.0, .6, 4, 6.4, .48, 64, 4.2, 7, "#ff7ad8", "#4f3f66"],
	f_carvalho = [13.5, .5, 4, 5.8, .5, 66, 3.5, 0, "#ffffd0", "#6b5340"],
	f_cerejeira = [11.5, .42, 3, 5.6, .56, 66, 3.3, 6, "#ffffff", "#4f3a34"],
	f_acacia = [11.0, .36, 0, 7.0, .84, 58, 3.2, 1, "#fff6b8", "#6e5540", .2],
	# cônicas: altura, tronco, raio embaixo, início, andares, célula, tom, casca
}
const CONES := {f_pinheiro = [25.0, .5, 4.6, .12, 15, "#dff0c8", "#6b4c38"], f_pinheiro_n = [18.0, .42, 3.9, .08, 13, "#dff0e0", "#5a4438"], f_cipreste = [13.0, .26, 1.25, .04, 13, "#d4e4a8", "#6b5340"], f_araucaria = [29.0, .6, 6.4, .74, 6, "#dcecb0", "#6a5446"]}
const OTHERS := {f_acai = .8, f_sub = 1.6, f_arb = 1.8, f_feto = .9, f_sam = 1.5, f_coqueiro = .8, f_bambu = 1.4}
const LEDGE := [["f_arb", -4.4, 11.6, -1.6, 0.0], ["f_arb", 4.5, 11.2, -1.4, 0.0], ["f_sam", -5.6, 7.4, .2, 0.0], ["f_sam", 5.2, 8.6, .3, 0.0], ["f_arb", 7.2, 5.6, -1.2, 0.0], ["f_arb", -7.3, 5.2, -1.4, 0.0], ["f_sam", 3.9, 1.2, 2.2, 0.0], ["f_sam", -4.1, 1.0, 2.0, 0.0], ["f_arb", 0.0, 12.4, -3.4, 0.0], ["f_dossel_l", 3.0, 11.0, -5.0, 2.0], ["f_ipe_l", -3.4, 11.0, -4.6, 2.0]]
static func covers(th: Dictionary) -> bool: return th.has("mata") or th.get("water", "") != "" and th.get("surf", "") not in ["gelo", "neve"]
static func has_lod(n: String) -> bool: return KINDS.has(n) or CONES.has(n) or n in ["f_coqueiro", "f_feto", "f_acai", "f_bambu"]
static func height(n: String) -> float: return (KINDS[n] if KINDS.has(n) else CONES[n])[0] if KINDS.has(n) or CONES.has(n) else 6.0
static func girth(n: String) -> float: return (KINDS[n] if KINDS.has(n) else CONES[n])[1] if KINDS.has(n) or CONES.has(n) else .3
## Raio ocupado no chão: tronco e raízes nas de copa alta, ramos nas cônicas.
static func radius(n: String) -> float:
	n = n.trim_suffix("_l")
	if KINDS.has(n): return KINDS[n][1] * 2.2 + .5
	if n == "f_araucaria": return 1.6
	return CONES[n][2] * .8 if CONES.has(n) else OTHERS.get(n, 1.5)
static var _m := {}
static var _mat := {}
static func material(k: String) -> ShaderMaterial:
	if not _mat.has(k):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % k.replace("_neve", ""))
		if k == "folhas_neve": m.shader = load("res://shaders/folhas.gdshader"); m.set_shader_parameter("snow", .85)
		if k == "casca": m.set_shader_parameter("noise", TrackView.noise_tex())
		else: m.set_shader_parameter("tex", _tex())
		_mat[k] = m
	return _mat[k]
## Textura com mipmaps; a transparência é reforçada em cada nível, senão a copa fica rala de longe.
static func _tex() -> ImageTexture:
	var im := Image.new(); im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/folhas.bin")); im.convert(Image.FORMAT_RGBA8); im.generate_mipmaps()
	var d := im.get_data(); var w := im.get_width(); var hh := im.get_height(); var lv := 0; var o := 0
	while o < d.size():
		var n := w * hh * 4
		if lv >= 2: for i in range(o + 3, o + n, 4): d[i] = mini(255, int(d[i] * (1.0 + (lv - 1) * .28)))
		o += n; w = maxi(1, w / 2); hh = maxi(1, hh / 2); lv += 1
	return ImageTexture.create_from_image(Image.create_from_data(im.get_width(), im.get_height(), true, Image.FORMAT_RGBA8, d))

class B:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var c := PackedColorArray(); var x := PackedInt32Array()
	func card(p: Vector3, nx: Vector3, ny: Vector3, cel: int, nrm: Callable, col: Callable, y0 := -1.0) -> void:
		var b := v.size()
		for q in [[-1.0, y0], [1.0, y0], [1.0, y0 + 2.0], [-1.0, y0 + 2.0]]:
			var w: Vector3 = p + nx * q[0] + ny * q[1]; v.append(w); n.append(nrm.call(w)); c.append(col.call(w)); u.append(Vector2((cel % 4) * .25 + .0015 + (q[0] * .5 + .5) * .247, (cel / 4) * .5 + .003 + (1.0 - (q[1] - y0) * .5) * .494))
		x.append_array([b, b + 2, b + 1, b, b + 3, b + 2])
	func tube(pts: Array, rs: Array, m: int, col: Color, flat := 1.0) -> void:
		var b := v.size(); var hh := 0.0
		for i in pts.size():
			var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized(); var s := d.cross(Vector3.FORWARD if absf(d.z) < .9 else Vector3.UP).normalized(); var f := s.cross(d)
			if i > 0: hh += pts[i].distance_to(pts[i - 1])
			for k in m + 1:
				var a := TAU * k / m; var r := s * cos(a) * flat + f * sin(a); v.append(pts[i] + r * rs[i]); n.append(r.normalized()); u.append(Vector2(float(k) / m * maxf(roundf(rs[0] * 5.0), 1.0), hh)); c.append(Color(col.r, col.g, col.b, 1.0))
			if i > 0:
				for k in m: var q := b + (i - 1) * (m + 1) + k; x.append_array([q, q + m + 1, q + 1, q + 1, q + m + 1, q + m + 2])
	func into(am: ArrayMesh, mat: Material) -> void:
		if x.is_empty(): return
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = x
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); am.surface_set_material(am.get_surface_count() - 1, mat)

static func mesh(name: String) -> ArrayMesh:
	if _m.has(name): return _m[name]
	var far := name.ends_with("_l"); var key := name.trim_suffix("_l"); var g := RandomNumberGenerator.new(); g.seed = key.hash(); var bark := B.new(); var lf := B.new(); var neve := key == "f_pinheiro_n"; var vine := Color("#3c4a26").srgb_to_linear()
	if KINDS.has(key):
		var k: Array = KINDS[key]; var H: float = k[0]; var r: float = k[1]; var R: float = k[3]; var c0: float = H * k[4]; var wood := Color(k[9]).srgb_to_linear(); var tone := Color(k[8]).srgb_to_linear() * (1.35 if not key in ["f_carvalho", "f_acacia", "f_encantada", "f_encantada_r"] else 1.9); var sq: float = k[10] if k.size() > 10 else .55; var cap := k.size() > 10; var bend := Vector3(g.randf_range(-.9, .9), 0, g.randf_range(-.9, .9))
		bark.tube([Vector3(0, -1.5, 0), Vector3(0, 1.2, 0), bend * .4 + Vector3.UP * H * .22, bend + Vector3.UP * c0, bend + Vector3.UP * H * .9], [r * 1.5, r * 1.15, r * .82, r * .62, r * .16], 5 if far else 11, wood)
		if not far:   # raízes tabulares: lâminas altas que descem do tronco
			for i in int(k[2]):
				var a := TAU * i / int(k[2]) + g.randf_range(-.25, .25); var d := Vector3(cos(a), 0, sin(a)); var l := r * g.randf_range(2.0, 3.0); var top := r * g.randf_range(2.6, 4.2); var b := bark.v.size(); var sd := Vector3(-d.z, 0, d.x)
				for q in [[0.0, top, .10], [.35, top * .42, .13], [.7, top * .14, .15], [1.0, -.1, .1]]:
					for s in [-1.0, 1.0]:
						for lo in [false, true]: bark.v.append(d * (r * .55 + l * q[0]) + Vector3.UP * (-1.0 if lo else q[1]) + sd * s * r * (q[2] * 2.2 if lo else q[2])); bark.n.append((sd * s + Vector3.UP * .25).normalized()); bark.u.append(Vector2(q[0] * 2.0, 0.0 if lo else q[1])); bark.c.append(Color(wood.r, wood.g, wood.b, .62 if lo else .95))
				for j in 3:
					var o := b + j * 4; bark.x.append_array([o, o + 4, o + 1, o + 1, o + 4, o + 5, o + 2, o + 3, o + 6, o + 3, o + 7, o + 6, o, o + 2, o + 4, o + 2, o + 6, o + 4])
		# galhos: cada um leva um grupo de cachos; a soma dá uma copa irregular, com vãos
		var tops := [[bend + Vector3.UP * H * .9, R * .62]]; var nb := 4 if far else 7
		for i in nb:
			var a := TAU * i / nb + g.randf_range(-.3, .3); var d := Vector3(cos(a), 0, sin(a)); var hh := lerpf(c0, H * (.96 if cap else .84), g.randf_range(.1, 1.0)); var base := bend + Vector3.UP * (hh - R * .34); var tip := bend + d * R * g.randf_range(.55, .74) + Vector3.UP * hh
			if not far: bark.tube([base, base.lerp(tip, .5) + Vector3.UP * R * .05, tip], [r * .36, r * .24, r * .08], 5, wood)
			tops.append([tip, R * g.randf_range(.4, .54)])
		var nc: int = int(k[5] * (.3 if far else 1.0)); var sz: float = k[6] * (1.75 if far else 1.0); var mid := bend + Vector3.UP * (H * .82)
		for i in nc:
			var t: Array = tops[i % tops.size()]; var e := Vector3(g.randfn(), g.randfn() * .8 + .25, g.randfn()).normalized(); var p: Vector3 = t[0] + Vector3(e.x, e.y * sq, e.z) * float(t[1]) * (1.0 if not cap else 1.25) * g.randf_range(.45, 1.0)
			# o cacho fica meio deitado, como as folhas de verdade buscando a luz
			var up := (e * .7 + Vector3.UP * .75 + Vector3(g.randf_range(-.5, .5), 0, g.randf_range(-.5, .5))).normalized(); var sx := up.cross(Vector3(g.randfn(), .1, g.randfn())).normalized(); var sy := sx.cross(up); var s := sz * g.randf_range(.38, .62); var tn := tone * g.randf_range(.72, 1.12); tn.r *= g.randf_range(.9, 1.12)
			var ct: Vector3 = t[0]; var tr: float = t[1]
			lf.card(p, sx * s, sy * s, k[7], func(w): return ((w - mid) * Vector3(1, 1.5, 1) + (w - ct) * .8 + Vector3.UP * 3.0).normalized(), func(w): return Color(tn.r, tn.g, tn.b, clampf((.42 if k[7] < 6 else .72) + (w.y - ct.y) / (tr * 1.3) * (.5 if k[7] < 6 else .3) + (w - ct).length() / tr * .18, .22, 1.15)))
		if not far and key in ["f_sumauma", "f_castanha", "f_dossel"]:   # cipós pendurados
			for i in 5:
				var t: Array = tops[1 + g.randi() % (tops.size() - 1)]; var p: Vector3 = t[0] + Vector3(g.randf_range(-2, 2), -.5, g.randf_range(-2, 2)); var l := minf(g.randf_range(5, 12), p.y - 9.5)
				if l > 2.0: bark.tube([p, p + Vector3(.5, -l * .5, .2), p + Vector3(.1, -l, -.2)], [.07, .06, .05], 3, vine)
	elif CONES.has(key):    # coníferas: andares de ramos que saem do tronco
		var k: Array = CONES[key]; var H: float = k[0]; var r: float = k[1]; var wood := Color(k[6]).srgb_to_linear(); var tone := Color(k[5]).srgb_to_linear() * (1.25 if not neve else 1.05); var tiers: int = k[4] if not far else maxi(4, int(k[4] * .55)); var ar := key == "f_araucaria"; var cy := key == "f_cipreste"
		bark.tube([Vector3.DOWN, Vector3(0, H * .05, 0), Vector3(g.randf_range(-.3, .3), H * .5, 0), Vector3(0, H * .98, 0)], [r * 1.35, r, r * .66, r * (.3 if ar else .06)], 5 if far else 8, wood)
		if cy: for i in (46 if not far else 16):   # cipreste: fuso fechado de raminhos em pé
			var f := g.randf(); var a := g.randf() * TAU; var R: float = k[2] * sin(PI * pow(f * .93 + .05, .62)); var y := H * (.05 + f * .9); var d := Vector3(cos(a), 0, sin(a)); var p := d * R * .62 + Vector3.UP * y; var s := lerpf(1.25, .7, f) * (1.0 if not far else 1.6); var tn := tone * g.randf_range(.8, 1.2); lf.card(p, Vector3(-d.z, 0, d.x) * s * .62, (Vector3.UP + d * .12).normalized() * s, 4, func(w): return (Vector3(w.x, .3, w.z)).normalized(), func(w): return Color(tn.r, tn.g, tn.b, clampf(.4 + Vector2(w.x, w.z).length() / R * .6, .35, 1.1)))
		for i in (tiers if not cy else 0):
			var f := float(i) / maxi(1, tiers - 1); var y := lerpf(H * k[3], H * (.97 if ar else .93), f); var L: float = k[2] * (lerpf(1.0, .1, pow(f, .85)) if not ar else lerpf(1.0, .62, absf(f - .35) * 1.5)); var m := (5 if far else (8 if ar else 7)) if not cy else 4; var droop := (lerpf(-.42, .25, f) if not ar else lerpf(.12, .62, f)) if not cy else 1.9
			for j in m:
				var a := TAU * (j + g.randf_range(-.22, .22)) / m + i * 1.1; var d := Vector3(cos(a), 0, sin(a)); var ax := (d + Vector3.UP * (droop + g.randf_range(-.1, .1))).normalized(); var sd := Vector3(-d.z, 0, d.x); var l := L * g.randf_range(.88, 1.12) * (1.0 if not cy else 1.9); var wd := l * (.42 if not far else .6) if not cy else .75; var tn := tone * g.randf_range(.78, 1.12); var y0 := y; var base := Vector3(0, y, 0)
				if ar:       # araucária: galho nu com um tufo na ponta
					if not far: bark.tube([base, base + ax * l * .6 - Vector3.UP * l * .05, base + ax * l], [r * .24, r * .16, r * .06], 4, wood)
					for e in (3 if not far else 1): var b := a + e * 1.05; var p := base + ax * l * .95; lf.card(p, Vector3(cos(b), 0, sin(b)) * l * .36, (Vector3(-sin(b), .0, cos(b)) + Vector3.UP * .3 * (e - 1)).normalized() * l * .36, 4, func(w): return (w - p + Vector3.UP * 1.4).normalized(), func(w): return Color(tn.r, tn.g, tn.b, clampf(.8 + (w.y - p.y) * .2, .45, 1.1)))
					continue
				lf.card(base, sd * wd, ax * l * .5, 4, func(w): return (Vector3(w.x, 0, w.z) * .35 + Vector3.UP * 1.1).normalized() if not cy else (Vector3(w.x, .25, w.z)).normalized(), func(w): return Color(tn.r, tn.g, tn.b, clampf(.38 + Vector2(w.x, w.z).length() / maxf(.5, L) * .62, .3, 1.1)), 0.0)
				if not far and not cy and i < tiers - 2: lf.card(base - Vector3.UP * L * .06, (sd + Vector3.UP * .8).normalized() * wd * .7, ax * l * .47, 4, func(w): return (Vector3(w.x, 0, w.z) * .5 + Vector3.UP).normalized(), func(w): return Color(tn.r, tn.g, tn.b, clampf(.3 + Vector2(w.x, w.z).length() / maxf(.5, L) * .55, .25, .95)), 0.0)
	elif key in ["f_feto", "f_sam", "f_coqueiro"]:   # samambaiaçu, moita de samambaia e coqueiro: frondes em arco
		var coq := key == "f_coqueiro"; var moita := key == "f_sam"; var H := 10.5 if coq else (.15 if moita else 5.2); var top := Vector3(1.9 if coq else .25, H, .5 if coq else 0.0) if not moita else Vector3(0, H, 0); var L := 3.9 if coq else (1.9 if moita else 3.3); var nf := (17 if coq else (11 if moita else 14)) if not far else 8; var tc := Color("#8a7a66" if coq else "#4a3526").srgb_to_linear()
		if not moita: bark.tube([Vector3(-.2, -1, 0), Vector3(0, .3, 0), top * Vector3(.35, .5, .3), top], [.34, .24, .19, .15] if coq else [.3, .24, .2, .2], 5 if far else 8, tc)
		for i in nf:
			var a := TAU * i * .382 + g.randf_range(-.15, .15); var d := Vector3(cos(a), 0, sin(a)); var el := lerpf(1.25, -.35 if coq else .15, float(i) / nf); var sd := Vector3(-d.z, 0, d.x); var l := L * g.randf_range(.85, 1.1); var wd := l * (.3 if coq else .34) * (1.0 if not far else 1.3); var tn := g.randf_range(.9, 1.3); var b := lf.v.size(); var p := top; var seg := 3 if not far else 2; var cel := 2 if coq else 5
			for s in seg + 1:      # a fronde curva para baixo com o próprio peso
				var ff := float(s) / seg; if s > 0: p += (d + Vector3.UP * (el - (ff - .5 / seg) * (1.9 if coq else 1.5))).normalized() * l * 1.25 / seg
				for e in [-1.0, 1.0]: lf.v.append(p + sd * e * wd - Vector3.UP * wd * (.35 if coq else .12)); lf.n.append((Vector3.UP * 1.3 + d * .5 + sd * e * .3).normalized()); lf.c.append(Color(tn, tn * 1.05, tn * .85, clampf(.55 + ff * .5, .3, 1.1))); lf.u.append(Vector2((cel % 4) * .25 + .0015 + (e * .5 + .5) * .247, (cel / 4) * .5 + .003 + (1.0 - ff) * .494))
				if s > 0: var o := b + (s - 1) * 2; lf.x.append_array([o, o + 2, o + 1, o + 1, o + 2, o + 3])
		if coq and not far: for i in 5: var a := i * 1.3; var c := top + Vector3(cos(a) * .3, -.3, sin(a) * .3); bark.tube([c + Vector3.UP * .2, c + Vector3.UP * .1, c, c - Vector3.UP * .2], [.02, .15, .19, .04], 5, Color("#6b7a2c").srgb_to_linear())
	elif key == "f_bambu":   # touceira de bambu
		for i in (11 if not far else 5):
			var a := g.randf() * TAU; var o := Vector3(cos(a), 0, sin(a)) * g.randf_range(.1, 1.2); var H := g.randf_range(9.5, 14.5); var top := o * 2.4 + Vector3.UP * H; var cc := Color("#8fb04a").lerp(Color("#b8b060"), g.randf()).srgb_to_linear(); bark.tube([o - Vector3.UP * .5, o * 1.25 + Vector3.UP * H * .5, top], [.1, .085, .03], 5, cc)
			for j in (7 if not far else 3): var f := g.randf_range(.38, 1.0); var p := (o * 1.25).lerp(top, f); p.y = H * f; var b := g.randf() * TAU; var up := Vector3(cos(b) * .5, 1, sin(b) * .5).normalized(); var sx := up.cross(Vector3(g.randfn(), .1, g.randfn())).normalized(); var s := g.randf_range(.7, 1.15) * (1.0 if not far else 1.6); var tn := g.randf_range(1.0, 1.5); lf.card(p, sx * s, sx.cross(up) * s, 1, func(w): return (w * Vector3(1, 0, 1) + Vector3.UP * 1.5).normalized(), func(w): return Color(tn * 1.1, tn * 1.2, tn * .7, clampf(.5 + w.y * .035, .4, 1.1)))
	elif key == "f_acai":   # touceira de açaí
		for q in [[Vector3.ZERO, 15.5, .0], [Vector3(.9, 0, .5), 12.0, 2.0], [Vector3(-.6, 0, .8), 9.0, 4.0]].slice(0, 1 if far else 3):
			var a0: float = q[2]; var top: Vector3 = q[0] + Vector3(cos(a0) * 1.4, q[1], sin(a0) * 1.4); bark.tube([q[0] - Vector3.UP, q[0].lerp(top, .5) - Vector3(cos(a0), 0, sin(a0)) * .4, top], [.17, .13, .1], 5, Color("#8d8674").srgb_to_linear())
			for i in 9:
				var a := TAU * i / 9.0 + a0; var d := Vector3(cos(a), 0, sin(a)); var el := [.75, .25, -.15][i % 3] as float; var ax := (d + Vector3.UP * el).normalized(); var sd := Vector3(-d.z, 0, d.x); var L := 2.1
				for s in [-.45, .45]: lf.card(top, (sd + Vector3.UP * s).normalized() * 1.0, ax * L, 2, func(w): return (Vector3.UP * 1.2 + (w - top) * .25).normalized(), func(w): return Color(1.15, 1.25, .9, clampf(.95 - (w.y - top.y) * -.06, .5, 1.1)), 0.0)
	elif key == "f_sub":    # folhas grandes do chão da mata
		for i in 5: var a := PI * i / 5.0 + g.randf_range(-.2, .2); var s := g.randf_range(1.1, 1.6); lf.card(Vector3(g.randf_range(-.4, .4), -.15, g.randf_range(-.4, .4)), Vector3(cos(a), 0, sin(a)) * s, Vector3(sin(a) * .25, 1, -cos(a) * .25) * s, 3, func(w): return Vector3(w.x * .3, 1, w.z * .3).normalized(), func(w): return Color(1.1, 1.2, 1.0, clampf(.35 + w.y * .28, .3, 1.05)), 0.0)
	elif key == "f_arb":    # arbusto e árvore nova
		bark.tube([Vector3.DOWN * .5, Vector3(.2, 2.6, 0)], [.1, .05], 4, vine)
		for i in 15: var e := Vector3(g.randfn(), g.randfn() * .9, g.randfn()).normalized(); var p := Vector3(e.x * 1.5, 2.2 + e.y * 1.7, e.z * 1.5); var up := (e + Vector3.UP * .7).normalized(); var sx := up.cross(Vector3(g.randfn(), .1, g.randfn())).normalized(); var s := g.randf_range(1.0, 1.6); var tn := g.randf_range(.9, 1.35); lf.card(p, sx * s, sx.cross(up) * s, i % 2, func(w): return ((w - Vector3(0, 1.4, 0)) + Vector3.UP).normalized(), func(w): return Color(tn, tn, tn * .9, clampf(.3 + w.y * .16, .28, 1.0)))
	elif key in ["f_teto", "f_teto_r"]:    # galhada que fecha o dossel por cima da pista (origem no meio da copa)
		for s in [-1.0, 1.0]: bark.tube([Vector3(s * 12.0, -3.5, 0), Vector3(s * 6.0, -1.2, s * 1.0), Vector3(s * .5, .4, s * 2.5)], [.42, .28, .08], 5, Color("#6f5a48").srgb_to_linear())
		for i in 46:
			var a := g.randf() * TAU; var d := sqrt(g.randf()); var p := Vector3(cos(a) * d * 11.0, g.randf_range(-1.6, 2.6) - d * d * 1.5, sin(a) * d * 7.5); var up := Vector3(g.randfn() * .45, 1, g.randfn() * .45).normalized(); var sx := up.cross(Vector3(g.randfn(), .1, g.randfn())).normalized(); var s := g.randf_range(1.9, 3.0); var tn := g.randf_range(.9, 1.25)
			lf.card(p, sx * s, sx.cross(up) * s, i % 2 if key == "f_teto" else 7, func(w): return Vector3(w.x * .04, 1, w.z * .05).normalized(), func(w): return Color(tn, tn * 1.05, tn * .85, clampf(.62 + w.y * .1, .4, 1.1)) if key == "f_teto" else Color(.42 if i % 3 else 1.0, .17, 1.0 if i % 3 else .6, clampf(.62 + w.y * .1, .4, 1.1)))
		for i in 4: var p := Vector3(g.randf_range(-7, 7), -1, g.randf_range(-4, 4)); var l := g.randf_range(2.5, 6.0); bark.tube([p, p + Vector3(.4, -l * .5, .2), p + Vector3(.1, -l, 0)], [.07, .06, .05], 3, vine)
	elif key == "f_portal":  # dois troncos que se encontram por cima da pista; 10 m de vão para cada lado
		for s in [-1.0, 1.0]:
			bark.tube([Vector3(s * 12.4, -2, 0), Vector3(s * 11.6, 3, .2), Vector3(s * 10.4, 7.5, -.2), Vector3(s * 6.0, 10.6, .1), Vector3(s * -1.5, 11.8, s * .6)], [1.5, 1.05, .9, .68, .3], 10, Color("#6a5642").srgb_to_linear())
			bark.tube([Vector3(s * 10.8, 1, .9), Vector3(s * 11.4, 5, -.9), Vector3(s * 8.5, 9.6, .8), Vector3(s * 3.0, 11.5, -.5)], [.16, .15, .13, .1], 4, vine)
		for i in 46:
			var f := g.randf_range(-1, 1); var p := Vector3(f * 11.5, 12.2 - f * f * 4.0 + g.randf_range(-.2, 1.8), g.randf_range(-1.8, 1.8)); var up := Vector3(g.randfn() * .5, 1, g.randfn() * .5).normalized(); var sx := up.cross(Vector3(g.randfn(), .1, g.randfn())).normalized(); var s := g.randf_range(1.0, 1.7); lf.card(p, sx * s, sx.cross(up) * s, i % 2, func(w): return Vector3(w.x * .03, 1, w.z * .2).normalized(), func(_w): return Color(1.2, 1.3, 1.0, g.randf_range(.55, 1.0)))
		for i in 11: var x := g.randf_range(-8.5, 8.5); var y := 11.0 - x * x * .035; var l := g.randf_range(1.0, 3.2); bark.tube([Vector3(x, y, 0), Vector3(x + .2, y - l * .5, .2), Vector3(x, y - l, 0)], [.07, .05, .04], 3, vine)
	var am := ArrayMesh.new(); bark.into(am, material("casca")); lf.into(am, material("folhas_neve" if neve else "folhas")); _m[name] = am; return am

## Planta a mata nos dois lados conforme th.mata: trees = [[espécie, peso]], big = espécie que passa do dossel e a cada quantas,
## clear = clareiras (fração da volta), half = meia largura, teto = parte do dossel fechada, teto_h = altura, chao = [[espécie, peso]], gap = folga entre árvores.
static func plant(tv: TrackView, g: RandomNumberGenerator, add: Callable, q: int) -> void:
	var t := tv.t; var P := t.main; var o: Dictionary = tv.th.mata; var dens: float = [.55, .8, 1.0, 1.15][q]; var DS: float = Track.DS; var half: float = o.get("half", 26.0); var clean: float = o.get("clean", .55)
	var open := func(i: int) -> float:   # 0 mata fechada, 1 clareira
		var s := i * DS; var L := P.n * DS; var v := clampf(1.0 - (minf(s, L - s) - 42.0) / 18.0, 0, 1)
		for c in o.get("clear", [.3, .62, .83]): v = maxf(v, clampf(1.0 - (absf(s - L * c) - half) / 14.0, 0, 1))
		return v
	var spot := func(i: int, l: float, r: float) -> Variant:
		var p := P.at(i, l)
		if tv.clearance(p.x, p.z) < r or not tv._clear_cuts(p, r) or tv.blocked(p, r * .6): return null
		p.y = tv.ground_y(p.x, p.z) - .2; return null if p.y < tv.water_y - 5.0 else p      # igapó: árvore grande aguenta água rasa
	var pick := func(l: Array) -> String:
		var k: float = g.randf() * l.reduce(func(a, e): return a + e[1], 0.0)
		for e in l: k -= e[1]; if k <= 0.0: return e[0]
		return l[0][0]
	var tree := func(n: String, p: Vector3, s: float, near: bool):
		tv.woods.append([p, height(n) * s, (KINDS[n][3] if KINDS.has(n) else CONES[n][2]) * s]); tv.big.append([p, girth(n) * 1.6 * s]); add.call(n if near else n + "_l", p, g.randf() * TAU, s)
	var emerg := 0.0; var bg: Array = o.get("big", []); var gap: float = o.get("gap", 1.0)
	for sd in [-1.0, 1.0]:
		# beira (a copa cobre a pista), meio e duas fileiras de fundo
		for row in [[2.6, 6.5, 8.0, true], [10.0, 21.0, 8.5, true], [25.0, 44.0, 10.0, false], [46.0, 82.0, 13.0, false]]:
			var s := g.randf() * 6.0
			while s < P.n * DS:
				var i := P.wrapi_(int(s / DS)); s += row[2] * gap * g.randf_range(.75, 1.3) / dens; var op: float = open.call(i)
				if g.randf() < op * (1.0 if row[0] < 9.0 else (clean if row[0] < 40.0 else .4)): continue
				var n: String = pick.call(o.trees); if bg.size() and emerg <= 0.0 and row[0] < 24.0: n = bg[0]; emerg = bg[1]
				var rr: float = girth(n) * 2.4 if not CONES.has(n) or n == "f_araucaria" else CONES[n][2] * .8
				var p: Variant = spot.call(i, sd * (P.wall[i] + rr + g.randf_range(row[0], row[1])), 2.0 + girth(n) * 1.6)
				if p != null: tree.call(n, p, g.randf_range(.88, 1.16), row[3]); emerg -= 1.0
		var s2 := 0.0; var fu: Array = o.get("fundo", [["f_arb", 1.0]])
		while s2 < P.n * DS:   # mata baixa mais ao fundo: tapa o horizonte entre os troncos
			var i := P.wrapi_(int(s2 / DS)); s2 += 3.4 * g.randf_range(.7, 1.3) / dens; if g.randf() < open.call(i) * maxf(.6, clean): continue
			var p: Variant = spot.call(i, sd * (P.wall[i] + g.randf_range(9.0, 24.0)), 3.0)
			if p != null and p.y > tv.water_y - 1.6: var n: String = pick.call(fu); add.call(n, p, g.randf() * TAU, g.randf_range(1.5, 2.6) if n in ["f_arb", "f_sam"] else g.randf_range(.9, 1.35))
		var s := 0.0; var ch: Array = o.get("chao", [["f_acai", .07], ["f_sub", .51], ["f_arb", .42]])
		while s < P.n * DS:   # chão da mata, logo atrás da mureta
			var i := P.wrapi_(int(s / DS)); s += 2.3 * g.randf_range(.7, 1.3) / dens; var n: String = pick.call(ch); var p: Variant = spot.call(i, sd * (P.wall[i] + 1.5 + g.randf_range(.6, 9.0)), 2.0)
			if p != null and p.y > tv.water_y - .1: add.call(n, p, g.randf() * TAU, g.randf_range(.75, 1.25))
	# dossel fechado sobre a pista, com falhas por onde entra o sol
	var s3 := 0.0; var th: float = o.get("teto_h", 16.5); var tk: String = o.get("teto_m", "f_teto")
	while s3 < P.n * DS and o.get("teto", 1.0) > 0.0:
		var i := P.wrapi_(int(s3 / DS)); s3 += g.randf_range(10.0, 15.0)
		if open.call(i) > .1 or t.on_bridge(i, 10) or g.randf() > o.get("teto", 1.0): continue
		var p := P.at(i, g.randf_range(-3.5, 3.5)); p.y = P.pos[i].y + g.randf_range(th, th + 3.5); add.call(tk, p, P.yaw(i) + g.randf_range(-.25, .25), g.randf_range(1.0, 1.25) * o.get("teto_s", 1.0)); tv.woods.append([p, 0.0, 9.0])
## Medida da mata: parte da volta com árvore alta (mais de 18 m) a até 16 m da mureta nos dois lados, e parte com copa por cima.
static func measure(tv: TrackView) -> Dictionary:
	var P := tv.t.main; var both := 0; var over := 0; var hs := []
	for i in P.n:
		var l := false; var r := false; var o := false
		for e in tv.woods:
			var d := Vector2(e[0].x - P.pos[i].x, e[0].z - P.pos[i].z).length(); if d > 30.0: continue
			if e[1] > 18.0 and d < P.wall[i] + 16.0:
				if P.lat(e[0], i) < 0: l = true
				else: r = true
			if d < e[2] + 2.0: o = true
		both += int(l and r); over += int(o)
	for e in tv.woods: if e[1] > 0.0: hs.append(e[1])
	hs.sort(); return {lados = both * 100.0 / P.n, dossel = over * 100.0 / P.n, n = hs.size(), media = hs[hs.size() / 2], maior = hs[-1], menor = hs[0]}
