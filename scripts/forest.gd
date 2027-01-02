extends RefCounted
class_name Forest
## Mata alta da Floresta Amazônica. Árvores montadas por código: tronco com raízes tabulares, galhos e cachos de folhas
## recortadas de assets/folhas.bin (tools/make_folhas.py). Medidas em metros. Cada espécie tem a versão de longe ("_l").
const KINDS := {
	#            altura, tronco, raízes, raio da copa, início da copa, cachos, tamanho do cacho, célula, tom, casca
	f_sumauma = [44.0, 1.55, 7, 13.5, .74, 96, 6.4, 1, "#dfe6c0", "#a59a86"],     # emergente, passa por cima do dossel
	f_castanha = [33.0, 1.0, 4, 9.0, .62, 84, 5.2, 0, "#cfe0ae", "#6f5a48"],
	f_dossel = [26.0, .72, 5, 8.6, .52, 84, 4.8, 0, "#e6efba", "#7d6c58"],
	f_ipe = [22.0, .5, 3, 6.8, .46, 64, 4.3, 1, "#d2eaa6", "#5d4b3c"],
}
static var _m := {}
static var _mat := {}
static func material(k: String) -> ShaderMaterial:
	if not _mat.has(k):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % k)
		if k == "casca": m.set_shader_parameter("noise", TrackView.noise_tex())
		else: m.set_shader_parameter("tex", _tex())
		_mat[k] = m
	return _mat[k]
## Textura com mipmaps; a transparência é reforçada em cada nível, senão a copa fica rala de longe.
static func _tex() -> ImageTexture:
	var im := Image.new(); im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/folhas.bin")); im.convert(Image.FORMAT_RGBA8); im.generate_mipmaps()
	var d := im.get_data(); var w := im.get_width(); var lv := 0; var o := 0
	while w >= 1:
		var n := w * w * 4
		if lv >= 2: for i in range(o + 3, o + n, 4): d[i] = mini(255, int(d[i] * (1.0 + (lv - 1) * .28)))
		o += n; w /= 2; lv += 1
	return ImageTexture.create_from_image(Image.create_from_data(im.get_width(), im.get_height(), true, Image.FORMAT_RGBA8, d))

class B:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var c := PackedColorArray(); var x := PackedInt32Array()
	func card(p: Vector3, nx: Vector3, ny: Vector3, cel: int, nrm: Callable, col: Callable, y0 := -1.0) -> void:
		var b := v.size()
		for q in [[-1.0, y0], [1.0, y0], [1.0, y0 + 2.0], [-1.0, y0 + 2.0]]:
			var w: Vector3 = p + nx * q[0] + ny * q[1]; v.append(w); n.append(nrm.call(w)); c.append(col.call(w)); u.append(Vector2((cel % 2) * .5 + .003 + (q[0] * .5 + .5) * .494, (cel / 2) * .5 + .003 + (1.0 - (q[1] - y0) * .5) * .494))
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
	var far := name.ends_with("_l"); var key := name.trim_suffix("_l"); var g := RandomNumberGenerator.new(); g.seed = key.hash(); var bark := B.new(); var lf := B.new(); var vine := Color("#3c4a26").srgb_to_linear()
	if KINDS.has(key):
		var k: Array = KINDS[key]; var H: float = k[0]; var r: float = k[1]; var R: float = k[3]; var c0: float = H * k[4]; var wood := Color(k[9]).srgb_to_linear(); var tone := Color(k[8]).srgb_to_linear() * 1.35; var bend := Vector3(g.randf_range(-.9, .9), 0, g.randf_range(-.9, .9))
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
			var a := TAU * i / nb + g.randf_range(-.3, .3); var d := Vector3(cos(a), 0, sin(a)); var hh := lerpf(c0, H * .84, g.randf_range(.1, 1.0)); var base := bend + Vector3.UP * (hh - R * .34); var tip := bend + d * R * g.randf_range(.55, .74) + Vector3.UP * hh
			if not far: bark.tube([base, base.lerp(tip, .5) + Vector3.UP * R * .05, tip], [r * .36, r * .24, r * .08], 5, wood)
			tops.append([tip, R * g.randf_range(.4, .54)])
		var nc: int = int(k[5] * (.3 if far else 1.0)); var sz: float = k[6] * (1.75 if far else 1.0); var mid := bend + Vector3.UP * (H * .82)
		for i in nc:
			var t: Array = tops[i % tops.size()]; var e := Vector3(g.randfn(), g.randfn() * .8 + .25, g.randfn()).normalized(); var p: Vector3 = t[0] + Vector3(e.x, e.y * .55, e.z) * float(t[1]) * g.randf_range(.45, 1.0)
			# o cacho fica meio deitado, como as folhas de verdade buscando a luz
			var up := (e * .7 + Vector3.UP * .75 + Vector3(g.randf_range(-.5, .5), 0, g.randf_range(-.5, .5))).normalized(); var sx := up.cross(Vector3(g.randfn(), .1, g.randfn())).normalized(); var sy := sx.cross(up); var s := sz * g.randf_range(.38, .62); var tn := tone * g.randf_range(.72, 1.12); tn.r *= g.randf_range(.9, 1.12)
			var ct: Vector3 = t[0]; var tr: float = t[1]
			lf.card(p, sx * s, sy * s, k[7], func(w): return ((w - mid) * Vector3(1, 1.5, 1) + (w - ct) * .8 + Vector3.UP * 3.0).normalized(), func(w): return Color(tn.r, tn.g, tn.b, clampf(.42 + (w.y - ct.y) / (tr * 1.3) * .5 + (w - ct).length() / tr * .18, .22, 1.15)))
		if not far and key in ["f_sumauma", "f_castanha", "f_dossel"]:   # cipós pendurados
			for i in 5:
				var t: Array = tops[1 + g.randi() % (tops.size() - 1)]; var p: Vector3 = t[0] + Vector3(g.randf_range(-2, 2), -.5, g.randf_range(-2, 2)); var l := minf(g.randf_range(5, 12), p.y - 9.5)
				if l > 2.0: bark.tube([p, p + Vector3(.5, -l * .5, .2), p + Vector3(.1, -l, -.2)], [.07, .06, .05], 3, vine)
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
	elif key == "f_teto":    # galhada que fecha o dossel por cima da pista (origem no meio da copa)
		for s in [-1.0, 1.0]: bark.tube([Vector3(s * 12.0, -3.5, 0), Vector3(s * 6.0, -1.2, s * 1.0), Vector3(s * .5, .4, s * 2.5)], [.42, .28, .08], 5, Color("#6f5a48").srgb_to_linear())
		for i in 46:
			var a := g.randf() * TAU; var d := sqrt(g.randf()); var p := Vector3(cos(a) * d * 11.0, g.randf_range(-1.6, 2.6) - d * d * 1.5, sin(a) * d * 7.5); var up := Vector3(g.randfn() * .45, 1, g.randfn() * .45).normalized(); var sx := up.cross(Vector3(g.randfn(), .1, g.randfn())).normalized(); var s := g.randf_range(1.9, 3.0); var tn := g.randf_range(.9, 1.25)
			lf.card(p, sx * s, sx.cross(up) * s, i % 2, func(w): return Vector3(w.x * .04, 1, w.z * .05).normalized(), func(w): return Color(tn, tn * 1.05, tn * .85, clampf(.62 + w.y * .1, .4, 1.1)))
		for i in 4: var p := Vector3(g.randf_range(-7, 7), -1, g.randf_range(-4, 4)); var l := g.randf_range(2.5, 6.0); bark.tube([p, p + Vector3(.4, -l * .5, .2), p + Vector3(.1, -l, 0)], [.07, .06, .05], 3, vine)
	elif key == "f_portal":  # dois troncos que se encontram por cima da pista; 10 m de vão para cada lado
		for s in [-1.0, 1.0]:
			bark.tube([Vector3(s * 12.4, -2, 0), Vector3(s * 11.6, 3, .2), Vector3(s * 10.4, 7.5, -.2), Vector3(s * 6.0, 10.6, .1), Vector3(s * -1.5, 11.8, s * .6)], [1.5, 1.05, .9, .68, .3], 10, Color("#6a5642").srgb_to_linear())
			bark.tube([Vector3(s * 10.8, 1, .9), Vector3(s * 11.4, 5, -.9), Vector3(s * 8.5, 9.6, .8), Vector3(s * 3.0, 11.5, -.5)], [.16, .15, .13, .1], 4, vine)
		for i in 46:
			var f := g.randf_range(-1, 1); var p := Vector3(f * 11.5, 12.2 - f * f * 4.0 + g.randf_range(-.2, 1.8), g.randf_range(-1.8, 1.8)); var up := Vector3(g.randfn() * .5, 1, g.randfn() * .5).normalized(); var sx := up.cross(Vector3(g.randfn(), .1, g.randfn())).normalized(); var s := g.randf_range(1.0, 1.7); lf.card(p, sx * s, sx.cross(up) * s, i % 2, func(w): return Vector3(w.x * .03, 1, w.z * .2).normalized(), func(_w): return Color(1.2, 1.3, 1.0, g.randf_range(.55, 1.0)))
		for i in 11: var x := g.randf_range(-8.5, 8.5); var y := 11.0 - x * x * .035; var l := g.randf_range(1.0, 3.2); bark.tube([Vector3(x, y, 0), Vector3(x + .2, y - l * .5, .2), Vector3(x, y - l, 0)], [.07, .05, .04], 3, vine)
	var am := ArrayMesh.new(); bark.into(am, material("casca")); lf.into(am, material("folhas")); _m[name] = am; return am

## Planta a mata nos dois lados. Abre só na largada e em três clareiras; no resto o dossel fecha por cima.
static func plant(tv: TrackView, g: RandomNumberGenerator, add: Callable, q: int) -> void:
	var t := tv.t; var P := t.main; var dens: float = [.55, .8, 1.0, 1.15][q]; var open := func(i: int) -> float:   # 0 mata fechada, 1 clareira
		var s := i * Track.DS; var L := P.n * Track.DS; var o := clampf(1.0 - (minf(s, L - s) - 42.0) / 18.0, 0, 1)
		for c in [.3, .62, .83]: o = maxf(o, clampf(1.0 - (absf(s - L * c) - 26.0) / 14.0, 0, 1))
		return o
	var spot := func(i: int, l: float, r: float) -> Variant:
		var p := P.at(i, l)
		if tv.clearance(p.x, p.z) < r or not tv._clear_cuts(p, r) or tv.blocked(p, r * .6): return null
		p.y = tv.ground_y(p.x, p.z) - .2; return null if p.y < tv.water_y - 5.0 else p      # igapó: árvore grande aguenta água rasa
	var tree := func(n: String, p: Vector3, s: float, near: bool): tv.woods.append([p, KINDS[n][0] * s, KINDS[n][3] * s]); tv.big.append([p, KINDS[n][1] * 1.6 * s]); var yw := g.randf() * TAU; add.call(n if near else n + "_l", p, yw, s); if near: add.call(n + "_l#", p, yw, s)
	var emerg := 0.0; var DS: float = Track.DS
	for sd in [-1.0, 1.0]:
		# três fileiras: beira (a copa cobre a pista), meio e fundo
		for row in [[2.6, 6.5, 8.0, true], [10.0, 21.0, 8.5, true], [25.0, 44.0, 10.0, false], [46.0, 82.0, 13.0, false]]:
			var s := g.randf() * 6.0
			while s < P.n * DS:
				var i := P.wrapi_(int(s / DS)); s += row[2] * g.randf_range(.75, 1.3) / dens; var op: float = open.call(i)
				if g.randf() < op * (1.0 if row[0] < 9.0 else .55): continue
				var k := g.randf(); var n := "f_dossel" if k < .46 else ("f_castanha" if k < .74 else "f_ipe"); if emerg <= 0.0 and row[0] < 24.0: n = "f_sumauma"; emerg = 9.0
				var p: Variant = spot.call(i, sd * (P.wall[i] + KINDS[n][1] * 2.4 + g.randf_range(row[0], row[1])), 2.0 + KINDS[n][1] * 1.6)
				if p != null: tree.call(n, p, g.randf_range(.9, 1.15), row[3]); emerg -= 1.0
		var s2 := 0.0
		while s2 < P.n * DS:   # mata baixa mais ao fundo: tapa o horizonte entre os troncos
			var i := P.wrapi_(int(s2 / DS)); s2 += 3.4 * g.randf_range(.7, 1.3) / dens; if g.randf() < open.call(i) * .6: continue
			var p: Variant = spot.call(i, sd * (P.wall[i] + g.randf_range(9.0, 24.0)), 3.0)
			if p != null and p.y > tv.water_y - 1.6: add.call("f_arb", p, g.randf() * TAU, g.randf_range(1.5, 2.6))
		var s := 0.0
		while s < P.n * DS:   # palmeiras e chão da mata, logo atrás da mureta
			var i := P.wrapi_(int(s / DS)); s += 2.3 * g.randf_range(.7, 1.3) / dens; var k := g.randf(); var n := "f_acai" if k < .07 else ("f_sub" if k < .58 else "f_arb"); var p: Variant = spot.call(i, sd * (P.wall[i] + 1.5 + g.randf_range(.6, 9.0) ), 2.0)
			if p != null and p.y > tv.water_y - .1: add.call(n, p, g.randf() * TAU, g.randf_range(.75, 1.25))
	# dossel fechado sobre a pista, com falhas por onde entra o sol
	var s3 := 0.0
	while s3 < P.n * DS:
		var i := P.wrapi_(int(s3 / DS)); s3 += g.randf_range(10.0, 15.0)
		if open.call(i) > .1 or t.on_bridge(i, 10): continue
		var p := P.at(i, g.randf_range(-3.5, 3.5)); p.y = P.pos[i].y + g.randf_range(16.5, 20.0); add.call("f_teto", p, P.yaw(i) + g.randf_range(-.25, .25), g.randf_range(1.0, 1.25)); tv.woods.append([p, 0.0, 9.0])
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
