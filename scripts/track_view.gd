extends Node3D
class_name TrackView
## Constrói tudo o que se vê da pista: piso, zebras, muros, terreno, água, adornos, céu e luz.
var t: Track
var th := {}
var env := Environment.new()
var sun := DirectionalLight3D.new()
var water_y := -999.0
var plain := 0.0
var q := 2                      # qualidade 0 a 3
var spin: Array = []            # nós que giram: [nó, eixo, velocidade]
var mover_nodes: Array = []
var obst_nodes: Array = []
var box_mm: MultiMesh
var life: Life                  # só nas pistas especiais
var bow: Node3D                 # arco-íris que aparece em alguns mundos
var big: Array = []             # [ponto, raio] do que é grande
var ring_mm: MultiMesh
var coin_mm: MultiMesh
var _g := {}                    # grade do terreno
var _noise: NoiseTexture2D
static var _noise_tex: ImageTexture

static func noise_tex() -> ImageTexture:
	if _noise_tex == null:
		var n := FastNoiseLite.new(); n.frequency = .022; n.fractal_octaves = 4; n.seed = 11
		var im := n.get_seamless_image(256, 256); im.convert(Image.FORMAT_L8); im.generate_mipmaps(); _noise_tex = ImageTexture.create_from_image(im)
	return _noise_tex

func build(tr: Track, quality: int) -> void:
	t = tr; th = t.theme; q = quality
	_terrain_grid(); _sky(); _road(t.main, 0)
	for i in t.cuts.size(): _road(t.cuts[i].path, i + 1)
	_walls(); _terrain_mesh(); _water(); _bridge(); _decor(); _things()
	if th.has("life"): life = Life.new(); add_child(life); life.build(self)

func _c(k: String) -> Color: return Color(str(th[k]))

func _sky() -> void:
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/sky.gdshader")
	sm.set_shader_parameter("top", Color(th.sky[0])); sm.set_shader_parameter("hor", Color(th.sky[1])); sm.set_shader_parameter("ground", _c("fog")); sm.set_shader_parameter("suncol", _c("sun"))
	sm.set_shader_parameter("clouds", th.clouds); sm.set_shader_parameter("stars", th.get("stars", 0.0)); sm.set_shader_parameter("dim", th.get("dim", 0.0)); sm.set_shader_parameter("around", 1.0 if th.get("solta", false) else 0.0)
	var sky := Sky.new(); sky.sky_material = sm; sky.radiance_size = Sky.RADIANCE_SIZE_128; sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY; env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_sky_contribution = .55; env.ambient_light_color = Color(th.sky[1]).lerp(Color.WHITE, .4); env.ambient_light_energy = float(th.amb) * .72
	if th.get("glow", false): env.ambient_light_sky_contribution = .15; env.ambient_light_color = Color("#8f9cff"); env.ambient_light_energy = 1.15
	env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_white = 5.0; env.tonemap_exposure = .92
	env.fog_enabled = true; env.fog_light_color = _c("fog"); env.fog_density = th.fogd if th.has("fogd") else (.0026 if th.get("rain", false) or th.get("snow", false) else .0008); env.fog_sky_affect = .0; env.fog_aerial_perspective = .25
	env.adjustment_enabled = true; env.adjustment_saturation = 1.2; env.adjustment_contrast = 1.08
	env.glow_enabled = q >= 1; env.glow_intensity = .55 if not th.get("glow", false) else .85; env.glow_hdr_threshold = 1.0; env.glow_bloom = .03
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	sun.rotation_degrees = Vector3(th.sunrot[0], th.sunrot[1], 0); sun.light_color = _c("sun"); sun.light_energy = th.sune
	sun.shadow_enabled = q >= 1; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q >= 2 else DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = [40.0, 60.0, 95.0, 130.0][q]; sun.shadow_blur = 1.2; sun.shadow_opacity = .82; add_child(sun)
	Models.material("vc").set_shader_parameter("glow", th.get("vcglow", 2.2) if th.get("glow", false) else .7); Models.material("vc_sway").set_shader_parameter("glow", .7)

# ---------------------------------------------------------------- terreno
func _terrain_grid() -> void:
	var M := t.main; var r := Rect2(M.pos[0].x, M.pos[0].z, 0, 0); var lo := INF; var avg := 0.0
	for p in M.pos: r = r.expand(Vector2(p.x, p.z)); lo = minf(lo, p.y); avg += p.y
	avg /= M.n; r = r.grow(170.0); var cs := 7.0; var w := int(r.size.x / cs) + 2; var h := int(r.size.y / cs) + 2; var n := w * h
	var ws := PackedFloat32Array(); ws.resize(n); var hs := PackedFloat32Array(); hs.resize(n); var dm := PackedFloat32Array(); dm.resize(n); dm.fill(999.0)
	var paths := [M]; for c in t.cuts: paths.append(c.path)
	for P in paths:
		for i in range(0, P.n, 3):
			var fly: bool = P == M and t.on_bridge(i, -4); var p: Vector3 = P.pos[i]; var gx := int((p.x - r.position.x) / cs); var gz := int((p.z - r.position.y) / cs)
			for z in range(maxi(0, gz - 6), mini(h, gz + 8)):
				for x in range(maxi(0, gx - 6), mini(w, gx + 8)):
					var qx := r.position.x + x * cs; var qz := r.position.y + z * cs; var dx := qx - p.x; var dz := qz - p.z; var d := sqrt(dx * dx + dz * dz)
					if d > 46.0: continue
					var k := z * w + x; var lat: float = dx * P.right[i].x + dz * P.right[i].z
					var hh: float = p.y + clampf(lat, -P.wall[i], P.wall[i]) * P.bank[i] + clampf(dx * P.tan[i].x + dz * P.tan[i].z, -8, 8) * P.slope[i]
					dm[k] = minf(dm[k], d - P.wall[i])
					if fly: continue
					var g := 1.0 / (d * d * d * d + 2.0); ws[k] += g; hs[k] += g * hh
	# longe da pista: média suave das alturas
	var sea: bool = th.water != "" and not th.get("solta", false); water_y = lo - 2.6 if sea or th.water == "nuvem" else -999.0
	var poly := PackedVector2Array(); for i in range(0, M.n, 6): poly.append(Vector2(M.pos[i].x, M.pos[i].z))
	var no := FastNoiseLite.new(); no.seed = t.info.seed; no.frequency = .011; no.fractal_octaves = 3
	var hill: float = th.relief; var M2 := M; var bu := int(t.bridge.get("under", -1))
	plain = lo - 3.0
	var H := PackedFloat32Array(); H.resize(n); var cg := 5; var far := {}
	for z in h:
		for x in w:
			var k := z * w + x; var qx := r.position.x + x * cs; var qz := r.position.y + z * cs
			var base: float
			if ws[k] > 0.0: base = hs[k] / ws[k]
			else:
				var ck := Vector2i(x / cg, z / cg)
				if not far.has(ck):
					var a := 0.0; var b := 0.0
					for i in range(0, M.n, 24): var e := 1.0 / (pow(M.pos[i].x - qx, 2) + pow(M.pos[i].z - qz, 2) + 1.0); a += e; b += e * M.pos[i].y
					far[ck] = b / a
				base = far[ck]
			var out := smoothstep(4.0, 60.0, dm[k]) if dm[k] < 900.0 else 1.0
			var y := base + (no.get_noise_2d(qx, qz) + .22) * hill * 1.6 * out
			if sea and dm[k] > 2.0 and not Geometry2D.is_point_in_polygon(Vector2(qx, qz), poly): y = lerpf(y, water_y - 5.0, smoothstep(6.0, 52.0, dm[k]))
			if dm[k] < 4.5: y -= 1.0
			if bu >= 0:
				# corta o terreno dos dois lados da pista que passa por baixo
				var w2 := Vector2(qx - M2.pos[bu].x, qz - M2.pos[bu].z)
				if w2.length() < 78.0:
					var ui := M2.locate(Vector3(qx, 0, qz), bu)
					if absi(ui - bu) < 40: y = minf(y, M2.pos[ui].y - .9 + maxf(0.0, absf(M2.lat(Vector3(qx, 0, qz), ui)) - M2.wall[ui] - 7.0) * .8)
			if not sea: y = lerpf(plain - 1.0, y, smoothstep(0.0, 11.0, minf(minf(x, z), minf(w - 1 - x, h - 1 - z))))
			H[k] = y
	_g = {r = r, cs = cs, w = w, h = h, H = H, dm = dm}

func ground_y(x: float, z: float) -> float:
	var fx := (x - _g.r.position.x) / _g.cs as float; var fz := (z - _g.r.position.y) / _g.cs as float
	var ix := clampi(int(fx), 0, _g.w - 2); var iz := clampi(int(fz), 0, _g.h - 2); var u := clampf(fx - ix, 0, 1); var v := clampf(fz - iz, 0, 1); var k: int = iz * _g.w + ix
	return lerpf(lerpf(_g.H[k], _g.H[k + 1], u), lerpf(_g.H[k + _g.w], _g.H[k + _g.w + 1], u), v)
func clearance(x: float, z: float) -> float:
	var ix := clampi(int((x - _g.r.position.x) / _g.cs + .5), 0, _g.w - 1); var iz := clampi(int((z - _g.r.position.y) / _g.cs + .5), 0, _g.h - 1)
	return _g.dm[iz * _g.w + ix]

func _ground_mat() -> ShaderMaterial:
	if not _g.has("mat"):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/ground.gdshader"); m.set_shader_parameter("c1", _c("ground")); m.set_shader_parameter("c2", _c("ground2")); m.set_shader_parameter("noise", noise_tex()); m.set_shader_parameter("water_y", water_y); m.set_shader_parameter("caustic", 1.0 if th.get("deep", false) else 0.0)
		if t.info.theme == "futuro" or th.get("neon", false): m.set_shader_parameter("neon", 1.0); m.set_shader_parameter("grid", Color(th.curb[1]))
		_g.mat = m
	return _g.mat
func _terrain_mesh() -> void:
	if th.get("solta", false): _slab(); return
	var w: int = _g.w; var h: int = _g.h; var step := 24
	for bz in range(0, h - 1, step):
		for bx in range(0, w - 1, step):
			var nx := mini(step, w - 1 - bx) + 1; var nz := mini(step, h - 1 - bz) + 1; var v := PackedVector3Array(); var no := PackedVector3Array(); var ix := PackedInt32Array()
			for z in nz:
				for x in nx:
					var gx := bx + x; var gz := bz + z; var k := gz * w + gx
					v.append(Vector3(_g.r.position.x + gx * _g.cs, _g.H[k], _g.r.position.y + gz * _g.cs))
					no.append(Vector3(_g.H[gz * w + maxi(0, gx - 1)] - _g.H[gz * w + mini(w - 1, gx + 1)], _g.cs * 2.0, _g.H[maxi(0, gz - 1) * w + gx] - _g.H[mini(h - 1, gz + 1) * w + gx]).normalized())
			for z in nz - 1: for x in nx - 1: var a := z * nx + x; ix.append_array([a, a + 1, a + nx, a + 1, a + nx + 1, a + nx])
			_add(v, no, PackedVector2Array(), PackedVector2Array(), PackedColorArray(), ix, _ground_mat(), false)
	# planície até o horizonte
	var pl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(5000, 5000); pl.mesh = pm; var c: Vector2 = _g.r.get_center()
	pl.position = Vector3(c.x, plain, c.y); pl.material_override = _ground_mat(); pl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if th.water == "": add_child(pl)
	else: pl.free()
func _water() -> void:
	if th.water == "" or th.get("solta", false) and th.water != "nuvem": return
	var mi := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(5000, 5000); mi.mesh = pm; var c: Vector2 = _g.r.get_center(); mi.position = Vector3(c.x, water_y, c.y)
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/water.gdshader"); m.set_shader_parameter("noise", noise_tex())
	if th.water == "lava": m.set_shader_parameter("lava", 1.0)
	elif th.water == "chocolate": m.set_shader_parameter("deep", Color("#5a2c14"))
	elif th.water == "nuvem": m.set_shader_parameter("deep", Color("#c9d8f4")); m.set_shader_parameter("soft", 1.0); mi.position.y -= 34.0
	else: m.set_shader_parameter("deep", Color(th.water))
	mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

func _add(v, n, uv, uv2, c, ix, m: Material, shadow := true) -> MeshInstance3D:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_INDEX] = ix
	if uv.size(): a[Mesh.ARRAY_TEX_UV] = uv
	if uv2.size(): a[Mesh.ARRAY_TEX_UV2] = uv2
	if c.size(): a[Mesh.ARRAY_COLOR] = c
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := MeshInstance3D.new(); mi.mesh = am; mi.material_override = m
	if not shadow: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi); return mi

# ---------------------------------------------------------------- pista
func _road(P: Track.Path, id: int) -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/road.gdshader"); m.set_shader_parameter("noise", noise_tex()); m.set_shader_parameter("road", _c("road") if id == 0 else _c("road").lerp(_c("ground2"), .55))
	m.set_shader_parameter("curb1", Color(th.curb[0])); m.set_shader_parameter("curb2", Color(th.curb[1]))
	m.set_shader_parameter("dirt", 1.0 if th.surf in ["terra", "areia"] or id > 0 else 0.0); m.set_shader_parameter("wet", (1.0 if th.surf == "molhado" else (.55 if th.get("rain", false) else 0.0)) if id == 0 else 0.0)
	m.set_shader_parameter("neon", 1.0 if th.surf == "neon" and id == 0 else 0.0); m.set_shader_parameter("ice", 1.0 if th.surf in ["neve", "gelo"] else 0.0); m.set_shader_parameter("cut", 1.0 if id > 0 else 0.0)
	var cw := 1.0 if id == 0 else 0.0; var lift := .0 if id == 0 else -.03; var chunk := 60
	var total := P.n if P.closed else P.n - 1; var s0 := 0
	while s0 < total:
		var s1 := mini(total, s0 + chunk); var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
		var gv := PackedVector3Array(); var gn := PackedVector3Array(); var gi := PackedInt32Array()
		for i in range(s0, s1 + 1):
			var j := P.wrapi_(i); var hw := P.half[j]; var up := (Vector3.UP - P.right[j] * P.bank[j] - P.tan[j] * P.slope[j]).normalized(); var z := 0.0
			for d in range(-9, 10, 3): z = maxf(z, absf(P.curv[P.wrapi_(j + d)]))
			z = smoothstep(.006, .011, z)
			var ls := [-hw - cw, -hw - .001, -hw * .5, 0.0, hw * .5, hw + .001, hw + cw]
			for l in ls:
				v.append(P.at(j, l) + Vector3.UP * (lift + (.05 if absf(l) > hw + .5 else 0.0) * z)); n.append(up); uv.append(Vector2(l, i * Track.DS)); uv2.append(Vector2(hw, 0)); c.append(Color(z, 0, 0))
			# acostamento e talude
			var wl := P.wall[j]
			for sd in [-1.0, 1.0]:
				var e := P.at(j, sd * wl); var o := P.at(j, sd * (wl + 7.0)); o.y = minf(o.y - 1.0, ground_y(o.x, o.z) - .6)
				if id == 0 and (t.on_bridge(j) or th.get("solta", false)): o = P.at(j, sd * (wl + .45)) - Vector3.UP * .4
				gv.append_array([P.at(j, sd * (hw + cw - .05)) - Vector3.UP * .05, e - Vector3.UP * .05, o]); var sl: Vector3 = (Vector3.UP + P.right[j] * float(sd) * .3).normalized(); gn.append_array([up, up, sl])
			if i < s1:
				var a := (i - s0) * 7; for k in 6: ix.append_array([a + k, a + k + 7, a + k + 1, a + k + 1, a + k + 7, a + k + 8])
				var b := (i - s0) * 6
				for k in [0, 1]: gi.append_array([b + k, b + k + 1, b + k + 6, b + k + 1, b + k + 7, b + k + 6]); gi.append_array([b + 3 + k, b + 9 + k, b + 4 + k, b + 4 + k, b + 9 + k, b + 10 + k])
		_add(v, n, uv, uv2, c, ix, m, false)
		if id == 0: _add(gv, gn, PackedVector2Array(), PackedVector2Array(), PackedColorArray(), gi, _ground_mat(), false)
		s0 = s1

func _walls() -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/wall.gdshader"); m.set_shader_parameter("c1", _c("wall")); m.set_shader_parameter("c2", _c("wall2")); m.set_shader_parameter("glow", 1.8 if th.get("glow", false) else 0.0)
	for id in t.cuts.size() + 1:
		var P := t.path(id)
		for sd in [-1.0, 1.0]:
			var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var ix := PackedInt32Array(); var run := -2; var total := P.n + 1 if P.closed else P.n
			for i in total:
				var j := P.wrapi_(i); var p := P.at(j, sd * P.wall[j]); var open := false
				if id == 0: open = not t.in_cut(p, j, -.2).is_empty()
				else:
					var c: Dictionary = t.cuts[id - 1]; var g: int = c.a + j if j < P.n / 2 else c.b - (P.n - 1 - j); var mi := t.main.locate(p, g); open = absf(t.main.lat(p, mi)) < t.main.wall[mi] + .2
				if open: run = -2; continue
				var r: Vector3 = P.right[j] * float(sd); var u := i * Track.DS; var b := v.size()
				# perfil: face interna, topo e face externa
				for k in [[-.14, -.5, 0.0, -1.0], [-.14, .78, .80, -1.0], [-.14, .78, .84, 0.0], [.22, .78, 1.0, 0.0], [.22, .78, .84, 1.0], [.22, -1.4, 0.0, 1.0]]:
					v.append(p + r * k[0] + Vector3.UP * k[1]); n.append(Vector3.UP if k[3] == 0.0 else r * k[3]); uv.append(Vector2(u, k[2]))
				if run == i - 1:
					for f in [0, 2, 4]:
						var a: int = b - 6 + f; var q4 := [a, a + 1, b + f, a + 1, b + f + 1, b + f]
						if sd > 0: q4 = [a, b + f, a + 1, a + 1, b + f, b + f + 1]
						ix.append_array(q4)
				run = i
			if ix.size(): _add(v, n, uv, PackedVector2Array(), PackedColorArray(), ix, m, q >= 2)

# ---------------------------------------------------------------- ponte
func _bridge() -> void:
	if t.bridge.is_empty(): return
	var P := t.main; var c: int = t.bridge.over; var v := PackedVector3Array(); var n := PackedVector3Array(); var ix := PackedInt32Array(); var m := StandardMaterial3D.new(); m.albedo_color = _c("wall").lerp(Color("#8d95a0"), .6); m.roughness = .9; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var k := 0
	for q in range(-Track.SPAN, Track.SPAN + 1):
		var j := P.wrapi_(c + q); var w := P.wall[j] + .45; var rt := P.right[j]
		# laje: lateral esquerda, fundo e lateral direita
		var a := P.at(j, -w) + Vector3.UP * .1; var b := P.at(j, w) + Vector3.UP * .1; var a2 := P.at(j, -w + .5) - Vector3.UP * 1.25; var b2 := P.at(j, w - .5) - Vector3.UP * 1.25
		v.append_array([a, a2, a2, b2, b2, b]); n.append_array([-rt, -rt, Vector3.DOWN, Vector3.DOWN, rt, rt])
		if k > 0:
			for f in [0, 2, 4]: var i: int = k * 6 + f; ix.append_array([i - 6, i - 5, i, i - 5, i + 1, i])
		k += 1
	_add(v, n, PackedVector2Array(), PackedVector2Array(), PackedColorArray(), ix, m, q_shadow())
	# pilares: nunca dentro da pista de baixo
	for q in range(-Track.SPAN, Track.SPAN + 1, 6):
		var j := P.wrapi_(c + q)
		for sd in [-1.0, 1.0]:
			var p := P.at(j, sd * (P.wall[j] - 2.2)); var ui := P.locate(p, t.bridge.under)
			if absf(P.lat(p, ui)) < P.wall[ui] + 1.6: continue
			var g := ground_y(p.x, p.z) - 1.0; var h := p.y - 1.2 - g
			if h < 1.6: continue
			var mi := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = .8; cy.bottom_radius = .95; cy.height = h; cy.radial_segments = 14; cy.rings = 1; mi.mesh = cy; mi.material_override = m; mi.position = Vector3(p.x, g + h * .5, p.z); add_child(mi)
func q_shadow() -> bool: return q >= 1

# ---------------------------------------------------------------- adornos
func _decor() -> void:
	if th.has("life"): _decor_world(); return
	var rng := RandomNumberGenerator.new(); rng.seed = t.info.seed * 13; var M := t.main; var put := {}
	var add := func(n: String, p: Vector3, yaw: float, s: float):
		var key := "%s|%d|%d" % [n, floori(p.x / 130.0), floori(p.z / 130.0)]
		if not put.has(key): put[key] = []
		put[key].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), p))
	var dens: float = [.45, .75, 1.0, 1.25][q]; var tall := ["bld_a", "bld_b", "bld_c", "bld_d", "bld_n1", "bld_n2", "bld_n3", "neo_a", "neo_b", "neo_c", "crane", "barn", "tent", "cont_a", "mesa", "hut", "cabin", "snowcabin", "igloo", "hangar", "iceberg", "casa_a", "casa_b", "casa_c", "loja_a", "loja_b"]
	var urban: bool = t.info.theme in ["cidade", "noite", "futuro", "porto", "centro", "vila", "aeroporto"]
	# ruas: fileira de prédios colada na calçada dos dois lados
	if th.has("street"):
		put["_big"] = []
		for sd in [-1.0, 1.0]:
			for i in range(3, M.n - 3, 6):
				if i < 16 or i > M.n - 26 or t.on_bridge(i, 8) or t.under_bridge(i, 8): continue
				var n: String = th.street[rng.randi() % th.street.size()]; var p := M.at(i, sd * (M.wall[i] + 9.6)); var clash := false
				if clearance(p.x, p.z) < 6.6: continue
				var mi := M.locate_all(p); if absf(M.lat(p, mi)) < M.wall[mi] + 8.4 and M.pos[mi].distance_to(p) < 30.0: continue
				for o in put["_big"]: if Vector2(o.x - p.x, o.z - p.z).length_squared() < 11.6 * 11.6: clash = true; break
				if clash: continue
				put["_big"].append(p); p.y = minf(ground_y(p.x, p.z), M.at(i, sd * M.wall[i]).y) - .35; add.call(n, p, M.yaw(i) - PI * .5 * sd, 1.0)
	for i in range(0, M.n, 5):
		if t.on_bridge(i, 4) or t.under_bridge(i, 4): continue
		for sd in [-1.0, 1.0]:
			if rng.randf() < .62 * dens:
				var n: String = th.near[rng.randi() % th.near.size()]; var l: float = sd * (M.wall[i] + rng.randf_range(1.6, 5.0)); var p := M.at(i, l)
				if clearance(p.x, p.z) > -1.5 or true:
					p.y = minf(p.y, lerpf(p.y, ground_y(p.x, p.z), clampf((absf(l) - M.wall[i]) / 7.0, 0, 1)))
					var bad := false
					for c in t.cuts:
						var ci: int = c.path.locate_all(p); if absf(c.path.lat(p, ci)) < c.path.wall[ci] + 1.5 and c.path.pos[ci].distance_to(p) < 14.0: bad = true
					var mi := M.locate_all(p); if absf(M.lat(p, mi)) < M.wall[mi] + 1.2 and M.pos[mi].distance_to(p) < 22.0: bad = true
					if not bad and p.y > water_y + .3:
						var y: float = M.yaw(i) + (PI * .5 * sd if n in ["lamp", "hut", "umb_a", "umb_b", "floodlight", "hangar"] else rng.randf() * TAU)
						if n == "lamp": y = M.yaw(i) + (PI * .5 if sd > 0 else -PI * .5)
						add.call(n, p - Vector3.UP * .1, y, rng.randf_range(.85, 1.2) if n != "lamp" else 1.0)
		if i % 10 == 0:
			for sd in [-1.0, 1.0]:
				var tries := 1 if urban else 2
				for k in tries:
					if rng.randf() > .8 * dens: continue
					var n: String = th.far[rng.randi() % th.far.size()]; var dd := rng.randf_range(13.0, 20.0) if urban and k == 0 else rng.randf_range(12.0, 70.0); var p := M.at(i, sd * (M.wall[i] + dd))
					var need := 11.0 if n in tall else 6.0
					if clearance(p.x, p.z) < need: continue
					p.y = ground_y(p.x, p.z) - .3
					if p.y < water_y + .4: continue
					var clash := false
					if n in tall:
						for o in put.get("_big", []): if o.distance_squared_to(p) < 17.0 * 17.0: clash = true
						if not clash: if not put.has("_big"): put["_big"] = []
						if not clash: put["_big"].append(p)
					if not clash: add.call(n, p, M.yaw(i) + PI * .5 * sd * (-1.0 if n in ["hangar", "casa_a", "casa_b", "casa_c"] else 1.0) + (0.0 if n in tall else rng.randf_range(-3, 3)), rng.randf_range(.9, 1.35))
	put.erase("_big")
	# arquibancadas junto à largada e marcos espalhados
	for sd in [-1.0, 1.0]:
		var i := M.wrapi_(-14 if sd < 0 else 8); var p := M.at(i, sd * (M.wall[i] + 4.5)); p.y = M.at(i, sd * M.wall[i]).y - .4
		if clearance(p.x + M.right[i].x * sd * 6.0, p.z + M.right[i].z * sd * 6.0) > 3.0: add.call("stand", p, M.yaw(i) - PI * .5 * sd, 1.0)
	var spot := 0
	for k in 6:
		var n: String = th.mark[k % th.mark.size()]; var i := M.wrapi_(int((k + .4) * M.n / 6.0)); var sd := 1.0 if k % 2 else -1.0
		for trial in 6:
			var p := M.at(i, sd * (M.wall[i] + 26.0 + trial * 5.0)); var sea := n in ["sailboat", "ship"]
			if sea:
				p = M.at(i, (1.0 if t.clockwise else -1.0) * -1.0 * (M.wall[i] + 75.0 + trial * 14.0)); if clearance(p.x, p.z) < 60.0 or ground_y(p.x, p.z) > water_y - 3.0: sd = -sd; continue
				p.y = water_y + .3; add.call(n, p, rng.randf() * TAU, 1.6); break
			if clearance(p.x, p.z) < 17.0 or ground_y(p.x, p.z) < water_y + .5: sd = -sd; continue
			p.y = ground_y(p.x, p.z) - .4; var y: float = M.yaw(i) + PI * .5 * float(sd)
			match n:
				"ferris": _ferris(p, y)
				"windmill": _windmill(p, y)
				"arch": pass
				"stand", "floodlight", "column", "mushroom", "lavaspike", "acacia": add.call(n, p, y + PI if n == "stand" else y, 1.0 if n in ["stand", "floodlight"] else (1.5 if n == "acacia" else 2.4))
				_: add.call(n, p, y + (PI if n in ["igreja", "templo"] else 0.0), 1.0)
			spot += 1; break
	if "arch" in th.mark:
		for k in 5: var i := int((k + .5) * M.n / 5.0); var a := Models.node("arch"); a.position = M.at(i, 0) - Vector3.UP * .3; a.rotation.y = M.yaw(i); a.scale = Vector3.ONE * ((M.wall[i] + 1.6) / 13.3); add_child(a)
	# horizonte
	if th.peak != "":
		var c: Vector2 = _g.r.get_center(); var rad: float = maxf(_g.r.size.x, _g.r.size.y) * .5 + 130.0; var np := 9 if th.peak != "volcano" else 3
		for k in np:
			var a := TAU * (k + rng.randf_range(-.25, .25)) / np; var n := Models.node(th.peak); var s := rng.randf_range(1.0, 1.9)
			n.position = Vector3(c.x + cos(a) * (rad + 60 * s), plain - 1.0 if th.water == "" else water_y - 4.0, c.y + sin(a) * (rad + 60 * s)); n.rotation.y = rng.randf() * TAU; n.scale = Vector3(s, s * rng.randf_range(.8, 1.15), s); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n)
	# placas de curva
	var last := -99
	for i in M.n:
		if absf(M.curv[i]) > .021 and i - last > 40:
			last = i; var sd := -signf(M.curv[i]); var j := M.wrapi_(i + 6)
			for k in 3:
				var jj := M.wrapi_(j + k * 3); var p := M.at(jj, sd * (M.wall[jj] + 1.0)); var clash := not t.in_cut(p, jj, -2.0).is_empty()
				if not clash: add.call("arrow_sign", p, M.yaw(jj) + (PI if sd < 0 else 0.0) + (.35 if sd > 0 else -.35), 1.0)
	_flush(put)

func _flush(put: Dictionary) -> void:
	var sway := ["palm_a", "palm_b", "oak_a", "oak_b", "oak_c", "pine_a", "pine_b", "pine_snow", "balloons", "acacia", "cerejeira", "samauma", "cipreste", "cipreste_r", "encantada", "bambu", "araucaria", "alga", "tulipas", "samambaia", "folhagem"]
	for key in put:
		var n: String = key.get_slice("|", 0); var lod := n.ends_with("#"); n = n.trim_suffix("#"); var arr: Array = put[key]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = Models.mesh(n); mm.instance_count = arr.size()
		var ce := Vector3.ZERO
		for i in arr.size(): ce += arr[i].origin
		ce /= arr.size()
		for i in arr.size(): var x: Transform3D = arr[i]; x.origin -= ce; mm.set_instance_transform(i, x)
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.position = ce
		if n in sway and mm.mesh.get_surface_count() == 1: mi.material_override = Models.material("vc_sway")
		var small := n in ["grass", "sunflower", "cone", "barrel", "umb_a", "umb_b", "surf", "arrow_sign", "candy", "rock_gray", "rock_sand", "rock_snow", "rock_lava", "hay"]
		mi.visibility_range_end = (190.0 if small else 520.0) * [.6, .8, 1.0, 1.3][q]
		if th.has("life"):
			var sz := mm.mesh.get_aabb().size.length(); small = sz < 3.4; mi.visibility_range_end = clampf(sz * 46.0, 150.0, 900.0) * [.6, .8, 1.0, 1.3][q]
		if small and q < 3: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if n.begins_with("f_"):   # mata: de perto a árvore completa, de longe a versão leve
			var cut: float = [75.0, 105.0, 140.0, 190.0][q]; mi.visibility_range_end = 620.0 * [.6, .8, 1.0, 1.3][q]; small = n in ["f_sub", "f_arb", "f_sam"]; if n.begins_with("f_teto"): mi.visibility_range_end = 420.0
			if lod: mi.visibility_range_begin = cut
			elif small: mi.visibility_range_end = cut * 1.25
			elif not n.ends_with("_l") and not n.begins_with("f_teto"): mi.visibility_range_end = cut
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if small or n.ends_with("_l") else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mi)

func _ferris(p: Vector3, y: float) -> void:
	var r := Node3D.new(); r.position = p; r.rotation.y = y; add_child(r); r.add_child(Models.node("ferris_base")); var w := Models.node("ferris_wheel"); w.position.y = 13; r.add_child(w); spin.append([w, Vector3.BACK, .16])
	for i in 16:
		var c := Models.node("ferris_cabin", {vc = _tint(Color.from_hsv(i / 16.0, .75, 1.0))}); r.add_child(c); c.set_meta("a", TAU * i / 16.0); spin.append([c, "cabin", .16])
func _windmill(p: Vector3, y: float) -> void:
	var r := Node3D.new(); r.position = p; r.rotation.y = y + PI; r.scale = Vector3.ONE * 1.5; add_child(r); r.add_child(Models.node("windmill_base")); var w := Models.node("windmill_fan"); w.position = Vector3(0, 8.7, 2.1); r.add_child(w); spin.append([w, Vector3.BACK, .7])
func _tint(c: Color) -> ShaderMaterial: var m: ShaderMaterial = Models.material("vc").duplicate(); m.set_shader_parameter("tint", c); return m

# ---------------------------------------------------------------- itens, moedas, rampas e obstáculos
func _things() -> void:
	var g := Models.node("gantry"); g.position = t.main.at(0, 0); g.rotation.y = t.main.yaw(0); g.scale.x = maxf(1.0, (t.main.wall[0] + 1.0) / 11.4); add_child(g)
	for r in t.ramps:
		var n := Models.node("ramp"); var i: int = r.i; n.position = t.main.at(i, r.l) + t.main.tan[i] * 3.4; n.position.y = t.main.height(n.position, t.main.locate(n.position, i)) - .01; n.rotation = Vector3(atan(t.main.slope[i]), t.main.yaw(i), 0); add_child(n)
	for p in t.pads:
		var P := t.path(int(p.get("cut", 0))); var i: int = p.i; var mi := MeshInstance3D.new(); var v := PackedVector3Array(); var uv := PackedVector2Array(); var ix := PackedInt32Array(); var no := PackedVector3Array()
		for k in 4:
			for s in [-2.2, 2.2]: v.append(P.at(i - 2 + k, p.l + s) + Vector3.UP * .06); uv.append(Vector2(.5 + s / 4.4, 1.0 - k / 3.0)); no.append(Vector3.UP)
			if k < 3: var a := k * 2; ix.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/flat.gdshader"); mi.free(); _add(v, no, uv, PackedVector2Array(), PackedColorArray(), ix, m, false)
	for o in t.obst: var n := Models.node(o.model); n.position = o.pos; n.rotation.y = o.yaw; n.scale = Vector3.ONE * (1.15 if o.model != "cone" else 1.6); add_child(n); obst_nodes.append(n)
	for m in t.movers: var n := Models.node(th.mov); add_child(n); mover_nodes.append(n)
	var mk := func(model: String, count: int, color: bool) -> MultiMesh:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = Models.mesh(model); mm.instance_count = count; var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if model != "caixa" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON; mi.custom_aabb = AABB(Vector3(-3000, -200, -3000), Vector3(6000, 400, 6000)); add_child(mi)
		if model == "caixa":
			var s := StandardMaterial3D.new(); s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.albedo_color = Color(.35, .75, 1.0, .42); s.vertex_color_use_as_albedo = true; s.roughness = .05; s.metallic = .3; s.emission_enabled = true; s.emission = Color("#3d6bff"); s.emission_energy_multiplier = .35; s.cull_mode = BaseMaterial3D.CULL_DISABLED; mi.material_override = s
		if model == "moeda":
			var s := StandardMaterial3D.new(); s.vertex_color_use_as_albedo = true; s.vertex_color_is_srgb = true; s.metallic = .35; s.roughness = .25; s.emission_enabled = true; s.emission = Color("#ff9d00"); s.emission_energy_multiplier = .35; mi.material_override = s
		return mm
	box_mm = mk.call("caixa", t.boxes.size(), false); ring_mm = mk.call("caixa_aro", t.boxes.size(), false); coin_mm = mk.call("moeda", t.coins.size(), false)

## Quadro a quadro: giros, moedas, caixas e obstáculos. cam limita o que é atualizado.
func update_view(sim: Sim, time: float, dt: float, cam: Vector3) -> void:
	for s in spin:
		if s[1] is String: var a: float = s[0].get_meta("a") + time * s[2]; s[0].position = Vector3(cos(a) * 11.0, 13.0 + sin(a) * 11.0, 0)
		else: s[0].rotate_object_local(s[1], s[2] * dt)
	var hide := Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -100, 0))
	for i in t.boxes.size():
		var p: Vector3 = t.boxes[i]; if p.distance_squared_to(cam) > 200.0 * 200.0: box_mm.set_instance_transform(i, hide); ring_mm.set_instance_transform(i, hide); continue
		var k := 1.0; var bt := sim.box_t[i] if sim else 0.0
		if bt > .4: k = 0.0
		elif bt > 0.0: k = 1.0 - bt / .4
		if k <= 0.0: box_mm.set_instance_transform(i, hide); ring_mm.set_instance_transform(i, hide); continue
		var b := Basis.from_euler(Vector3(.3, time * 1.6 + i, .2)).scaled(Vector3.ONE * k * 1.12); p.y += sin(time * 2.2 + i) * .12; box_mm.set_instance_transform(i, Transform3D(b, p)); ring_mm.set_instance_transform(i, Transform3D(b, p))
	for i in t.coins.size():
		var p: Vector3 = t.coins[i]
		if p.distance_squared_to(cam) > 130.0 * 130.0 or (sim and sim.coin_t[i] > 0.0): coin_mm.set_instance_transform(i, hide); continue
		coin_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, time * 3.2 + i * .35), p + Vector3.UP * sin(time * 2.6 + i * .5) * .07))
	if sim:
		for i in obst_nodes.size(): obst_nodes[i].visible = sim.obst_t[i] <= 0.0
		for i in mover_nodes.size():
			var m: Dictionary = t.movers[i]; var p := t.mover_pos(m, sim.time); var n: Node3D = mover_nodes[i]; var d := p - n.position; var P := t.main
			if th.mov in ["taxi", "drone", "barrel"]:
				n.position = p + Vector3.UP * (1.3 + sin(time * 3.0) * .15 if th.mov == "drone" else 0.0); n.rotation.y = P.yaw(m.i) - PI * .5 * signf(cos(sim.time * m.w + m.ph))
				if th.mov == "drone": n.rotation.y = time * 2.0
			else: n.position = p + Vector3.UP * 1.2; n.rotation = Vector3(0, P.yaw(m.i), 0); n.rotate_object_local(Vector3.FORWARD, sin(sim.time * m.w + m.ph) * m.amp / 1.2)

# ---------------------------------------------------------------- pistas especiais
static var _rad := {windmill = 5.0, ferris = 13.0}
# árvores altas: o que conta é o tronco, a copa pode passar por cima da pista
var woods := []      # árvores altas da mata: [posição, altura, raio da copa]
const TRUNK := {samauma=3.4, arvore_gig=5.5, encantada=2.8, casa_arv=6.0, araucaria=1.3, acacia=2.0, palm_a=1.3, palm_b=1.2, cerejeira=2.0, cogumelo_g=2.6, oak_a=2.0, pine_a=1.8, pine_snow=1.8, bambu=1.2}
static func radius(n: String) -> float:
	if n.begins_with("f_"): return Forest.radius(n)
	if TRUNK.has(n): return TRUNK[n]
	if not _rad.has(n): var b := Models.mesh(n).get_aabb(); _rad[n] = maxf(maxf(-b.position.x, b.end.x), maxf(-b.position.z, b.end.z))
	return _rad[n]
func blocked(p: Vector3, r: float) -> bool:
	for o in big: if Vector2(o[0].x - p.x, o[0].z - p.z).length() < r + o[1] + .6: return true
	return false
func _clear_cuts(p: Vector3, r: float) -> bool:
	for c in t.cuts:
		var ci: int = c.path.locate_all(p); if absf(c.path.lat(p, ci)) < c.path.wall[ci] + r + 1.0 and c.path.pos[ci].distance_to(p) < 16.0 + r: return false
	return true
## Pista suspensa: laje fina por baixo de todo o traçado.
func _slab() -> void:
	var P := t.main; var m := StandardMaterial3D.new(); m.albedo_color = _c("wall").lerp(_c("ground"), .4); m.roughness = .8; m.cull_mode = BaseMaterial3D.CULL_DISABLED; var s0 := 0
	while s0 < P.n:
		var s1 := mini(P.n, s0 + 60); var v := PackedVector3Array(); var n := PackedVector3Array(); var ix := PackedInt32Array()
		for i in range(s0, s1 + 1):
			var j := P.wrapi_(i); var w := P.wall[j] + .45; var rt := P.right[j]; v.append_array([P.at(j, -w) + Vector3.UP * .1, P.at(j, -w + 1.5) - Vector3.UP * 1.7, P.at(j, 0) - Vector3.UP * 2.6, P.at(j, w - 1.5) - Vector3.UP * 1.7, P.at(j, w) + Vector3.UP * .1]); n.append_array([-rt, (-rt + Vector3.DOWN).normalized(), Vector3.DOWN, (rt + Vector3.DOWN).normalized(), rt])
			if i < s1: var a := (i - s0) * 5; for k in 4: ix.append_array([a + k, a + k + 1, a + k + 5, a + k + 1, a + k + 6, a + k + 5])
		_add(v, n, PackedVector2Array(), PackedVector2Array(), PackedColorArray(), ix, m, false); s0 = s1
var _sky_nodes: Array = []
func horizon_tick(time: float) -> void:
	for x in _sky_nodes: x[0].rotation.y = x[1] + time * x[2]
func _decor_world() -> void:
	var g := RandomNumberGenerator.new(); g.seed = t.info.seed * 13; var P := t.main; var put := {}; var dens: float = [.45, .75, 1.0, 1.2][q]; var air: bool = th.get("solta", false)
	var add_f := func(n: String, p: Vector3, yaw: float, s: float):
		var key := "%s|%d|%d" % [n, floori(p.x / 70.0), floori(p.z / 70.0)]; if not put.has(key): put[key] = []
		put[key].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), p))
	var add := func(n: String, p: Vector3, yaw: float, s: float):
		var cs := 70.0 if n.begins_with("f_") else 130.0; var key := "%s|%d|%d" % [n, floori(p.x / cs), floori(p.z / cs)]
		if not put.has(key): put[key] = []
		put[key].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), p))
		if Forest.has_lod(n):      # de longe entra a versão leve
			key = key.replace(n + "|", n + "_l#|"); if not put.has(key): put[key] = []
			put[key].append(put[key.replace("_l#", "")][-1])
		if n.begins_with("cachoeira") and Forest.covers(th):   # mato agarrado na rocha e no alto da queda
			var k := 1.0 if n == "cachoeira" else 2.9
			for v in Forest.LEDGE: if v[4] <= k: var pv := p + Basis(Vector3.UP, yaw) * (Vector3(v[1], v[2], v[3]) * k * s); add_f.call(v[0], pv, yaw + v[1], s * (1.0 if k < 2.0 else 1.7))
		if n == "casa_arv":        # a casa fica no alto de uma árvore gigante
			key = key.replace("casa_arv|", "f_gigante|"); if not put.has(key): put[key] = []
			put[key].append(Transform3D(Basis(Vector3.UP, yaw), p))
	var face := func(p: Vector3, i: int) -> float: var d: Vector3 = P.pos[i] - p; return atan2(d.x, d.z)
	Models.material("queda").set_shader_parameter("tint", Color(th.get("fall", "#58c8f0"))); Models.material("queda").set_shader_parameter("hot", th.get("hotfall", 0.0))
	# marcos: um por trecho da volta, para o piloto saber onde está
	var nm: int = th.mark.size()
	for k in 9:
		var n: String = th.mark[k % nm]; var s: float = th.get("mark_s", 1.0); var r := radius(n) * s; var i0 := P.wrapi_(int((k + .45) * P.n / 9.0)); var ok := false
		for trial in 14:
			var i := P.wrapi_(i0 + trial * 4); var sd := 1.0 if (k + trial) % 2 else -1.0; var p := P.at(i, sd * (P.wall[i] + r + 4.0 + trial * 2.5))
			if clearance(p.x, p.z) < r + 1.5 or t.on_bridge(i, 10) or t.under_bridge(i, 14) or blocked(p, r): continue
			p.y = (ground_y(p.x, p.z) - .5) if not air else P.pos[i].y + g.randf_range(-6, 4)
			if p.y < water_y and not air: continue
			big.append([p, r]); ok = true
			if n == "windmill": _windmill(p, face.call(p, i) + PI)
			else: add.call(n, p, face.call(p, i), s)
			break
		if not ok: continue
	# rua: fileira de construções
	if th.has("street"):
		for sd in [-1.0, 1.0]:
			var i := 14
			while i < P.n - 24:
				var n: String = th.street[g.randi() % th.street.size()]; var r := radius(n); i += maxi(3, ceili(r * 1.75 / Track.DS))
				if i >= P.n - 20 or g.randf() > th.get("street_n", 1.0) or t.on_bridge(i, 8) or t.under_bridge(i, 10): continue
				var p := P.at(i, sd * (P.wall[i] + r + 2.2)); var mi := P.locate_all(p)
				if clearance(p.x, p.z) < r + .4 or blocked(p, r * .82) or not _clear_cuts(p, r): continue
				if absf(P.lat(p, mi)) < P.wall[mi] + r + .4 and P.pos[mi].distance_to(p) < 30.0 + r: continue
				p.y = minf(ground_y(p.x, p.z), P.at(i, sd * P.wall[i]).y) - .35; big.append([p, r * .82]); add.call(n, p, face.call(p, i), 1.0)
	# na água
	if th.has("sea"):
		for k in int(th.sea[1]):
			for trial in 20:
				var i := P.wrapi_(int((k + g.randf()) * P.n / float(th.sea[1]))); var sd := 1.0 if trial % 2 else -1.0; var p := P.at(i, sd * (P.wall[i] + 34.0 + trial * 9.0))
				if clearance(p.x, p.z) < 26.0 or ground_y(p.x, p.z) > water_y - 2.5: continue
				p.y = water_y + .2; add.call(th.sea[0], p, g.randf() * TAU, 1.5); break
	# beira da pista
	for i in range(0, 0 if th.near.is_empty() else P.n, 4):
		if t.on_bridge(i, 4) or t.under_bridge(i, 4): continue
		for sd in [-1.0, 1.0]:
			if g.randf() > .66 * dens * float(th.get("near_d", 1.0)): continue
			var n: String = th.near[g.randi() % th.near.size()]; var s := g.randf_range(.8, 1.2); var r := minf(radius(n), 4.5) * s; var l: float = sd * (P.wall[i] + 1.0 + r + g.randf() * 3.0); var p := P.at(i, l)
			if not _clear_cuts(p, r) or blocked(p, r * .8): continue
			var mi := P.locate_all(p); if absf(P.lat(p, mi)) < P.wall[mi] + r * .8 + .4 and P.pos[mi].distance_to(p) < 22.0 + r: continue
			if air: p.y += g.randf_range(-2.5, 1.0)
			else: p.y = minf(p.y, lerpf(p.y, ground_y(p.x, p.z), clampf((absf(l) - P.wall[i]) / 7.0, 0, 1))) - .12; if p.y < water_y + .2: continue
			if r > 1.6: big.append([p, r])
			add.call(n, p, face.call(p, i) if n in ["letreiro_a", "letreiro_b", "abobora", "lapide", "donut", "pirulito", "hut", "braco"] else g.randf() * TAU, s)
	# entorno
	for i in range(0, 0 if th.far.is_empty() else P.n, 5):
		for sd in [-1.0, 1.0]:
			for k in 2:
				if g.randf() > (.82 if k == 0 else .6) * dens * float(th.get("far_d", 1.0)): continue
				var n: String = th.far[g.randi() % th.far.size()]; var s: float = g.randf_range(.85, 1.3) * float(th.get("far_s", 1.0)); var r := radius(n) * s; var p := P.at(i, sd * (P.wall[i] + r + (g.randf_range(2.5, 15.0) if k == 0 else g.randf_range(16.0, 84.0))))
				if clearance(p.x, p.z) < r + 1.5 or blocked(p, r * .75) or not _clear_cuts(p, r): continue
				p.y = (ground_y(p.x, p.z) - .35) if not air else P.pos[i].y + g.randf_range(-16, 12)
				if p.y < water_y and not air: continue
				if r > 1.4: big.append([p, r * .8])
				add.call(n, p, face.call(p, i) + g.randf_range(-.3, .3), s)
	if th.has("mata"): Forest.plant(self, g, add, q)
	# arquibancadas na largada
	for sd in [-1.0, 1.0]:
		var i := P.wrapi_(-14 if sd < 0 else 8); var p := P.at(i, sd * (P.wall[i] + 4.5)); p.y = P.at(i, sd * P.wall[i]).y - .4
		if clearance(p.x + P.right[i].x * sd * 6.0, p.z + P.right[i].z * sd * 6.0) > 3.0 and not blocked(p, 6.0): add.call("stand", p, P.yaw(i) - PI * .5 * sd, 1.0)
	# portais sobre a pista
	var gn: int = th.gate[1]
	for k in gn:
		var i := P.wrapi_(int((k + .5) * P.n / float(gn)))
		for trial in 12:
			if t.on_bridge(i, 12) or t.under_bridge(i, 16) or absf(P.curv[i]) > .016 or (i < 14 or i > P.n - 10) or not t.in_cut(P.at(i, P.wall[i]), i, -3.0).is_empty() or not t.in_cut(P.at(i, -P.wall[i]), i, -3.0).is_empty(): i = P.wrapi_(i + 5); continue
			var n: MeshInstance3D
			if th.gate[0].begins_with("f_"): n = MeshInstance3D.new(); n.mesh = Forest.mesh(th.gate[0])
			else: n = Models.node(th.gate[0])
			n.position = P.at(i, 0) - Vector3.UP * .2; n.rotation.y = P.yaw(i); n.scale = Vector3((P.wall[i] + .9) / 10.0, 1, 1); add_child(n); break
	# horizonte e céu
	var c: Vector2 = _g.r.get_center(); var base: float = plain - 1.0 if water_y < -900.0 else water_y - 2.0
	for h in th.get("horizon", []):
		var R: float = maxf(_g.r.size.x, _g.r.size.y) * .5 + float(h[2]); var a0 := g.randf() * TAU; var r := radius(h[0]) * float(h[4])
		for k in int(h[1]):
			var a := a0 + TAU * (k + g.randf_range(-.22, .22)) / float(h[1]); var s: float = float(h[4]) * g.randf_range(.8, 1.2); var n := Models.node(h[0]); var d := R + r * .8 + g.randf() * 30.0; n.position = Vector3(c.x + cos(a) * d, base + float(h[3]), c.y + sin(a) * d); n.rotation.y = atan2(-cos(a), -sin(a)); n.scale = Vector3.ONE * s
			for mi in n.find_children("*", "GeometryInstance3D", true, false) + ([n] if n is GeometryInstance3D else []): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(n); if h[0].begins_with("planeta") or h[0] == "lua_c": _sky_nodes.append([n, n.rotation.y, .012])
	if th.has("aurora"): Models.material("aurora").set_shader_parameter("c1", Color(th.aurora[0])); Models.material("aurora").set_shader_parameter("c2", Color(th.aurora[1]))
	for e in th.events:
		if e.t == "arco" and bow == null: bow = Models.node("p_arcoiris"); bow.visible = false; bow.scale = Vector3.ONE * 11.0; add_child(bow)
	# feixes de luz (fundo do mar e mata alta)
	for k in int(int(th.get("beams", 0)) * dens):
		var i := P.wrapi_(int((k + g.randf()) * P.n / float(th.beams))); var p := P.at(i, g.randf_range(-22, 22)); p.y -= 3.0; add.call("feixe", p, g.randf() * TAU, g.randf_range(.8, 1.3))
	if th.has("roof"): _ceiling(float(th.roof), g, add)
	# placas de curva
	var last := -99
	for i in P.n:
		if absf(P.curv[i]) > .021 and i - last > 40:
			last = i; var sd := -signf(P.curv[i]); var j := P.wrapi_(i + 6)
			for k in 3: var jj := P.wrapi_(j + k * 3); var p := P.at(jj, sd * (P.wall[jj] + 1.0)); if t.in_cut(p, jj, -2.0).is_empty(): add.call("arrow_sign", p, P.yaw(jj) + (PI if sd < 0 else 0.0) + (.35 if sd > 0 else -.35), 1.0)
	_flush(put)
## Teto de caverna: acompanha o terreno, com estalactites fora do caminho da câmera.
func _ceiling(h: float, g: RandomNumberGenerator, add: Callable) -> void:
	var w: int = _g.w; var hh: int = _g.h; var no := FastNoiseLite.new(); no.seed = t.info.seed + 3; no.frequency = .03; var m := StandardMaterial3D.new(); m.albedo_color = _c("ground2").darkened(.25); m.roughness = 1.0; m.cull_mode = BaseMaterial3D.CULL_DISABLED; var step := 24; var top := -INF
	for y in _g.H: top = maxf(top, y)
	var hy := func(x: float, z: float) -> float: return maxf(ground_y(x, z), plain) + h + no.get_noise_2d(x, z) * h * .28
	for bz in range(0, hh - 1, step):
		for bx in range(0, w - 1, step):
			var nx := mini(step, w - 1 - bx) + 1; var nz := mini(step, hh - 1 - bz) + 1; var v := PackedVector3Array(); var n := PackedVector3Array(); var ix := PackedInt32Array()
			for z in nz: for x in nx: var wx: float = _g.r.position.x + (bx + x) * _g.cs; var wz: float = _g.r.position.y + (bz + z) * _g.cs; v.append(Vector3(wx, hy.call(wx, wz), wz)); n.append(Vector3(no.get_noise_2d(wx, wz) * .8, -1, no.get_noise_2d(wz, wx) * .8).normalized())
			for z in nz - 1: for x in nx - 1: var a := z * nx + x; ix.append_array([a, a + nx, a + 1, a + 1, a + nx, a + nx + 1])
			_add(v, n, PackedVector2Array(), PackedVector2Array(), PackedColorArray(), ix, m, false)
	var P := t.main
	for i in range(0, P.n, 6):
		if t.on_bridge(i, 6): continue
		var p := P.at(i, g.randf_range(-1, 1) * (P.wall[i] + 16.0)); var s := g.randf_range(.5, 1.0) * (1.0 if h < 25.0 else 2.4); p.y = hy.call(p.x, p.z) + .6; add.call("estalactite", p, g.randf() * TAU, s)
