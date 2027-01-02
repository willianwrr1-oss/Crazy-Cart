extends Node3D
class_name Life
## Dá vida às pistas especiais: criaturas em lote (um desenho por espécie), partículas do ar, sons e três acontecimentos por mundo.
## Só enfeite: nada aqui toca na simulação nem nos carros.
var view: TrackView
var t: Track
var M: Track.Path
var th: Dictionary
var q := 2
var sets: Array = []             # [{mm, kind, it = [instâncias], o}]
var air: CPUParticles3D
var bursts: Array[CPUParticles3D] = []
var falling: CPUParticles3D
var shake := 0.0
var probe = null
var rng := RandomNumberGenerator.new()
var _ev := {}                    # acontecimento em andamento
var _ek := 0
var _next := 8.0
var _call := 3.0
var _base := {}
var _evn := {}                   # conjunto de cada acontecimento
var _hide := Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -400, 0))
const BIG := {loco=1.6, vagao=1.6, loco_v=1.6, vagao_v=1.6, trem_b=1.25, vagao_b=1.25, asteroide=1.0, ilha_f=1.0, dirigivel=1.25, baleia=1.3, moeda=1.0, trex=1.35, arara=1.8, arara_azul=1.8, tucano=1.9, passaro=2.0, pomba=1.9, gaivota=1.7, garca=1.6, morcego=1.7, borboleta_a=1.9, borboleta_b=1.9, fada=1.6, peixe_a=1.7, peixe_b=1.7, aguia=1.5, pinguim=1.5, caranguejo=1.6, macaco=1.7, esquilo=1.7, coelho=1.5, escaravelho=1.4, carrossel_cavalo=1.0, teleferico=1.3, engrenagem=1.0, engrenagem_b=1.0, gelatina=1.0, rock_lava=1.0, rock_gray=1.0, magma=1.0}
const AIR := {
	folhas=[46, 5.0, .22, .8, -.5, false], petalas=[80, 5.0, .17, 1.0, -.4, false], poeira=[46, 4.0, .10, .8, .05, false], bolhas=[70, 4.0, .17, 1.2, 1.1, false], estrelas=[70, 3.0, .13, .5, 0.0, true], neve=[150, 3.4, .11, 2.4, -1.4, false],
	brasas=[80, 3.0, .12, 2.2, .9, true], vagalumes=[56, 4.0, .17, .8, .1, true], confete=[60, 4.0, .16, 1.4, -.8, false], chuvisco=[150, .7, .05, 20.0, -20.0, false], gotas=[90, 2.0, .09, 2.0, -2.5, false],
}

func build(v: TrackView) -> void:
	view = v; t = v.t; M = t.main; th = v.th; q = v.q; rng.seed = int(t.info.seed) * 31 + 5
	for e in th.get("life", []):
		var o: Dictionary = e[3]; var n := maxi(1, roundi(int(e[2]) * [.5, .75, 1.0, 1.15][q])) if int(e[2]) > 1 else 1
		if e[1] in ["trilho", "cabo", "carrossel", "fila"]: n = int(e[2])
		elif e[1] == "cardume": n *= 3
		elif e[1] in ["voa", "anda", "fica", "salta", "flutua", "pula", "atravessa"] and n > 2: n = int(n * 2.1)
		var s := _batch(e[0], n, o); s.kind = e[1]; _spread(s)
	for i in 3:
		var ev: Dictionary = th.events[i]
		if ev.has("m") and ev.t in ["bando", "salto", "manada", "meteoro"]:
			var n: int = ev.get("c", 1) if ev.t != "salto" else ev.get("c2", 1); _evn[i] = _batch(ev.m, n, {s = ev.get("s2", 1.0), alpha = ev.m == "fantasma" or ev.m.begins_with("agua")})
			if ev.has("pull"): _evn[i].pull = _batch(ev.pull, n, {})
	for i in 3: var b := Fx.emitter({n = 46, life = 1.5, size = 1.6, v = 10.0, spread = 24.0, g = -9.0, tex = Fx.puff(), grow = 2.0}); b.emitting = false; add_child(b); bursts.append(b)
	falling = CPUParticles3D.new(); falling.amount = 40; falling.lifetime = 2.6; falling.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; falling.emission_box_extents = Vector3(26, 3, 26); falling.gravity = Vector3(0, -7, 0); falling.initial_velocity_min = 2; falling.initial_velocity_max = 5; falling.direction = Vector3(.3, -1, 0); falling.angular_velocity_min = -160; falling.angular_velocity_max = 160; falling.angle_max = 360; falling.particle_flag_rotate_y = true; falling.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; falling.emitting = false; add_child(falling)
	for ev in th.events:
		if ev.t == "chuva":
			if ev.has("m"): falling.mesh = Models.mesh(ev.m); var k: float = ev.get("sz", .32 if ev.m == "donut" else (1.1 if ev.m == "grass" else .7)); falling.scale_amount_min = k * .6; falling.scale_amount_max = k
			else:
				var qm := QuadMesh.new(); qm.size = Vector2.ONE * .3; qm.material = Fx.mat(ev.get("glow", false), Fx.soft()); falling.mesh = qm; falling.amount = 130; falling.color = Color(ev.c); falling.gravity = Vector3(1, -2.4, 0)
	if th.has("air") and Store.opt("fx"):
		var a: Array = AIR[th.air]; var c := Color(th.air_c); air = Fx.emitter({n = int(a[0] * [.5, .7, 1.0, 1.0][q]), life = a[1], size = a[2], c = c, c2 = Color(c.r, c.g, c.b, .0) if a[5] else Color(c.r, c.g, c.b, .55), v = a[3], spread = 60.0 if a[4] > -5.0 else 4.0, g = a[4], dir = Vector3(.5, signf(a[4]) * .6, .2) if a[4] > -5.0 else Vector3(.06, -1, 0), add = a[5], box = Vector3(24, 7, 24)})
		air.preprocess = a[1]; add_child(air); air.emitting = true
	_base = {fogd = view.env.fog_density, fogc = view.env.fog_light_color, sun = view.sun.light_energy, sunc = view.sun.light_color, amb = view.env.ambient_light_energy, glow = view.env.glow_intensity}

func _batch(model: String, n: int, o: Dictionary) -> Dictionary:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = Models.mesh(model); mm.instance_count = n; var mi := MultiMeshInstance3D.new(); mi.multimesh = mm
	var mv: Array = Worlds.MOVE.get(model, [0, 0.0, 0.0, 1.0]).duplicate()
	if o.has("mode"): mv = [o.mode, o.get("amp", 1.0), o.get("speed", 3.0), 1.0]
	if o.get("alpha", false) or model != "moeda": mi.material_override = Models.alive(mv, o.get("alpha", model == "fantasma"))
	mi.custom_aabb = AABB(Vector3(-3000, -500, -3000), Vector3(6000, 1400, 6000)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if q >= 2 and mv[0] in [3, 5] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi); var bb := mm.mesh.get_aabb()
	for i in n: mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf_range(.3, .5), o.get("glow", 0.0), 0)); mm.set_instance_transform(i, _hide)
	return {mm = mm, n = n, o = o, s = float(o.get("s", 1.0)) * BIG.get(model, 1.25), it = [], kind = "", r = maxf(bb.size.x, bb.size.z) * .5 * float(o.get("s", 1.0)) * BIG.get(model, 1.25), m = model, lo = bb.position.y}

## Ponto fora da pista com folga, perto do traçado. Devolve INF quando não acha.
func _spot(r: float, near := 4.0, far := 34.0, k := -1.0) -> Vector3:
	for trial in 22:
		var i := M.wrapi_(int((k if k >= 0.0 else rng.randf()) * M.n) + trial * 3); var sd := 1.0 if rng.randf() < .5 else -1.0; var p := M.at(i, sd * (M.wall[i] + r + near + rng.randf() * (far - near)))
		if view.clearance(p.x, p.z) < r + 1.5 or t.on_bridge(i, 6) or t.under_bridge(i, 10): continue
		p.y = view.ground_y(p.x, p.z)
		if p.y < view.water_y + .5: continue
		if view.blocked(p, r): continue
		return p
	return Vector3.INF
func _spread(s: Dictionary) -> void:
	var o: Dictionary = s.o; var n: int = s.n
	match s.kind:
		"trilho": s.side = -1.0 if t.clockwise else 1.0; s.lane = float(o.get("lane", 7.5)) + s.r * .3
		"trafego":
			for i in n: s.it.append({i = float(i) / n * M.n, l = rng.randf_range(-7, 7), h = float(o.h) + rng.randf_range(-3, 4)})
		"cabo":
			var c: Vector2 = view._g.r.get_center(); var a := rng.randf() * TAU; var R: float = minf(view._g.r.size.x, view._g.r.size.y) * .5; var top := -INF
			s.a = Vector3(c.x + cos(a) * R, 0, c.y + sin(a) * R); s.b = Vector3(c.x - cos(a) * R, 0, c.y - sin(a) * R)
			for i in 21: var p: Vector3 = s.a.lerp(s.b, i / 20.0); top = maxf(top, view.ground_y(p.x, p.z))
			s.a.y = top + float(o.h); s.b.y = top + float(o.h) * .8; var cy := CylinderMesh.new(); cy.top_radius = .07; cy.bottom_radius = .07; cy.radial_segments = 5; cy.height = s.a.distance_to(s.b); var mi := MeshInstance3D.new(); mi.mesh = cy; mi.material_override = Models.material("vc"); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
			var up: Vector3 = (s.b - s.a).normalized(); var side := up.cross(Vector3.UP).normalized(); mi.transform = Transform3D(Basis(side, up, side.cross(up)), (s.a + s.b) * .5 + Vector3.UP * 1.8 * s.s)
		"cruza":
			var c: Vector2 = view._g.r.get_center(); var R: float = maxf(view._g.r.size.x, view._g.r.size.y) * .5 + 60.0
			for i in n: var a := rng.randf() * TAU; var side := rng.randf_range(-.6, .6) * R; var d := Vector3(cos(a), 0, sin(a)); s.it.append({c = Vector3(c.x, 0, c.y) + Vector3(-d.z, 0, d.x) * side, d = d, R = R, ph = rng.randf(), h = _top() + float(o.h) * rng.randf_range(.8, 1.3), v = float(o.v)})
		"carrossel":
			var p := _spot(float(o.r) + 2.0, 5.0, 26.0); s.c = p
		"fila":
			s.it = []; var gap := float(o.get("gap", 4.6)); var R := 0.0
			for trial in 14:
				R = maxf(7.0, gap * n / TAU * .62) * (1.0 - trial * .04); s.c = _spot(R + 1.0, 4.0, 46.0)
				if s.c != Vector3.INF: break
			s.R = R; s.gap = gap
		_:
			for i in n:
				var it := {ph = rng.randf() * TAU, dir = 1.0 if rng.randf() < .5 else -1.0}; var k := (i + rng.randf_range(.15, .85)) / n
				# voam e nadam em grupo: o grupo divide o centro, cada um com sua altura e seu raio
				var grp := 7 if s.kind == "cardume" else (3 if s.kind == "voa" and n > 7 else 1)
				if grp > 1 and i % grp > 0:
					var a0: Dictionary = s.it[i - i % grp]; it = a0.duplicate(); it.ph = a0.ph + (i % grp) * .17 * a0.dir; it.R = a0.R * rng.randf_range(.9, 1.1); it.h = a0.h + rng.randf_range(-1.3, 1.3) * (1.0 + s.r * .4); s.it.append(it); continue
				match s.kind:
					"voa", "cardume":
						var j := M.wrapi_(int(k * M.n)); var R: float = float(o.get("r", 15.0)) * rng.randf_range(.75, 1.3); it.c = M.at(j, rng.randf_range(-26, 26)); it.R = R; it.h = float(o.h) * rng.randf_range(.8, 1.35); it.v = float(o.get("v", 8.0 if s.kind == "voa" else 4.0)) * rng.randf_range(.85, 1.2)
						it.c.y = maxf(it.c.y, view.ground_y(it.c.x, it.c.z)); if s.r > 3.0 or o.h < 6.0: it.c = M.at(j, (M.wall[j] + R * (.9 if s.r > 3.0 else 1.05) + 2.0) * it.dir); it.c.y = maxf(M.pos[j].y, view.ground_y(it.c.x, it.c.z))
					"anda":
						var R: float = o.get("r", 8.0); var p := _spot(R * .8 + s.r, .5, 14.0, k)
						if p == Vector3.INF: p = _spot(R * .5 + s.r, 1.0, 50.0); R *= .5
						it.c = p; it.R = R; it.v = float(o.v) * rng.randf_range(.8, 1.2)
					"fica", "gira":
						it.c = _spot(s.r, 1.2, 9.0, k)
						if it.c != Vector3.INF: var j := M.locate_all(it.c); var d: Vector3 = M.pos[j] - it.c; it.yaw = atan2(-d.x, -d.z)
					"salta":
						var j := M.wrapi_(int(k * M.n)); var sd: float = it.dir; var a := M.at(j, sd * (M.wall[j] + 4.5)); var b := M.at(M.wrapi_(j + 4), sd * (M.wall[j] + 7.0)); a.y = view.ground_y(a.x, a.z) + float(o.h) * .8; b.y = view.ground_y(b.x, b.z) + float(o.h); it.a = a; it.b = b
						it.ok = view.clearance(a.x, a.z) > 2.0 and view.clearance(b.x, b.z) > 2.0 and not t.on_bridge(j, 8) and not t.under_bridge(j, 8)
					"pula":
						var p := Vector3.INF
						for trial in 24:
							var j := M.wrapi_(int(k * M.n) + trial * 5); var sd := it.dir as float * (1.0 if trial % 2 else -1.0); var w := M.at(j, sd * (M.wall[j] + rng.randf_range(14, 60)))
							if view.clearance(w.x, w.z) > 8.0 and view.ground_y(w.x, w.z) < view.water_y - 1.2: p = w; p.y = view.water_y; break
						it.c = p; it.yaw = rng.randf() * TAU
					"flutua":
						var j := M.wrapi_(int(k * M.n)); it.c = M.at(j, it.dir * (M.wall[j] + 2.5 + s.r + rng.randf() * 26.0)); it.h = float(o.h) * rng.randf_range(.6, 1.5)
						if view.clearance(it.c.x, it.c.z) < s.r + 1.5: it.h = maxf(it.h, 11.0 + s.r)
						it.c.y = maxf(it.c.y, view.ground_y(it.c.x, it.c.z) if not th.get("solta", false) else -INF)
					"atravessa": it.j = M.wrapi_(int(k * M.n)); it.v = rng.randf_range(.10, .17)
				s.it.append(it)
	sets.append(s)
func _top() -> float:
	var y := -INF
	for i in range(0, M.n, 12): y = maxf(y, M.pos[i].y)
	return y
static func look(d: Vector3) -> Basis:
	if d.length_squared() < 1e-6: return Basis()
	d = d.normalized(); var x := d.cross(Vector3.UP)
	if x.length_squared() < 1e-4: x = Vector3.RIGHT
	x = x.normalized(); return Basis(x, x.cross(d), -d)

func update(time: float, dt: float, cam: Vector3, me: Kart) -> void:
	shake = 0.0
	if air: air.global_position = cam + Vector3.UP * 2.0 + (me.fwd() * 14.0 if me else Vector3.ZERO)
	for s in sets: _move(s, time, cam)
	if th.get("aurora") != null or th.has("horizon"): view.horizon_tick(time)
	_events(time, dt, cam, me); _sounds(dt)
func _away(p: Vector3, cam: Vector3, r: float) -> bool: return p.distance_squared_to(cam) > pow([170.0, 230.0, 300.0, 420.0][q] + r * 14.0, 2)
func _move(s: Dictionary, time: float, cam: Vector3) -> void:
	var mm: MultiMesh = s.mm; var o: Dictionary = s.o; var sc: float = s.s
	match s.kind:
		"trilho":
			var v: float = o.v; var gap := 4.3 * sc if s.m.begins_with("vag") and not s.m == "vagonete" else 4.2 * sc
			if s.m == "vagao_b": gap = 6.4 * sc
			for i in s.n:
				var d: float = fposmod(time * v - float(o.get("off", 0.0)) * sc - i * gap, t.length); var fi := d / Track.DS; var j := M.wrapi_(int(fi)); var side: float = s.side; var l: float = side * (M.wall[j] + s.lane); var p := M.at(j, l).lerp(M.at(M.wrapi_(j + 1), side * (M.wall[M.wrapi_(j + 1)] + s.lane)), fi - int(fi))
				if _away(p, cam, s.r) or t.on_bridge(j, 10) or t.under_bridge(j, 14) or view.clearance(p.x, p.z) < 3.6: mm.set_instance_transform(i, _hide); continue
				p.y = view.ground_y(p.x, p.z) + .12; var p2 := M.at(M.wrapi_(j + 2), side * (M.wall[M.wrapi_(j + 2)] + s.lane)); p2.y = view.ground_y(p2.x, p2.z) + .12; mm.set_instance_transform(i, Transform3D(look(p2 - p).scaled(Vector3.ONE * sc), p))
		"trafego":
			for i in s.n:
				var it: Dictionary = s.it[i]; var fi := fposmod(it.i + time * float(o.v) / Track.DS, M.n); var j := int(fi); var p = M.at(j, it.l).lerp(M.at(M.wrapi_(j + 1), it.l), fi - j) + Vector3.UP * it.h; var d := M.tan[j] * signf(o.v)
				mm.set_instance_transform(i, _hide if _away(p, cam, 6.0) else Transform3D(look(d).scaled(Vector3.ONE * sc), p))
		"cabo":
			for i in s.n: var u := fposmod(float(i) / s.n + time * float(o.v) / s.a.distance_to(s.b), 1.0); mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, sin(time + i) * .1).scaled(Vector3.ONE * sc), s.a.lerp(s.b, u)))
		"cruza":
			for i in s.n: var it: Dictionary = s.it[i]; var u := fposmod(it.ph + time * it.v / (it.R * 2.4), 1.0); var p: Vector3 = it.c + it.d * (u - .5) * 2.4 * it.R; p.y = it.h + sin(time * .5 + i) * 1.5; mm.set_instance_transform(i, Transform3D(look(it.d).scaled(Vector3.ONE * sc * smoothstep(0.0, .05, minf(u, 1.0 - u))), p))
		"carrossel":
			if s.c == Vector3.INF: return
			for i in s.n: var a: float = TAU * i / s.n + time * .5; var p: Vector3 = s.c + Vector3(cos(a), 0, sin(a)) * float(o.r); p.y += 1.0 + sin(time * 2.0 + i * 1.57) * .7; mm.set_instance_transform(i, Transform3D(look(Vector3(-sin(a), 0, cos(a))).scaled(Vector3.ONE * 1.4), p))
		"fila":
			if s.c == Vector3.INF: return
			var L: float = TAU * s.R; var per: float = minf(s.gap / L, 1.0 / s.n)
			for i in s.n: var a: float = TAU * fposmod(time * float(o.v) / L - i * per, 1.0); var p: Vector3 = s.c + Vector3(cos(a), 0, sin(a)) * s.R; p.y = view.ground_y(p.x, p.z) - s.lo * sc; mm.set_instance_transform(i, _hide if _away(p, cam, s.r) else Transform3D(look(Vector3(-sin(a), 0, cos(a))).scaled(Vector3.ONE * sc), p))
		_:
			var big: float = s.get("big", 0.0)
			for i in s.n:
				var it: Dictionary = s.it[i]; var p := Vector3.ZERO; var b := Basis(); var k := 1.0
				if it.get("c", Vector3.ZERO) == Vector3.INF or it.get("ok", true) == false: continue
				if it.has("c") and _away(it.c, cam, s.r + it.get("R", 0.0) * .2):
					if not it.get("off", false): it.off = true; mm.set_instance_transform(i, _hide)
					continue
				it.off = false
				match s.kind:
					"voa", "cardume":
						var a: float = it.ph + it.dir * time * it.v / it.R; var ca := cos(a); var sa := sin(a); p = it.c + Vector3(ca * it.R, it.h + sin(a * 2.0 + it.ph) * it.h * .12, sa * it.R * .8); var d = Vector3(-sa, cos(a * 2.0 + it.ph) * .18 * it.dir, ca * .8) * it.dir
						if s.kind == "cardume": p += Vector3(sin(time * 1.7 + i) * .8, cos(time * 1.3 + i * 2) * .6, 0)
						b = look(d); if s.r > .6: b = b.rotated(b.z.normalized(), -.28 * it.dir)
					"anda":
						var w: float = it.v / it.R; var a: float = it.ph + it.dir * (time * w + sin(time * w * .7 + it.ph) * .5); p = it.c + Vector3(cos(a) * it.R, 0, sin(a * 1.0) * it.R * .7); p.y = view.ground_y(p.x, p.z) - s.lo * sc; var d = Vector3(-sin(a), 0, cos(a) * .7) * it.dir
						if o.get("side", false): d = d.rotated(Vector3.UP, PI * .5)
						b = look(d); k = 1.0 + big * .25; p.y += big * .6
					"fica": p = it.c; p.y -= s.lo * sc; b = Basis(Vector3.UP, it.yaw + (sin(time * .8 + it.ph) * .9 if o.get("turn", false) else 0.0)); k = 1.0 + big * .25
					"gira": p = it.c + Vector3.UP * s.r * .75; b = Basis(Vector3.UP, it.yaw) * Basis(Vector3.BACK, time * float(o.v) * it.dir)
					"salta":
						var u := fposmod(time * .42 + it.ph, 2.0); var g := u < 1.0; var f := clampf((u if g else u - 1.0) * 2.4, 0.0, 1.0); var A: Vector3 = it.a if g else it.b; var B: Vector3 = it.b if g else it.a; p = A.lerp(B, f) + Vector3.UP * sin(f * PI) * 2.0; b = look(Vector3(B.x - A.x, 0, B.z - A.z))
					"pula":
						var u := fposmod(time * .24 + it.ph, 1.0) * 3.2
						if u < 1.0: var d := Vector3(sin(it.yaw), 0, cos(it.yaw)); p = it.c + d * (u - .5) * 11.0 + Vector3.UP * (sin(u * PI) * float(o.h) - .6); b = look(d * 11.0 + Vector3.UP * cos(u * PI) * PI * float(o.h))
						else: k = 0.0
					"flutua": p = it.c + Vector3.UP * (it.h + sin(time * .8 + it.ph) * (.5 + s.r * .15)); b = Basis(Vector3.UP, it.ph + time * .25 * it.dir); if s.m == "asteroide": b = b * Basis(Vector3.RIGHT, time * .2)
					"atravessa":
						var u := sin(time * it.v * TAU * .5 + it.ph); var j: int = it.j; var l: float = u * (M.wall[j] + 16.0); p = M.at(j, clampf(l, -M.wall[j], M.wall[j])) + M.right[j] * (l - clampf(l, -M.wall[j], M.wall[j])) + Vector3.UP * (1.3 + sin(time * 2.0 + it.ph) * .4); b = look(M.right[j] * signf(cos(time * it.v * TAU * .5 + it.ph))); k = 0.0 if _away(p, cam, 2.0) else 1.25
				mm.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * maxf(k * sc, .0001)), p) if k > 0.0 else _hide)

# ---------------------------------------------------------------- acontecimentos
func force(k: int) -> void: _ek = k; _next = -99.0
func _events(time: float, dt: float, cam: Vector3, me: Kart) -> void:
	if me == null: return
	if _ev.is_empty():
		if _clock < _next: return
		var k := _ek % 3; _ek += 1; var e: Dictionary = th.events[k]; var vv := maxf(me.speed(), 30.0)
		# o auge acontece logo à frente do jogador, seja qual for a velocidade dele
		var ahead: float = {bando = vv * 2.8 + 30.0, salto = vv * float(e.get("d", 4.0)) * .5 + 34.0 + float(e.get("s2", 1.0)) * 3.0, meteoro = vv * 2.0 + 55.0, manada = 24.0}.get(e.t, 34.0 + vv * 1.5); var j := M.wrapi_((me.idx if me.pid == 0 else M.locate_all(me.pos)) + int(ahead / Track.DS))
		_ev = {e = e, k = k, t = 0.0, j = j, side = 1.0 if rng.randf() < .5 else -1.0, n = 0}; _start(e, j, cam)
		return
	_ev.t += dt; var e: Dictionary = _ev.e; var u: float = _ev.t; var over := false
	match e.t:
		"bando": over = _flock(e, u, time)
		"salto": over = _leap(e, u)
		"manada": over = _herd(e, u, dt, me)
		"meteoro":
			over = _meteors(e, u); if e.get("shake", false): shake = .35 * sin(minf(u / 3.0, 1.0) * PI)
		"estouro":
			if _ev.n < 5 and u > _ev.n * .75: _blow(e, cam, me); _ev.n += 1
			over = u > 5.5; if e.get("shake", false) or e.get("far", false): shake = .3 * exp(-u)
		"tempo":
			var f := smoothstep(0.0, 1.6, u) * (1.0 - smoothstep(6.0, 9.0, u)); view.env.fog_density = _base.fogd * lerpf(1.0, e.fog, f); view.env.fog_light_color = _base.fogc.lerp(Color(e.c), f * .8); view.sun.light_energy = _base.sun * lerpf(1.0, e.e, f); view.env.ambient_light_energy = _base.amb * lerpf(1.0, sqrt(e.e), f); view.env.glow_intensity = _base.glow * lerpf(1.0, maxf(1.0, e.e * .7), f)
			if e.e > 1.2: view.sun.light_color = _base.sunc.lerp(Color(e.c), f * .7)
			if air: air.speed_scale = 1.0 + f * (2.6 if e.fog > 3.0 else .6)
			over = u > 9.2
		"luz":
			var f := 0.0
			if e.get("dark", false): f = (-.8 if int(u * 9.0) % 3 != 1 else .25) * (1.0 - smoothstep(2.4, 3.2, u))
			elif e.get("pulse", false): f = maxf(0.0, sin(u * PI * 1.25)) * .9 * (1.0 - smoothstep(5.0, 6.0, u)); view.env.fog_light_color = _base.fogc.lerp(Color(e.c), f * .7); view.sun.light_color = _base.sunc.lerp(Color(e.c), f)
			else: f = 2.2 * maxf(exp(-pow((u - .1) * 14.0, 2)), maxf(.7 * exp(-pow((u - .32) * 16.0, 2)), exp(-pow((u - 2.2) * 12.0, 2))))
			view.env.ambient_light_energy = _base.amb * (1.0 + f); view.sun.light_energy = _base.sun * (1.0 + f); view.env.glow_intensity = _base.glow * (1.0 + maxf(f, -.7)); over = u > 6.2
			if not e.has("dark") and not e.has("pulse") and u > 2.2 and _ev.n == 0: _ev.n = 1; Audio.play(e.s, .5, .85)
		"fogos":
			if _ev.n < 8 and u > _ev.n * .55: _firework(e, me); _ev.n += 1
			over = u > 6.0
		"gigante":
			var f := sin(clampf(u / 2.2, 0.0, 1.0) * PI); shake = f * .25
			for s in sets: if s.m == e.m: s.big = f
			over = u > 2.4
		"chuva":
			falling.global_position = cam + me.fwd() * 20.0 + Vector3.UP * 13.0; falling.emitting = u < 6.0; over = u > 9.0
		"arco":
			if view.bow: var f := smoothstep(0.0, 2.0, u) * (1.0 - smoothstep(7.5, 9.5, u)); view.bow.visible = f > .01; view.bow.scale = Vector3(1, maxf(.01, f), 1) * 11.0
			over = u > 9.6
	if over: _finish()
func _start(e: Dictionary, j: int, cam: Vector3) -> void:
	if e.has("s"): Audio.play(e.s, .8)
	if e.t == "arco" and view.bow: var f := M.tan[j]; view.bow.position = M.pos[j] + f * 300.0 - Vector3.UP * 8.0; view.bow.rotation.y = atan2(-f.x, -f.z)
	if _evn.has(_ev.k):
		var s: Dictionary = _evn[_ev.k]; s.it = []
		for i in s.n: s.it.append({a = rng.randf_range(-1, 1), b = rng.randf_range(-1, 1), c = rng.randf()})
func _finish() -> void:
	var s: Dictionary = _evn.get(_ev.k, {})
	if not s.is_empty(): for w in [s, s.get("pull", {})]: if not w.is_empty(): for i in w.n: w.mm.set_instance_transform(i, _hide)
	for x in sets: x.big = 0.0
	view.env.fog_density = _base.fogd; view.env.fog_light_color = _base.fogc; view.sun.light_energy = _base.sun; view.sun.light_color = _base.sunc; view.env.ambient_light_energy = _base.amb; view.env.glow_intensity = _base.glow
	if air: air.speed_scale = 1.0
	falling.emitting = false
	if view.bow: view.bow.visible = false
	_next = _clock + 7.0; _ev = {}
var _clock := 0.0
func _put(s: Dictionary, i: int, x: Transform3D) -> void:
	s.mm.set_instance_transform(i, x)
	if probe is Dictionary: probe[i] = x     # usado só pela conferência automática
func _flock(e: Dictionary, u: float, time: float) -> bool:
	var s: Dictionary = _evn[_ev.k]; var j: int = _ev.j; var rt: Vector3 = M.right[j] * float(_ev.side); var gap: float = e.get("gap", 4.0 + s.r * 1.3); var T := 6.5
	for i in s.n:
		var it: Dictionary = s.it[i]; var lane = ((i % 5) - 2) * gap * .8 + it.a * 1.5; var back = (i / 5) * gap * 1.1 + absf((i % 5) - 2) * gap * .5; var x = -100.0 - back + (u / T) * (230.0 + s.n * gap * .25); var p = M.pos[j] + rt * x + M.tan[j] * (lane + 10.0); p.y = maxf(M.pos[j].y, view.ground_y(p.x, p.z) if absf(x) > 12.0 else -INF) + float(e.get("h", 10.0)) + 1.5 + s.r * .3 + it.b * 1.3 + sin(time * 2.0 + i) * .5
		_put(s, i, Transform3D(look(rt + Vector3(0, cos(time * 2.0 + i) * .06, 0)).scaled(Vector3.ONE * s.s * 1.25), p))
	return u > T
func _leap(e: Dictionary, u: float) -> bool:
	var s: Dictionary = _evn[_ev.k]; var j: int = _ev.j; var rt: Vector3 = M.right[j] * float(_ev.side); var D: float = e.d; var W = 46.0 + s.r * 3.0; var H: float = float(e.h) + s.r * .25; var base := M.pos[j].y; var done := true
	for i in s.n:
		var it: Dictionary = s.it[i]; var f = (u - i * .22) / D
		if f < 0.0 or f > 1.0: _put(s, i, _hide); done = done and f > 1.0; continue
		done = false; var x := lerpf(-W, W, f); var y := H * (1.0 - pow(absf(f * 2.0 - 1.0), 2.2)) - 3.0 * pow(absf(f * 2.0 - 1.0), 6.0); var p = M.pos[j] + rt * x + M.tan[j] * ((i - s.n * .5) * s.r * 1.9); p.y = base + y
		var dy := -H * 2.2 * 2.0 * signf(f * 2.0 - 1.0) * pow(absf(f * 2.0 - 1.0), 1.2); var b := look(rt * W * 2.0 + Vector3.UP * dy * .8) if s.m != "fantasma" and not s.m.begins_with("agua") else look(rt); _put(s, i, Transform3D(b.scaled(Vector3.ONE * s.s), p))
		if i == 0 and e.get("fire", false) and f > .3 and f < .75: var q2 := bursts[0]; q2.global_position = p + rt * 7.0 + Vector3.UP * 1.5; _paint(q2, Color(e.c), 12.0, 1.3, rt + Vector3.DOWN * .15); q2.one_shot = false; q2.explosiveness = 0.0; q2.emitting = true
		elif i == 0 and e.get("fire", false): bursts[0].emitting = false
	if not e.get("fire", false):
		if _ev.n == 0: _ev.n = 1; _splash(M.pos[j] - rt * (W - 4.0), Color(e.c), s.r)
		if _ev.n == 1 and u > D * .94: _ev.n = 2; _splash(M.pos[j] + rt * (W - 4.0), Color(e.c), s.r)
	return done and u > D
func _herd(e: Dictionary, u: float, dt: float, me: Kart) -> bool:
	# a manada acompanha o jogador pela lateral: nasce à frente e vai sendo alcançada aos poucos
	var s: Dictionary = _evn[_ev.k]; var sd: float = _ev.side; var T := 8.0; var md := (me.idx if me.pid == 0 else M.locate_all(me.pos)) * Track.DS; var L := M.n * Track.DS
	if not _ev.has("d"): _ev.d = md + 46.0
	_ev.d += clampf(me.speed() + (lerpf(46.0, 20.0, u / T) - wrapf(_ev.d - md, -L * .5, L * .5)) * .7, 7.0, 62.0) * dt
	if e.get("shake", false): shake = .12
	for i in s.n:
		var it: Dictionary = s.it[i]; var d: float = _ev.d - (i / 2) * (s.r * 1.7 + 1.6) + it.a; var j := M.wrapi_(int(floorf(d / Track.DS))); var l: float = sd * (M.wall[j] + 3.2 + s.r + (i % 2) * (s.r * 1.3 + 1.2) + it.b * .5); var p := M.at(j, l); p += M.tan[j] * (d - floorf(d / Track.DS) * Track.DS); var bad: bool = view.clearance(p.x, p.z) < 1.6 or t.on_bridge(j, 8) or t.under_bridge(j, 12) or view.ground_y(p.x, p.z) < view.water_y
		p.y = view.ground_y(p.x, p.z) - s.lo * s.s if not th.get("solta", false) else p.y; var k := smoothstep(0.0, .5, u) * (1.0 - smoothstep(T - .6, T, u)); var x := _hide if bad or k < .01 else Transform3D(look(M.tan[j]).scaled(Vector3.ONE * s.s * k), p); _put(s, i, x)
		if s.has("pull"): s.pull.mm.set_instance_transform(i, _hide if bad or k < .01 else Transform3D(look(M.tan[j]).scaled(Vector3.ONE * k * 1.2), p + M.tan[j] * 4.4))
	return u > T
func _meteors(e: Dictionary, u: float) -> bool:
	var s: Dictionary = _evn[_ev.k]; var j: int = _ev.j; var T := 1.7; var end := true; var roof: float = th.get("roof", 0.0)
	for i in s.n:
		var it: Dictionary = s.it[i]; var f = (u - it.c * 4.0) / T
		if f < 0.0 or f > 1.0: _put(s, i, _hide); end = end and f > 1.0; continue
		end = false; var sd := 1.0 if it.a > 0.0 else -1.0; var jj := M.wrapi_(j + int(it.b * 30.0) + i * 3); var to := M.at(jj, sd * (M.wall[jj] + 13.0 + absf(it.a) * 44.0))
		if view.clearance(to.x, to.z) < 7.0: _put(s, i, _hide); continue
		to.y = view.ground_y(to.x, to.z) if not th.get("solta", false) else to.y - 40.0; var from := to + (Vector3(sd * 26.0, 78.0, -18.0) if roof <= 0.0 else Vector3(0, roof, 0)); _put(s, i, Transform3D(Basis.from_euler(Vector3(u * 4.0 + i, u * 3.0, 0)).scaled(Vector3.ONE * s.s * (1.0 + absf(it.b) * .6)), from.lerp(to, f * f if roof > 0.0 else f)))
		if f > .93 and _ev.n < 12 and not it.get("hit", false): it.hit = true; _ev.n += 1; var b := bursts[_ev.n % 3]; b.global_position = to; _paint(b, Color(e.get("c_", th.get("fall", th.air_c))), 9.0, 1.0, Vector3.UP); b.one_shot = true; b.explosiveness = .9; b.restart()
	return end and u > 4.0
func _paint(b: CPUParticles3D, c: Color, v: float, sc: float, dir: Vector3, spread := 24.0) -> void:
	var g := b.color_ramp; g.set_color(0, c); g.set_color(1, Color(c.r, c.g, c.b, 0)); b.initial_velocity_min = v * .5; b.initial_velocity_max = v; b.scale_amount_min = sc * .7; b.scale_amount_max = sc * 1.3; b.direction = dir; b.spread = spread
func _splash(p: Vector3, c: Color, r: float) -> void:
	var b := bursts[_ev.n % 3]; b.global_position = p; _paint(b, c, 9.0 + r * 1.6, .9 + r * .25, Vector3.UP, 34.0); b.one_shot = true; b.explosiveness = .9; b.restart(); Audio.play("c_onda" if th.get("deep", false) or view.water_y > -900.0 else "pouso", .35)
func _blow(e: Dictionary, cam: Vector3, me: Kart) -> void:
	var b := bursts[_ev.n % 3]; var far: bool = e.get("far", false) or e.get("wide", false); var j := M.wrapi_(me.idx + int((30.0 + me.speed() * .9 + (75.0 if far else 0.0)) / Track.DS) + _ev.n * 4); var sd: float = _ev.side * (1.0 if _ev.n % 2 == 0 else -1.0); var p := M.at(j, sd * (M.wall[j] + (12.0 if not far else 48.0)))
	if view.clearance(p.x, p.z) < 6.0: p = M.at(j, -sd * (M.wall[j] + (12.0 if not far else 48.0)))
	if view.clearance(p.x, p.z) < 5.0: return
	p.y = maxf(view.ground_y(p.x, p.z), view.water_y) if not th.get("solta", false) else p.y; var up: float = e.up; b.global_position = p; b.lifetime = 1.8 if far else 1.3; b.gravity = Vector3(0, -up * .75, 0); _paint(b, Color(e.c), up, 2.6 if far else 1.3, Vector3.UP, 60.0 if e.get("wide", false) else 13.0); b.one_shot = true; b.explosiveness = .55; b.restart()
	if _ev.n > 0 and e.has("s"): Audio.play(e.s, .4, rng.randf_range(.85, 1.15))
func _firework(e: Dictionary, me: Kart) -> void:
	var b := bursts[_ev.n % 3]; var j := M.wrapi_(me.idx + int((60.0 + me.speed() * .7) / Track.DS)); b.global_position = M.pos[j] + M.right[j] * rng.randf_range(-32, 32) + Vector3.UP * rng.randf_range(20, 32); b.gravity = Vector3(0, -6, 0); b.lifetime = 1.4
	_paint(b, Color(e.c) if e.has("c") else Color.from_hsv(rng.randf(), .75, 1.0), 17.0, .55, Vector3.UP, 180.0); b.one_shot = true; b.explosiveness = 1.0; b.restart(); Audio.play("explosao", .22, rng.randf_range(1.3, 1.7))
func _sounds(dt: float) -> void:
	_clock += dt; Audio.loop(th.bed, .42); _call -= dt
	if _call <= 0.0: _call = rng.randf_range(3.5, 8.0); Audio.play(th.calls[rng.randi() % th.calls.size()], rng.randf_range(.2, .42), rng.randf_range(.88, 1.14))
