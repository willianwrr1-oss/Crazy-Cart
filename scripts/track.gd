extends RefCounted
class_name Track
## Traçado: gera o circuito pela semente, valida e responde às consultas da física. Sem nada visual.
const DS := 2.0

class Path:
	var n := 0
	var closed := true
	var pos := PackedVector3Array()
	var tan := PackedVector3Array()
	var right := PackedVector3Array()
	var half := PackedFloat32Array()
	var wall := PackedFloat32Array()
	var bank := PackedFloat32Array()   # subida por metro para a direita
	var slope := PackedFloat32Array()  # subida por metro para a frente
	var curv := PackedFloat32Array()   # positivo = curva à direita
	var line := PackedFloat32Array()   # traçado ideal (deslocamento lateral)
	var lcurv := PackedFloat32Array()  # curvatura do traçado ideal
	func wrapi_(i: int) -> int: return posmod(i, n) if closed else clampi(i, 0, n - 1)
	## Amostra mais próxima de p, a partir de um palpite.
	func locate(p: Vector3, hint: int) -> int:
		var i := wrapi_(hint)
		for k in 24:
			var d := (p.x - pos[i].x) * tan[i].x + (p.z - pos[i].z) * tan[i].z
			if absf(d) <= DS * .5: break
			var j := wrapi_(i + (1 if d > 0 else -1) * maxi(1, int(absf(d) / DS * .8)))
			if j == i: break
			i = j
		return i
	func locate_all(p: Vector3) -> int:
		var b := 0; var bd := INF
		for i in range(0, n, 3):
			var d := Vector2(p.x - pos[i].x, p.z - pos[i].z).length_squared() + pow(maxf(0.0, absf(p.y - pos[i].y) - 2.5), 2) * 9.0   # a altura separa a ponte da pista de baixo
			if d < bd: bd = d; b = i
		return locate(p, b)
	func lat(p: Vector3, i: int) -> float: return (p.x - pos[i].x) * right[i].x + (p.z - pos[i].z) * right[i].z
	func along(p: Vector3, i: int) -> float: return (p.x - pos[i].x) * tan[i].x + (p.z - pos[i].z) * tan[i].z
	func height(p: Vector3, i: int) -> float: return pos[i].y + lat(p, i) * bank[i] + along(p, i) * slope[i]
	func at(i: int, l: float) -> Vector3:
		i = wrapi_(i); var q := pos[i] + right[i] * l; q.y += l * bank[i]; return q
	func yaw(i: int) -> float: i = wrapi_(i); return atan2(-tan[i].x, -tan[i].z)

var info := {}
var theme := {}
var shape := {}
var main: Path
var cuts: Array = []       # {path, a, b, side}
var length := 0.0
var boxes: Array = []      # Vector3 das caixas de itens
var coins: Array = []      # Vector3 das moedas
var pads: Array = []       # {i, l, pos, yaw} faixas de impulso
var ramps: Array = []      # {i, l} rampas
var obst: Array = []       # {pos, r, model, yaw} parados
var movers: Array = []     # {i, amp, w, ph, r} atravessam a pista
var attempts := 0
var clockwise := true
var sky := {}              # {night, rain}
var bridge := {}           # {over, under}: amostras em que a pista passa por cima e por baixo de si mesma
const SPAN := 30           # amostras de viaduto para cada lado do cruzamento

static func make(id: int, sk := {}) -> Track:
	var t := Track.new(); t.sky = sk; t._gen(id); return t
func on_bridge(i: int, more := 0) -> bool: return not bridge.is_empty() and absi(wrapi(i - int(bridge.over) + main.n / 2, 0, main.n) - main.n / 2) <= SPAN + more
func under_bridge(i: int, more := 0) -> bool: return not bridge.is_empty() and absi(wrapi(i - int(bridge.under) + main.n / 2, 0, main.n) - main.n / 2) <= 14 + more

## Ajusta céu, luz e piso para noite, chuva ou neve caindo.
func _weather() -> void:
	var th: Dictionary = theme.duplicate(true); var dark: bool = float(th.get("stars", 0.0)) > 0.0; var mix := func(a, b: String, k: float) -> String: return "#" + Color(str(a)).lerp(Color(b), k).to_html(false)
	if int(info.id) >= Data.BASE: theme = th; return
	if sky.get("night", false) and not dark:
		th.sky = [mix.call(th.sky[0], "#050b28", .93), mix.call(th.sky[1], "#22306c", .82)]; th.sun = "#a9bcff"; th.sune = .62; th.sunrot = [-52, th.sunrot[1]]; th.amb = .8; th.fog = mix.call(th.fog, "#141d4a", .84); th.clouds = float(th.clouds) * .5; th.stars = 1.0; th.glow = true
		th.near = th.near + ["lamp", "lamp"]; dark = true
		for q in [["ground", .52], ["ground2", .52], ["wall", .34], ["road", .25]]: th[q[0]] = mix.call(th[q[0]], "#18203c", q[1])
	if sky.get("rain", false):
		var snow: bool = th.surf in ["neve", "gelo"]; var grey := "#131a33" if dark else ("#b9c9d8" if snow else "#7b8b9b")
		th.sky = [mix.call(th.sky[0], grey, .72), mix.call(th.sky[1], "#c3ccd4" if not dark else "#1e2950", .65)]; th.fog = mix.call(th.fog, "#a9b6c1" if not dark else "#161e44", .7); th.sune = float(th.sune) * (.55 if not dark else .8); th.sun = mix.call(th.sun, "#dfe6ee", .6); th.clouds = 1.0; th.stars = 0.0 if dark else th.get("stars", 0.0)
		th["snow" if snow else "rain"] = true; th.damp = true
	th.surf = Data.surf(int(info.id), sky); theme = th

func _gen(id: int) -> void:
	info = Data.track(id); theme = Data.theme(info.theme); shape = Data.SHAPES[info.shape]; _weather()
	var first: int = Data.tries(id)
	for k in range(first, 900):
		attempts = k; cuts = []; bridge = {}
		if not _outline(info.seed + k * 1009, 1.0 - minf(.7, k * .008)): continue
		if shape.cut > 0:
			_find_cuts(int(shape.cut))
			if cuts.is_empty(): continue
		break
	var rng := RandomNumberGenerator.new(); rng.seed = info.seed * 7 + 3
	_race_line(main)
	_furnish(rng)

func _outline(sd: int, soft: float) -> bool:
	var rng := RandomNumberGenerator.new(); rng.seed = sd
	# contorno de um conjunto de células: rende grampos, "U" e retas opostas, como em autódromo de verdade
	var per: int = shape.per[rng.randi() % shape.per.size()]
	var two: bool = shape.get("bridge", false); var poly := _eight(per, rng) if two else _cells(per, rng)
	if poly.is_empty(): return false
	var jit: float = shape.jit * soft; var sx: float = shape.sx; var rot := rng.randf() * TAU; var skew := rng.randf_range(-.25, .25)
	var pts: Array[Vector2] = []
	for i in poly.size():
		var p: Vector2 = poly[i]; var pv: Vector2 = poly[i - 1]; var nx2: Vector2 = poly[(i + 1) % poly.size()]
		var straight := absf((p - pv).normalized().cross((nx2 - p).normalized())) < .01
		if straight and rng.randf() < .55: continue
		p += Vector2(rng.randf_range(-jit, jit), rng.randf_range(-jit, jit))
		pts.append(Vector2(p.x * sx + p.y * skew, p.y).rotated(rot))
	var corners := pts.size()
	var ctl: Array[Vector2] = []
	for i in corners:
		var p := pts[i]; var q := pts[(i + 1) % corners]; var dl := p.distance_to(q); var cutd := minf(.46, .48 / dl)
		ctl.append(p.lerp(q, cutd)); ctl.append(p.lerp(q, 1.0 - cutd))
	for k in 4:
		var nx: Array[Vector2] = []
		for i in ctl.size():
			var p := ctl[i]; var q := ctl[(i + 1) % ctl.size()]
			nx.append(p.lerp(q, .25)); nx.append(p.lerp(q, .75))
		ctl = nx
	clockwise = rng.randf() < .5
	if clockwise: ctl.reverse()
	var L := 0.0
	for i in ctl.size(): L += ctl[i].distance_to(ctl[(i + 1) % ctl.size()])
	var k: float = info.len / L
	for i in ctl.size(): ctl[i] *= k
	# ondulação lateral
	var wig: float = shape.wig * soft
	if wig > .03:
		var out: Array[Vector2] = []; var acc := 0.0; var waves := roundf(info.len / rng.randf_range(150, 210)); var ph := rng.randf() * TAU
		for i in ctl.size():
			var d := (ctl[(i + 1) % ctl.size()] - ctl[i - 1]).normalized()
			out.append(ctl[i] + Vector2(-d.y, d.x) * sin(acc / info.len * TAU * waves + ph) * wig * 75.0)
			acc += ctl[i].distance_to(ctl[(i + 1) % ctl.size()])
		ctl = out
	var pl := _resample(ctl, DS)
	for it in 5: pl = _smooth(pl)
	pl = _resample(pl, DS)
	var n := pl.size(); var cv := _curv(pl)
	var worst := 0.0
	for c in cv: worst = maxf(worst, absf(c))
	if worst > 1.0 / 18.0: return false
	# pista em oito: acha o cruzamento, que precisa ser quase em ângulo reto
	var x1 := -1; var x2 := -1
	if two:
		for i in range(0, n, 2):
			for j in range(i + 60, n, 2):
				if n - (j - i) < 60 or pl[i].distance_squared_to(pl[j]) > 36.0: continue
				if Geometry2D.segment_intersects_segment(pl[i], pl[(i + 2) % n], pl[j], pl[(j + 2) % n]) != null:
					if x1 >= 0: return false
					x1 = i; x2 = j
		if x1 < 0: return false
		var da := (pl[(x1 + 4) % n] - pl[posmod(x1 - 4, n)]).normalized(); var db := (pl[(x2 + 4) % n] - pl[posmod(x2 - 4, n)]).normalized()
		if absf(da.dot(db)) > .42: return false
	# trechos distantes na volta não podem se encostar
	for i in range(0, n, 6):
		for j in range(i + 45, n, 6):
			if mini(j - i, n - (j - i)) < 45: continue
			if two and ((absi(i - x1) < 48 and absi(j - x2) < 48) or mini(absi(i - x1), n - absi(i - x1)) < 48 and mini(absi(j - x2), n - absi(j - x2)) < 48): continue
			if pl[i].distance_squared_to(pl[j]) < 44.0 * 44.0: return false
	# largada na melhor reta
	var best := 0; var bv := INF
	for i in range(0, n, 4):
		var s := 0.0
		for q in range(-42, 30, 2): s += absf(cv[posmod(i + q, n)]) * (1.0 if q < 24 else .5)
		if two and mini(mini(absi(i - x1), n - absi(i - x1)), mini(absi(i - x2), n - absi(i - x2))) < 110: continue
		if s < bv: bv = s; best = i
	var P := Path.new(); P.n = n
	var ys := PackedFloat32Array(); ys.resize(n)
	var h: float = shape.hill; var p1 := rng.randf() * TAU; var p2 := rng.randf() * TAU; var k1 := rng.randi_range(1, 2); var k2 := rng.randi_range(3, 4); var ms := 0.0
	for i in n:
		var u := TAU * i / n; var flat := smoothstep(30.0, 90.0, minf(i, n - i) * DS)
		ys[i] = (sin(u * k1 + p1) - sin(p1)) * h * .7 * flat + (sin(u * k2 + p2) - sin(p2)) * h * .3 * flat
	for it in 10:
		var y2 := ys.duplicate()
		for i in n: y2[i] = (ys[posmod(i - 3, n)] + ys[i] * 2.0 + ys[(i + 3) % n]) * .25
		ys = y2
	for i in n: ms = maxf(ms, absf(ys[(i + 1) % n] - ys[i]) / DS)
	var sc := minf(1.0, (.15 if not two else .055) / maxf(ms, .001))
	if two:
		# sobe o viaduto e abaixa a pista de baixo até sobrar altura para o carro e a câmera
		var o := posmod(x1 - best, n); var u := posmod(x2 - best, n)
		if rng.randf() < .5: var t := o; o = u; u = t
		if ys[o] < ys[u]: var t := o; o = u; u = t
		for i in n: ys[i] *= sc
		sc = 1.0; var need := maxf(0.0, 8.4 - (ys[o] - ys[u]))
		for i in n:
			var do_ := absi(wrapi(i - o + n / 2, 0, n) - n / 2) * DS; var du := absi(wrapi(i - u + n / 2, 0, n) - n / 2) * DS
			ys[i] += need * .68 * (1.0 - smoothstep(20.0, 112.0, do_)) - need * .32 * (1.0 - smoothstep(16.0, 80.0, du))
		bridge = {over = o, under = u}
	var wp := rng.randf() * TAU; var wk := rng.randi_range(3, 5)
	for i in n:
		var q := pl[(i + best) % n]
		P.pos.append(Vector3(q.x, ys[i] * sc, q.y))
	_frame(P)
	for i in n:
		var st0 := smoothstep(40.0, 110.0, minf(i, n - i) * DS)
		var w: float = maxf(6.4, shape.w * (1.0 + shape.wv * sin(TAU * wk * i / n + wp) * st0))
		w = lerpf(maxf(9.2, w) if st0 < 1.0 else w, w, st0)
		P.half.append(minf(w, 11.0)); P.wall.append(P.half[i] + 4.2)
	main = P; length = n * DS
	return true

## Duas voltas ligadas por um canto: o traçado vira um oito e passa por cima de si mesmo.
func _eight(per: int, rng: RandomNumberGenerator) -> Array[Vector2]:
	var o: Array[Vector2] = []
	for side in 2:
		var q := _cells(per + (2 if side == 1 and rng.randf() < .5 else 0), rng, true)
		if q.is_empty(): return []
		var z := q.find(Vector2.ZERO); var l: Array[Vector2] = []
		if z < 0: return []
		for i in range(1, q.size()): l.append(q[(z + i) % q.size()])
		if side == 1: l = Array(l.map(func(p): return -p), TYPE_VECTOR2, "", null); l.reverse()
		o.append_array(l)
	return o

## Sorteia células vizinhas até o contorno ter o perímetro pedido e devolve os vértices em ordem.
func _cells(per: int, rng: RandomNumberGenerator, corner := false) -> Array[Vector2]:
	var on := {Vector2i(0, 0): true}; var dirs := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
	for t in 300:
		var P := 0
		for c in on: for d in dirs: if not on.has(c + d): P += 1
		if P == per: break
		var ks := on.keys(); var c: Vector2i = ks[rng.randi() % ks.size()] + dirs[rng.randi() % 4]
		if on.has(c) or (corner and (c.x < 0 or c.y < 0)): continue
		var nb := 0
		for d in dirs: if on.has(c + d): nb += 1
		if nb > 2 or (nb == 2 and rng.randf() < .35): continue
		# sem toque só pela ponta (viraria cruzamento)
		var bad := false
		for d in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			if on.has(c + d) and not on.has(c + Vector2i(d.x, 0)) and not on.has(c + Vector2i(0, d.y)): bad = true
		if not bad: on[c] = true
	var edges := {}
	for c in on:
		for k in 4:
			if on.has(c + dirs[k]): continue
			var a: Vector2i = c + [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(0, 0)][k]
			var b: Vector2i = c + [Vector2i(1, 1), Vector2i(0, 1), Vector2i(0, 0), Vector2i(1, 0)][k]
			if edges.has(a): return []
			edges[a] = b
	var o: Array[Vector2] = []; var s: Vector2i = edges.keys()[0]; var p := s
	for t in edges.size():
		o.append(Vector2(p)); p = edges[p]
		if p == s: break
	return o if o.size() == edges.size() and o.size() == per else []

func _smooth(p: PackedVector2Array) -> PackedVector2Array:
	var o := p.duplicate(); var n := p.size()
	for i in n: o[i] = (p[posmod(i - 3, n)] + p[i] * 2.0 + p[(i + 3) % n]) * .25
	return o
func _resample(p, ds: float) -> PackedVector2Array:
	var n: int = p.size(); var L := 0.0
	for i in n: L += p[i].distance_to(p[(i + 1) % n])
	var m := int(roundf(L / ds)); var step := L / m; var o := PackedVector2Array(); var acc := 0.0; var nxt := 0.0
	for i in n:
		var a: Vector2 = p[i]; var b: Vector2 = p[(i + 1) % n]; var d := a.distance_to(b)
		while nxt < acc + d and o.size() < m: o.append(a.lerp(b, (nxt - acc) / d)); nxt += step
		acc += d
	return o
func _curv(p: PackedVector2Array) -> PackedFloat32Array:
	var n := p.size(); var o := PackedFloat32Array()
	for i in n:
		var a := p[posmod(i - 3, n)]; var b := p[i]; var c := p[(i + 3) % n]
		o.append(angle_difference((b - a).angle(), (c - b).angle()) / (DS * 3.0))
	return o

func _frame(P: Path) -> void:
	var n := P.n
	for i in n:
		var a := P.pos[P.wrapi_(i - 1)]; var b := P.pos[P.wrapi_(i + 1)]
		var t := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
		P.tan.append(t); P.right.append(Vector3(-t.z, 0, t.x))
		P.slope.append((b.y - a.y) / maxf(.5, Vector2(b.x - a.x, b.z - a.z).length()))
	for i in n:
		var a := P.tan[P.wrapi_(i - 3)]; var b := P.tan[P.wrapi_(i + 3)]
		P.curv.append((a.x * b.z - a.z * b.x) / (DS * 6.0))
	for i in n:
		var s := 0.0
		for q in range(-8, 9, 2): s += P.curv[P.wrapi_(i + q)]
		P.bank.append(clampf(-s / 9.0 * 3.4, -.13, .13))

func _race_line(P: Path) -> void:
	var st := 3; var m := P.n / st; var o := PackedFloat32Array(); o.resize(m)
	for it in 130:
		for i in m:
			var a := i * st; var ia := posmod(i - 2, m) if P.closed else clampi(i - 2, 0, m - 1); var ib := (i + 2) % m if P.closed else clampi(i + 2, 0, m - 1)
			var pa := P.pos[ia * st] + P.right[ia * st] * o[ia]; var pb := P.pos[ib * st] + P.right[ib * st] * o[ib]
			var md := (pa + pb) * .5 - P.pos[a]; var tgt := md.x * P.right[a].x + md.z * P.right[a].z
			var lim := maxf(0.0, P.half[a] - 2.1)
			o[i] = clampf(lerpf(o[i], tgt, .8), -lim, lim)
	P.line.resize(P.n); P.lcurv.resize(P.n)
	for i in P.n:
		var f := float(i) / st; var j := int(f); var u := f - j
		var j2 := (j + 1) % m if P.closed else mini(j + 1, m - 1)
		P.line[i] = lerpf(o[mini(j, m - 1)], o[j2], u)
	for i in P.n:
		var a := P.at(i - 6, P.line[P.wrapi_(i - 6)]); var b := P.at(i, P.line[i]); var c := P.at(i + 6, P.line[P.wrapi_(i + 6)])
		var u := Vector2(b.x - a.x, b.z - a.z); var v := Vector2(c.x - b.x, c.z - b.z)
		P.lcurv[i] = 0.0 if u.length() < 1.0 or v.length() < 1.0 else angle_difference(u.angle(), v.angle()) / ((u.length() + v.length()) * .5)

# ---------------------------------------------------------------- atalhos
func _find_cuts(want: int) -> void:
	var n := main.n; var cand := []
	for a in range(50, n - 60, 5):
		for ln in range(55, 160, 7):
			var b := a + ln
			if b > n - 40: break
			var ch := Vector2(main.pos[a].x - main.pos[b].x, main.pos[a].z - main.pos[b].z).length(); var arc := ln * DS
			var gain := arc - ch
			if ch / arc > .80 or ch < 45.0: continue
			var dir := (main.pos[b] - main.pos[a]); dir.y = 0; dir = dir.normalized()
			if main.tan[a].dot(dir) < .35 or main.tan[b].dot(dir) < .35: continue
			cand.append([gain, a, b])
	cand.sort_custom(func(x, y): return x[0] > y[0])
	for c in cand:
		if cuts.size() >= want: break
		var a: int = c[1]; var b: int = c[2]; var clash := false
		for q in cuts: if a < q.b + 30 and b > q.a - 30: clash = true
		if clash: continue
		var P := _cut_path(a, b)
		if P: cuts.append({path = P, a = a, b = b, side = signf(main.right[a].dot(main.pos[b] - main.pos[a]))})

func _cut_path(a: int, b: int) -> Path:
	var side := signf(main.right[a].dot(main.pos[b] - main.pos[a])); var sb := signf(main.right[b].dot(main.pos[a] - main.pos[b]))
	var p0 := main.at(a, side * main.half[a] * .62); var p1 := main.at(b, sb * main.half[b] * .62)
	var d := p0.distance_to(p1); var t0 := main.tan[a] * d * .85; var t1 := main.tan[b] * d * .85
	t0.y = main.slope[a] * d * .85; t1.y = main.slope[b] * d * .85
	var raw: Array[Vector3] = []
	for i in 81:
		var u := i / 80.0; var u2 := u * u; var u3 := u2 * u
		raw.append(p0 * (2 * u3 - 3 * u2 + 1) + t0 * (u3 - 2 * u2 + u) + p1 * (-2 * u3 + 3 * u2) + t1 * (u3 - u2))
	var P := Path.new(); P.closed = false; var acc := 0.0; var nxt := 0.0
	for i in 80:
		var s := Vector2(raw[i + 1].x - raw[i].x, raw[i + 1].z - raw[i].z).length()
		while nxt <= acc + s: P.pos.append(raw[i].lerp(raw[i + 1], (nxt - acc) / s)); nxt += DS
		acc += s
	P.n = P.pos.size(); _frame(P)
	for i in P.n:
		if absf(P.curv[i]) > 1.0 / 17.0: return null
		if absf(P.slope[i]) > .22: return null
		P.bank[i] = 0.0; P.half.append(4.4); P.wall.append(5.4)
	# inclinação igual à da pista nas pontas
	for i in 8: P.bank[i] = lerpf(main.bank[a], 0.0, i / 8.0); P.bank[P.n - 1 - i] = lerpf(main.bank[b], 0.0, i / 8.0)
	if P.n * DS > (b - a) * DS * .86: return null
	# no meio, precisa ficar longe de toda a pista
	for i in range(0, P.n, 3):
		for j in range(0, main.n, 4):
			var dd := Vector2(P.pos[i].x - main.pos[j].x, P.pos[i].z - main.pos[j].z).length()
			var near_end := (absi(j - a) < 34 or absi(j - b) < 34)
			if dd < 16.0 and not near_end: return null
	# entrada e saída precisam sair do corredor principal de verdade
	var mid := P.pos[P.n / 2]; var mi := main.locate(mid, (a + b) / 2)
	if absf(main.lat(mid, main.locate_all(mid))) < 14.0 and mi >= 0: return null
	P.line.resize(P.n); P.lcurv.resize(P.n)
	for i in P.n: P.line[i] = 0.0; P.lcurv[i] = P.curv[i]
	return P

func cut_main_index(c: Dictionary, i: int) -> int:
	return posmod(int(lerpf(c.a, c.b, float(i) / maxf(1, c.path.n - 1))), main.n)
func path(id: int) -> Path: return main if id == 0 else cuts[id - 1].path
## Está dentro de um atalho? Devolve [id, amostra] ou [].
func in_cut(p: Vector3, mi: int, margin := 0.0) -> Array:
	for k in cuts.size():
		var c: Dictionary = cuts[k]
		if mi < c.a - 6 or mi > c.b + 6: continue
		var P: Path = c.path
		var i := P.locate(p, 4 if mi - c.a < c.b - mi else P.n - 5)
		if (i <= 0 and P.along(p, i) < 0) or (i >= P.n - 1 and P.along(p, i) > 0): continue
		if absf(P.lat(p, i)) < P.wall[i] - margin: return [k + 1, i]
	return []

## Altura do chão contando rampas.
func ground(p: Vector3, id: int, i: int) -> float:
	var P := path(id); var y := P.height(p, i)
	if id == 0:
		for r in ramps:
			var d := i - int(r.i)
			if d >= -1 and d <= 4:
				var s := d * DS + P.along(p, i)
				if s >= 0.0 and s <= 6.8 and absf(P.lat(p, i) - float(r.l)) < 2.9: y += s / 6.8 * 1.25
	return y

# ---------------------------------------------------------------- moedas, caixas e obstáculos
func _free(i: int, used: Array, gap: int) -> bool:
	for u in used: if absi(u - i) < gap or main.n - absi(u - i) < gap: return false
	return true
func _furnish(rng: RandomNumberGenerator) -> void:
	var n := main.n; var used := []
	if not bridge.is_empty(): for q in [-16, 0, 16]: used.append(posmod(int(bridge.over) + q, n)); used.append(posmod(int(bridge.under) + q, n))
	# caixas de itens: uma fileira a cada ~320 m
	var rows := maxi(4, int(length / 330.0))
	for k in rows:
		var i := int((k + .55) * n / rows) + rng.randi_range(-8, 8)
		used.append(i); var w := main.half[posmod(i, n)] - 1.8
		for j in 5: boxes.append(main.at(i, lerpf(-w, w, j / 4.0)) + Vector3.UP * 1.25)
	# rampas nas retas
	var want := int(shape.jump); var tries := 0
	while ramps.size() < want and tries < 80:
		tries += 1; var i := rng.randi_range(60, n - 90); var ok := _free(i, used, 26)
		for q in range(-12, 34, 3): if absf(main.curv[(i + q) % n]) > .009: ok = false
		for c in cuts: if i > c.a - 20 and i < c.b + 20: ok = false
		if ok: used.append(i); ramps.append({i = i, l = rng.randf_range(-.45, .45) * main.half[i]})
	# faixas de impulso
	var np := maxi(3, int(length / 420.0)); tries = 0
	while pads.size() < np and tries < 120:
		tries += 1; var i := rng.randi_range(40, n - 30)
		if _free(i, used, 16) and absf(main.curv[i]) < .016:
			used.append(i); pads.append({i = i, l = rng.randf_range(-.5, .5) * main.half[i]})
	for c in cuts: pads.append({i = c.path.n / 2, l = 0.0, cut = cuts.find(c) + 1})
	# obstáculos
	var hard: int = 1 + int(shape.get("obs", 0)) + int(info.id) / 20
	tries = 0; var ns := 3 + hard
	while obst.size() < ns and tries < 200:
		tries += 1; var i := rng.randi_range(70, n - 40)
		if _free(i, used, 14):
			used.append(i); var sd := 1.0 if rng.randf() < .5 else -1.0
			if absf(main.curv[i]) > .012: sd = -signf(main.line[i]) if absf(main.line[i]) > 1.0 else sd
			var l := sd * main.half[i] * rng.randf_range(.45, .85)
			obst.append({pos = main.at(i, l), r = .95, model = theme.stat[rng.randi() % theme.stat.size()], yaw = rng.randf() * TAU, i = i, l = l})
	tries = 0; var nm := mini(4, int(shape.get("obs", 0)) + (1 if int(info.id) >= 11 else 0))
	while movers.size() < nm and tries < 120:
		tries += 1; var i := rng.randi_range(90, n - 50); var ok := _free(i, used, 24)
		for c in cuts: if i > c.a - 16 and i < c.b + 16: ok = false
		if ok: used.append(i); movers.append({i = i, amp = main.half[i] * .78, w = rng.randf_range(.45, .75), ph = rng.randf() * TAU, r = 1.35})
	# moedas em filas, curvas e arcos
	var groups := int(length / 95.0)
	for k in groups:
		var i := int((k + .3) * n / groups) + rng.randi_range(-4, 4)
		if i < 24 or i > n - 16 or not _free(i + 4, used, 9): continue
		var w := main.half[i % n] - 1.6; var kind := rng.randi() % 3; var l0 := rng.randf_range(-w, w) * .8
		if rng.randf() < .55: l0 = clampf(main.line[i % n], -w, w)
		for j in 6:
			var l := l0
			if kind == 1: l = clampf(l0 + sin(j * 1.05) * 2.2, -w, w)
			elif kind == 2: l = clampf(l0 + (j - 2.5) * 1.1, -w, w)
			coins.append(main.at(i + j * 2, l) + Vector3.UP * .85)
	for r in ramps:
		for j in 4: coins.append(main.at(int(r.i) + 7 + j * 2, r.l) + Vector3.UP * (2.9 + sin((j + .5) / 4.0 * PI) * .9))
	for c in cuts:
		for j in range(6, c.path.n - 6, 3): coins.append(c.path.at(j, 0) + Vector3.UP * .85)

func mover_pos(m: Dictionary, t: float) -> Vector3:
	return main.at(m.i, sin(t * float(m.w) + float(m.ph)) * float(m.amp))
