extends RefCounted
class_name Sim
## Corrida inteira sem nada visual: física, adversários, itens, moedas e regras.
## Avança em passos fixos de 1/60 s; o que acontece sai em `events` para som e efeitos.
const KMH := 4.2          # m/s do jogo para km/h do painel
const DT := 1.0 / 60.0
const GRAV := 27.0
const JUMP := 8.6         # sobe cerca de 1,35 m
const RAD := 1.15         # raio de batida entre carros
const COUNT := 3.6        # contagem da largada
var track: Track
var karts: Array[Kart] = []
var laps := 3
var time := -COUNT
var tick := 0
var diff := 1
var grav := 1.0            # gravidade do mundo (menor no espaço e nas nuvens)
var assist := true
var events: Array = []
var shots: Array = []     # melões e bombas em movimento
var oils: Array = []
var box_t := PackedFloat32Array()
var coin_t := PackedFloat32Array()
var obst_t := PackedFloat32Array()
var finished := 0
var over := false
var rng := RandomNumberGenerator.new()
var surf_i := 0
var damp := false          # chuva em piso que não é asfalto: todo pneu comum perde um pouco
var _coin_b := {}
var _uid := 1
var autopilot := false   # só nos testes: o carro do jogador é guiado pelo computador

func setup(t: Track, ks: Array, nl: int, df: int, sd: int) -> void:
	track = t; grav = t.theme.get("grav", 1.0); laps = nl; diff = df; rng.seed = sd; surf_i = Data.SURF.find(t.theme.surf); damp = t.theme.get("damp", false) and t.theme.surf != "molhado"
	karts.assign(ks); _index()
	var M := t.main
	for i in karts.size():
		var k := karts[i]; k.id = i; k.setup()
		var back := 7.0 + k.place * 3.9
		k.idx = M.wrapi_(-int(back / Track.DS)); k.s = k.idx * Track.DS; k.prog = k.s - t.length
		k.pos = M.at(k.idx, 3.4 if k.place % 2 else -3.4); k.yaw = M.yaw(k.idx); k.ppos = k.pos; k.pyaw = k.yaw
		k.start_q = rng.randf()
	box_t.resize(t.boxes.size()); coin_t.resize(t.coins.size()); obst_t.resize(t.obst.size())
func _index() -> void:
	for i in track.coins.size():
		var c: Vector3 = track.coins[i]; var key := Vector2i(floori(c.x / 16.0), floori(c.z / 16.0))
		if not _coin_b.has(key): _coin_b[key] = []
		_coin_b[key].append(i)
func ev(t: String, k: Kart = null, d := {}) -> void: d.t = t; d.k = k; events.append(d)
func human() -> Kart:
	for k in karts: if k.human: return k
	return karts[0]

# ---------------------------------------------------------------- salvamento
func save() -> Dictionary:
	return {track = track.info.id, laps = laps, time = time, tick = tick, diff = diff, karts = karts.map(func(k): return k.save()), shots = shots.duplicate(true), oils = oils.duplicate(true),
		box_t = box_t, coin_t = coin_t, obst_t = obst_t, finished = finished, over = over, rng = [rng.seed, rng.state], uid = _uid}
func restore(t: Track, d: Dictionary) -> void:
	track = t; grav = t.theme.get("grav", 1.0); surf_i = Data.SURF.find(t.theme.surf); damp = t.theme.get("damp", false) and t.theme.surf != "molhado"; laps = d.laps; time = d.time; tick = d.tick; diff = d.diff; shots = d.shots.duplicate(true); oils = d.get("oils", d.get("bananas", [])).duplicate(true)
	box_t = d.box_t; coin_t = d.coin_t; obst_t = d.obst_t; finished = d.finished; over = d.over; rng.seed = d.rng[0]; rng.state = d.rng[1]; _uid = d.uid
	for s in shots: s.kind = Data.item_id(s.kind)
	karts.clear()
	for q in d.karts: var k := Kart.new(); k.load_from(q); karts.append(k)
	_index()

# ---------------------------------------------------------------- passo
func step() -> void:
	var was := time
	time += DT; tick += 1
	for c in [3, 2, 1]: if was < -c and time >= -c: ev("count", null, {n = c})
	if was < 0.0 and time >= 0.0:
		ev("go")
		for k in karts:
			if k.human:
				if k.hold_t > .15 and k.hold_t < .95: boost(k, .9, 1.25); ev("start_boost", k)
			elif k.start_q < .15 + .15 * diff: boost(k, .7, 1.2)
	for k in karts:
		k.ppos = k.pos; k.pyaw = k.yaw
		if time < 0.0:
			k.hold_t = k.hold_t + DT if k.in_gas > .5 and time > -1.0 else (0.0 if k.in_gas <= .5 else k.hold_t)
			k.pos.y = track.ground(k.pos, 0, k.idx); continue
		if not k.human or k.done or autopilot: _think(k)
		_move(k)
	if time >= 0.0:
		_bump(); _things(); _rank()

func boost(k: Kart, t: float, f: float) -> void:
	k.boost_t = maxf(k.boost_t, t * float(k.st.boost)); k.boost_k = maxf(k.boost_k if k.boost_t > .05 else 1.0, f)

## Pulo simples: altura fixa, sem carregar. Passa por cima de óleo, obstáculos baixos e melões rasteiros.
const SLOW := 8.0         # m/s, mínimo do freio
## Pulo na hora certa: só vale o botão (não a rampa) e só na subida e no alto.
func _dodged(k: Kart) -> bool: return k.air and k.jump_t > .45 and height(k) > .6
## Segundos até o perseguidor alcançar k; 99 quando ele não está atrás de k.
func eta(s: Dictionary, k: Kart) -> float:
	if s.get("lost", false) or k.done or not (s.tg == k.id if s.kind in ["melao_amarelo", "caveira"] else (s.kind == "melao_azul" and k.place == 1)): return 99.0
	var d: Vector3 = k.pos - s.pos; d.y = 0.0; var l := d.length(); var c: float = ((s.vel as Vector3) - k.vel).dot(d) / maxf(l, .1)
	return maxf(0.0, l - 2.0) / c if c > 4.0 and l < 70.0 else 99.0
func _escape(s: Dictionary, k: Kart) -> void:
	s.tg = -1; s.lost = true; s.life = minf(s.life, .7); ev("dodge", k, {by = karts[s.by], m = s.kind})
func jump(k: Kart) -> void: if time >= 0.0 and not k.done: k.jump_q = .16
func height(k: Kart) -> float: return k.pos.y - track.ground(k.pos, k.pid, k.idx) if k.air else 0.0

func _move(k: Kart) -> void:
	for n in ["boost_t", "inv_t", "shrink_t", "shield_t", "magnet_t", "use_t"]: if k.get(n) > 0.0: k.set(n, maxf(0.0, k.get(n) - DT))
	if k.boost_t <= 0.0: k.boost_k = 1.0
	var P := track.path(k.pid)
	k.idx = P.locate(k.pos, k.idx); var lat := P.lat(k.pos, k.idx)
	# troca entre pista e atalho
	if k.pid == 0:
		if absf(lat) > P.half[k.idx] - .5 and not track.cuts.is_empty():
			var c := track.in_cut(k.pos, k.idx, .8)
			if not c.is_empty(): k.pid = c[0]; k.idx = c[1]; P = track.path(k.pid); lat = P.lat(k.pos, k.idx); if k.human: ev("cut", k)
	else:
		var c: Dictionary = track.cuts[k.pid - 1]
		var g: int = c.a + k.idx if k.idx < P.n / 2 else c.b - (P.n - 1 - k.idx)
		var out := (k.idx >= P.n - 1 and P.along(k.pos, k.idx) > 0.0) or (k.idx <= 0 and P.along(k.pos, k.idx) < 0.0)
		var mi := track.main.locate(k.pos, g)
		if out or (absf(lat) > P.wall[k.idx] - 1.3 and absf(track.main.lat(k.pos, mi)) < track.main.wall[mi] - 1.3):
			k.pid = 0; P = track.main; k.idx = mi; lat = P.lat(k.pos, mi)
	var i := k.idx
	# progresso
	var s := i * Track.DS + P.along(k.pos, i)
	if k.pid > 0: var c: Dictionary = track.cuts[k.pid - 1]; s = lerpf(c.a, c.b, clampf(s / ((P.n - 1) * Track.DS), 0, 1)) * Track.DS
	k.prog += wrapf(s - k.s, -track.length * .5, track.length * .5); k.s = s
	k.lap_t += DT
	var lp := int(floorf(k.prog / track.length))
	if lp > k.lap and not k.done:
		if k.lap >= 0 and lp >= 1:
			if k.best <= 0.0 or k.lap_t < k.best: k.best = k.lap_t
		k.lap_t = 0.0; k.lap = lp
		if lp >= laps: _finish(k)
		elif lp >= 1: ev("lap", k, {n = lp + 1})
	# piso
	var grip: float = k.st.grip[surf_i] * (.94 if damp and k.tyre != "chuva" else 1.0)
	k.off = absf(lat) > P.half[i] + .4 and not k.air
	var spd_k := 1.0
	if k.off:
		grip = minf(grip, .80); spd_k = .56 + float(k.st.stab) * .012
		if k.tyre == "terra": spd_k += .07
	elif k.pid > 0: spd_k = .93 if k.tyre == "terra" else .87
	if k.boost_t > 0.0 and k.boost_k > 1.35: spd_k = 1.0
	elif k.boost_t > 0.0: spd_k = lerpf(spd_k, 1.0, .5)
	# atributos
	var vmax: float = float(k.st.vmax) / KMH * (.72 + .28 * minf(1.0, grip)) * (1.0 + .003 * mini(k.coins, 10))
	if not k.human: vmax *= k.skill
	if k.shrink_t > 0.0: vmax *= .68
	if k.draft_t > .5: vmax *= 1.05
	var top := vmax * spd_k * (k.boost_k if k.boost_t > 0.0 else 1.0)
	var f := k.fwd(); var r := k.side(); var vf := k.vel.dot(f); var vs := k.vel.dot(r)
	k.steer = move_toward(k.steer, clampf(k.in_steer, -1, 1), DT * (7.5 if signf(k.in_steer) != signf(k.steer) or absf(k.in_steer) < .1 else 5.5))
	var spinning := k.spin_t > 0.0
	if spinning:
		k.spin_t -= DT; k.spin_a += DT * 13.0; k.drift = 0; k.drift_t = 0.0
		if k.spin_t <= 0.0: k.spin_a = 0.0; k.spin_t = 0.0
	# motor e freio
	var gas := 0.0 if spinning else k.in_gas; k.braking = k.in_brake > .3 and vf > 2.0
	var acc: float = (8.0 + float(k.st.acc) * 1.55) * minf(1.08, .4 + .6 * grip)
	if k.boost_t > 0.0 and not spinning:
		if vf < top: vf = minf(top, vf + 62.0 * DT)
	elif gas > 0.0 and vf < top: vf += acc * gas * maxf(.05, 1.0 - pow(maxf(vf, 0.0) / top, 2.4)) * DT
	if vf > top: vf = maxf(top, vf - (26.0 if k.off else 13.0) * DT)
	if vf < 0.0: vf = minf(0.0, vf + 18.0 * DT)   # não existe ré: só um empurrão leva para trás, e passa logo
	if k.in_brake > 0.0 and not spinning:
		var low := SLOW if k.human else 0.0   # o freio do jogador reduz, não para o carro
		if vf > low: vf = maxf(low, vf - (20.0 + float(k.st.brake) * 2.4) * minf(1.0, grip) * k.in_brake * DT)
	elif gas <= 0.0: vf = move_toward(vf, 0.0, (5.0 if not spinning else 16.0) * DT)
	if not k.air: vf -= P.slope[i] * P.tan[i].dot(f) * 9.0 * DT
	# direção
	var la: float = (37.0 + float(k.st.turn) * 2.7) * grip
	var base: float = 1.75 + float(k.st.turn) * .085
	var yr := minf(base, la / maxf(absf(vf), 6.0)) * clampf(absf(vf) / 7.0, 0, 1) * signf(vf + .01)
	if k.drift != 0:
		var al := k.steer * k.drift
		yr *= (.86 + .52 * al) * k.drift
		k.drift_t += DT * (.75 + .5 * maxf(0.0, al)) * (.72 + float(k.st.drift) * .045)
		var lv := mini_level(k.drift_t); var ov := mini_level(k.drift_t - DT * 1.3)
		if lv > ov and k.human: ev("spark", k, {n = lv})
		if not k.in_drift or vf < 9.0 or spinning or (k.off and k.drift_t < .1): _end_drift(k, vf >= 9.0 and not spinning)
	else:
		yr *= k.steer
		if k.in_drift and absf(k.steer) > .25 and vf > 13.0 and not k.air and not spinning: k.drift = int(signf(k.steer)); k.drift_t = 0.0; k.vy = 2.2; k.air = true; ev("drift", k)
	k.jump_t = maxf(0.0, k.jump_t - DT)
	if k.jump_q > 0.0:
		k.jump_q -= DT
		if not k.air and not spinning and k.jump_t <= 0.0: k.jump_q = 0.0; k.jump_t = .9; k.vy = JUMP + clampf(k.vy, 0.0, 4.0) * .5; k.air = true; ev("jump", k)
	if spinning: yr *= .2
	if k.air: yr *= .55
	k.yaw -= yr * DT
	k.slide = lerpf(k.slide, float(k.drift) * (.36 + .16 * k.steer * k.drift), 1.0 - exp(-9.0 * DT))
	var hold: float = (2.6 + float(k.st.drift) * .12) if k.drift != 0 else (6.0 + float(k.st.stab) * .75) * grip
	if k.air: hold *= .3
	vs *= exp(-hold * DT)
	k.vel = k.fwd() * vf + k.side() * vs
	k.pos += k.vel * DT
	k.top = maxf(k.top, vf)
	# muro
	i = P.locate(k.pos, i); k.idx = i; lat = P.lat(k.pos, i)
	var lim := P.wall[i] - 1.0
	if absf(lat) > lim and (k.pid == 0 or (i > 1 and i < P.n - 2)):
		var opened := k.pid == 0 and not track.in_cut(k.pos, i, .8).is_empty()
		if not opened:
			var sg := signf(lat); k.pos -= P.right[i] * (lat - sg * lim); lat = sg * lim
			var into := k.vel.dot(P.right[i]) * sg
			if into > 0.0:
				k.vel -= P.right[i] * sg * into * 1.25
				var hard := into / 14.0
				k.vel *= 1.0 - clampf(hard * (.62 - float(k.st.recov) * .03), .0, .55)
				# alinha o carro com a pista para não ficar preso
				var t := P.yaw(i); if absf(angle_difference(k.yaw, t)) < 1.9: k.yaw = lerp_angle(k.yaw, t, minf(1.0, .05 + hard * .22))
				if into > 5.0:
					ev("wall", k, {f = clampf(into / 18.0, .2, 1.0)})
					if k.drift != 0 and into > 9.0: _end_drift(k, false)
				elif tick % 6 == 0: ev("scrape", k)
	# altura
	var gy := track.ground(k.pos, k.pid, i)
	if k.air:
		k.vy -= GRAV * grav * DT; k.pos.y += k.vy * DT
		if k.pos.y <= gy:
			var v := k.vy; k.pos.y = gy; k.air = false; k.vy = 0.0
			if v < -7.0: ev("land", k, {f = clampf(-v / 16.0, .2, 1.0)})
	else:
		var climb := (gy - k.pos.y) / DT
		if gy < k.pos.y - .10 and k.vy > climb + 5.0 and vf > 14.0:
			k.air = true; k.pos.y += k.vy * DT
			if k.vy > 5.0: ev("jump", k)
		else: k.vy = clampf(climb, -14.0, 11.0); k.pos.y = gy
	# contramão e carro preso
	var along := k.vel.dot(P.tan[i]); k.wrong_t = k.wrong_t + DT if k.fwd().dot(P.tan[i]) < -.3 and k.pid == 0 else 0.0
	k.stuck_t = k.stuck_t + DT if along < 2.0 and not spinning and k.in_gas > .3 else 0.0
	if k.stuck_t > 1.6 or k.wrong_t > (4.0 if k.human else 1.2): _reset(k)

static func mini_level(t: float) -> int: return 0 if t < .75 else (1 if t < 1.55 else (2 if t < 2.6 else 3))
func _end_drift(k: Kart, ok: bool) -> void:
	var lv := mini_level(k.drift_t)
	if ok and lv > 0:
		boost(k, [0, .55, 1.0, 1.6][lv], [1, 1.17, 1.21, 1.25][lv]); k.minis += 1; ev("mini", k, {n = lv})
	k.drift = 0; k.drift_t = 0.0
func _reset(k: Kart) -> void:
	var P := track.path(k.pid); k.pos = P.at(k.idx, clampf(P.lat(k.pos, k.idx), -P.half[k.idx] * .5, P.half[k.idx] * .5)); k.yaw = P.yaw(k.idx)
	k.vel = k.fwd() * 10.0; k.vy = 0.0; k.air = false; k.stuck_t = 0.0; k.wrong_t = 0.0; k.inv_t = 1.5; k.drift = 0; ev("reset", k)
func _finish(k: Kart) -> void:
	k.done = true; k.done_t = time; finished += 1; k.place = finished; ev("finish", k)

## Encerra: quem ainda corre recebe tempo estimado pela distância que falta.
func close() -> void:
	var left := karts.filter(func(k): return not k.done); left.sort_custom(func(a, b): return a.prog > b.prog)
	for k in left:
		var v := maxf(20.0, k.prog / maxf(time, 1.0)); finished += 1
		k.done = true; k.done_t = time + (laps * track.length - k.prog) / v; k.place = finished
	over = true
func _rank() -> void:
	var o := karts.filter(func(k): return not k.done); o.sort_custom(func(a, b): return a.prog > b.prog)
	for i in o.size():
		var k: Kart = o[i]; var p := finished + i + 1
		if p < k.place and time > 4.0: k.over += k.place - p; if k.human: ev("pass", k)
		k.place = p
	if finished >= karts.size(): over = true

# ---------------------------------------------------------------- batidas
func _bump() -> void:
	for a in karts.size():
		var A := karts[a]
		for b in range(a + 1, karts.size()):
			var B := karts[b]; var d := B.pos - A.pos
			if absf(d.x) > 3.2 or absf(d.z) > 3.2 or absf(d.y) > 1.6: continue
			d.y = 0
			# cada carro é uma cápsula curta: usa o ponto mais próximo ao longo do comprimento
			var fa := A.fwd(); var fb := B.fwd(); var pa := fa * clampf(d.dot(fa), -.75, .75); var pb := fb * clampf((-d).dot(fb), -.75, .75)
			var n := d + pb - pa; var l := n.length(); var rr := RAD * ((.6 if A.shrink_t > 0 else 1.0) + (.6 if B.shrink_t > 0 else 1.0))
			if l >= rr or l < .001: continue
			n /= l; var wa: float = 3.0 + A.st.weight; var wb: float = 3.0 + B.st.weight
			if A.shrink_t > 0: wa *= .4
			if B.shrink_t > 0: wb *= .4
			var push := rr - l; A.pos -= n * push * wb / (wa + wb); B.pos += n * push * wa / (wa + wb)
			var rv := (A.vel - B.vel).dot(n)
			if rv > 0.0:
				var j := rv * 1.45 / (1.0 / wa + 1.0 / wb); A.vel -= n * j / wa; B.vel += n * j / wb
				if rv > 3.0: ev("bump", A if A.human else B, {f = clampf(rv / 14.0, .15, 1.0), p = (A.pos + B.pos) * .5})
				if A.shrink_t <= 0 and B.shrink_t > 0 and rv > 5.0: hit(B, "spin", A)
				elif B.shrink_t <= 0 and A.shrink_t > 0 and rv > 5.0: hit(A, "spin", B)
	# vácuo
	for k in karts:
		var ok := false
		if k.vel.length() > 24.0 and k.spin_t <= 0.0:
			for o in karts:
				if o == k: continue
				var d := o.pos - k.pos; var a := d.dot(k.fwd())
				if a > 3.0 and a < 16.0 and absf(d.dot(k.side())) < 1.5 and absf(d.y) < 2.0: ok = true; break
		var before := k.draft_t; k.draft_t = minf(1.3, k.draft_t + DT) if ok else maxf(0.0, k.draft_t - DT * 1.6)
		if before <= .5 and k.draft_t > .5 and k.human: ev("draft", k)

func hit(k: Kart, kind: String, by: Kart = null) -> bool:
	if k.inv_t > 0.0 or k.spin_t > 0.0 or k.done: return false
	if k.shield_t > 0.0: k.shield_t = 0.0; k.inv_t = 1.0; ev("block", k); return false
	var r := 1.3 - float(k.st.recov) * .045
	k.spin_t = {spin = .95, melon = 1.1, blast = 1.45}[kind] * r; k.spin_a = 0.0; k.inv_t = k.spin_t + 2.2
	k.vel *= .42 if kind != "blast" else .22; k.boost_t = 0.0; k.taken += 1
	if kind == "blast": k.vy = 8.5; k.air = true
	var lost := mini(k.coins, 2); k.coins -= lost
	if by and by != k: by.hits += 1
	ev("hit", k, {kind = kind, by = by}); return true

# ---------------------------------------------------------------- caixas, moedas, obstáculos e tiros
func _things() -> void:
	for i in box_t.size(): if box_t[i] > 0.0: box_t[i] -= DT
	for i in coin_t.size(): if coin_t[i] > 0.0: coin_t[i] -= DT
	for i in obst_t.size(): if obst_t[i] > 0.0: obst_t[i] -= DT
	for k in karts:
		if k.roul_t > 0.0:
			k.roul_t -= DT
			if k.roul_t <= 0.0: k.item = k.roul_i; k.item_n = 3 if k.item == "melao_verde3" else 1; k.use_t = rng.randf_range(1.2, 5.0); ev("item", k)
		if k.done: continue
		for i in box_t.size():
			if box_t[i] > 0.0: continue
			var d: Vector3 = track.boxes[i] - k.pos
			if absf(d.x) < 1.9 and absf(d.z) < 1.9 and absf(d.y) < 2.6 and d.length_squared() < 4.6:
				box_t[i] = 3.5; ev("box", k, {i = i})
				if k.item == "" and k.roul_t <= 0.0: k.roul_i = _roll(k); k.roul_t = 1.25
		# as moedas são só do jogador: quem corre na frente não esvazia a pista
		var mag := 9.0 if k.magnet_t > 0.0 else 1.75
		var cx := floori(k.pos.x / 16.0); var cz := floori(k.pos.z / 16.0); var rg := 1 if k.human else -1
		for gx in range(cx - rg, cx + rg + 1):
			for gz in range(cz - rg, cz + rg + 1):
				var key := Vector2i(gx, gz)
				if not _coin_b.has(key): continue
				for i in _coin_b[key]:
					if coin_t[i] <= 0.0 and track.coins[i].distance_squared_to(k.pos + Vector3.UP * .7) < mag * mag:
						coin_t[i] = 11.0; k.coins += 1; ev("coin", k, {i = i})
		var up := height(k)
		for p in track.pads:
			if up <= 1.0 and int(p.get("cut", 0)) == k.pid and absi(k.idx - int(p.i)) <= 1 and absf(track.path(k.pid).lat(k.pos, k.idx) - float(p.l)) < 2.3 and k.boost_t < .75:
				boost(k, .95, 1.24); ev("pad", k)
		if k.pid == 0:
			for i in obst_t.size():
				var o: Dictionary = track.obst[i]
				if up > .55 or obst_t[i] > 0.0 or absi(int(o.i) - k.idx) > 4: continue
				var d: Vector3 = o.pos - k.pos; d.y = 0
				if d.length() < float(o.r) + .95:
					obst_t[i] = 9.0; ev("smash", k, {i = i})
					if k.shield_t <= 0.0 and k.boost_k < 1.35: k.vel *= .52
			for m in track.movers:
				if up > 1.0 or absi(int(m.i) - k.idx) > 5: continue
				var d: Vector3 = track.mover_pos(m, time) - k.pos; d.y = 0
				if d.length() < float(m.r) + .9: hit(k, "spin")
	for b in range(oils.size() - 1, -1, -1):
		var q: Dictionary = oils[b]; q.age += DT
		if q.age > 45.0: oils.remove_at(b); continue   # a poça seca
		for k in karts:
			if k.id == q.by and q.age < 1.0: continue
			var d: Vector3 = q.pos - k.pos
			if k.done or k.air or k.inv_t > 0.0 or k.spin_t > 0.0 or absf(d.x) > 1.9 or absf(d.z) > 1.9 or absf(d.y) > 1.4 or d.length() > 1.85: continue
			# passa dois carros (ou gasta dois escudos) e some
			hit(k, "spin", karts[q.by]); ev("oil", k, {p = q.pos}); q.n = int(q.get("n", 0)) + 1
			if q.n >= 2: oils.remove_at(b); break
	for i in range(shots.size() - 1, -1, -1): if _shot(shots[i]): shots.remove_at(i)

func _roll(k: Kart) -> String:
	var b := 0 if k.place == 1 else (1 if k.place <= 3 else (2 if k.place <= 6 else 3)); var tot := 0.0; var w := {}
	for n in Data.ODDS:
		var v := float(Data.ODDS[n][b])
		if n == "melao_azul" and (time < 25.0 or shots.any(func(s): return s.kind == "melao_azul")): v = 0.0
		if n == "raio" and time < 25.0: v = 0.0
		# variedade: o que acabou de sair quase não repete; o que não sai há tempo fica cada vez mais provável
		v *= [.15, .5][k.seen.find(n)] if k.seen.find(n) in [0, 1] else (1.0 if n in k.seen else 1.0 + .25 * k.seen.size())
		w[n] = v; tot += v
	var r := rng.randf() * tot
	for n in w:
		r -= w[n]
		if r <= 0.0 and w[n] > 0.0: k.seen.erase(n); k.seen.push_front(n); return n
	return "turbo"

func use_item(k: Kart) -> void:
	if k.item == "" or k.spin_t > 0.0 or time < 0.0 or k.done: return
	var it := k.item; k.item_n -= 1
	if k.item_n <= 0: k.item = ""; k.item_n = 0
	var f := k.fwd(); ev("use", k, {item = it})
	match it:
		"melao_verde", "melao_verde3": _fire(k, "melao_verde", f * (maxf(k.speed(), 18.0) + 30.0), 6.5)
		"melao_amarelo": _fire(k, it, f * (maxf(k.speed(), 18.0) + 24.0), 9.0)
		"melao_azul": _fire(k, it, f * 70.0, 30.0)
		"caveira": _fire(k, it, f * 80.0, 60.0)
		"bomba": _fire(k, it, f * (maxf(k.speed(), 10.0) + 17.0), 3.2, 10.5)
		"oleo": oils.append({pos = k.pos - f * 2.9, by = k.id, age = 0.0, id = _uid}); _uid += 1; if oils.size() > 26: oils.pop_front()
		"raio":
			for o in karts:
				if o == k or o.done: continue
				if o.shield_t > 0.0: o.shield_t = 0.0; ev("block", o); continue
				if o.inv_t > 0.0: continue
				o.shrink_t = 2.6 + (karts.size() - o.place) * .16; o.vel *= .7; o.boost_t = 0.0; k.hits += 1; ev("zap", o)
		"turbo": boost(k, 1.5, 1.28)
		"mega": boost(k, 2.7, 1.38); k.inv_t = maxf(k.inv_t, .4)
		"escudo": k.shield_t = 8.0
		"ima": k.magnet_t = 8.0

func _fire(k: Kart, kind: String, v: Vector3, life: float, vy := 0.0) -> void:
	var tg := -1
	if kind in ["melao_amarelo", "caveira"]:
		for o in karts: if o.place == k.place - 1 and not o.done: tg = o.id
	if kind == "caveira" and tg < 0:   # quem está em 1º manda a caveira para o 2º
		for o in karts: if o.place == k.place + 1 and not o.done: tg = o.id
	shots.append({kind = kind, pos = k.pos + k.fwd() * 2.5 + Vector3.UP * .5, vel = v, vy = vy, by = k.id, life = life, pid = k.pid, idx = k.idx, tg = tg, b = 0, id = _uid, age = 0.0}); _uid += 1

func _shot(s: Dictionary) -> bool:
	s.life -= DT; s.age += DT
	var P := track.path(s.pid); s.idx = P.locate(s.pos, s.idx)
	if s.get("lost", false):        # o alvo pulou: passa direto e some
		s.pos += s.vel * DT
		if s.life <= 0.0: ev("gone", null, {p = s.pos, m = s.kind}); return true
		return false
	# rival perseguido pode tentar o pulo, uma vez por ataque
	if not s.get("seen", false):
		for k in karts:
			if not k.human and eta(s, k) < .28:
				s.seen = true
				if not k.air and rng.randf() < [.03, .08, .15, .22][diff]: k.jump_q = .05
	if s.kind == "melao_azul":
		var ld: Kart = null
		for k in karts: if not k.done and (ld == null or k.place < ld.place): ld = k
		if ld == null or s.life <= 0.0: return true
		var d := ld.pos - s.pos as Vector3; d.y = 0
		if s.pid != 0: s.pid = 0; s.idx = track.main.locate_all(s.pos); P = track.main
		var goal: Vector3 = ld.pos if d.length() < 45.0 else P.at(s.idx + 9, 0)
		var dir := goal - s.pos as Vector3; dir.y = 0
		s.vel = (s.vel as Vector3).lerp(dir.normalized() * 92.0, 1.0 - exp(-7.0 * DT)); s.pos += s.vel * DT
		s.pos.y = lerpf(s.pos.y, (ld.pos.y if d.length() < 45.0 else P.pos[s.idx].y) + clampf(d.length() * .12, .8, 3.5), .12)
		if d.length() < 3.0 and _dodged(ld): _escape(s, ld); return false
		if d.length() < 2.6: _blast(s.pos, 6.0, karts[s.by]); return true
		return false
	if s.kind == "caveira":
		# voa pelo traçado até o alvo, de qualquer distância; muro e obstáculo não seguram; escudo ou pulo na hora certa, sim
		if s.tg < 0 or karts[s.tg].done or s.life <= 0.0: ev("gone", null, {p = s.pos, m = s.kind}); return true
		var t := karts[s.tg]; var M := track.main
		if s.pid != 0: s.pid = 0; s.idx = M.locate_all(s.pos)
		s.idx = M.locate(s.pos, s.idx); var gap := wrapf(t.s - s.idx * Track.DS, -track.length * .5, track.length * .5); var near := absf(gap) < 40.0
		var goal: Vector3 = t.pos + Vector3.UP * .7 if near else M.at(s.idx + (8 if gap > 0.0 else -8), 0.0) + Vector3.UP * 1.6
		var dir: Vector3 = goal - s.pos; var sp := maxf(92.0, t.vel.length() + 34.0)
		if near and t.inv_t > 0.0: sp = t.vel.length() + clampf((dir.length() - 5.0) * 4.0, -8.0, 34.0)   # alvo protegido: espera ao lado
		s.vel = (s.vel as Vector3).lerp(dir.normalized() * sp, 1.0 - exp(-(14.0 if near else 8.0) * DT)); s.pos += s.vel * DT
		if near and t.inv_t <= 0.0 and (t.pos + Vector3.UP * .7).distance_to(s.pos) < 3.0 and _dodged(t): _escape(s, t); return false
		if near and t.inv_t <= 0.0 and (t.pos + Vector3.UP * .7).distance_to(s.pos) < 2.6: hit(t, "melon", karts[s.by]); ev("gone", null, {p = s.pos, m = s.kind}); return true
		return false
	if s.kind == "bomba":
		s.vy -= 20.0 * DT; s.pos += s.vel * DT; s.pos.y += s.vy * DT
		var g := P.height(s.pos, s.idx) + .4
		var l := P.lat(s.pos, s.idx); var lm := P.wall[s.idx] - .6
		if absf(l) > lm: s.pos -= P.right[s.idx] * (l - signf(l) * lm); s.vel *= .3
		if s.pos.y < g: s.pos.y = g; s.vy = absf(s.vy) * .3; s.vel *= .55; s.b += 1
		for k in karts: if (k.id != s.by or s.age > .8) and k.pos.distance_to(s.pos) < 2.1: _blast(s.pos, 7.5, karts[s.by]); return true
		if s.life <= 0.0 or s.b >= 4: _blast(s.pos, 7.5, karts[s.by]); return true
		return false
	if s.kind == "melao_amarelo" and s.tg >= 0:
		var t := karts[s.tg]; var d := t.pos - s.pos as Vector3; d.y = 0; var sp := (s.vel as Vector3).length()
		sp = move_toward(sp, 66.0, 20.0 * DT)
		var goal: Vector3 = t.pos if d.length() < 26.0 and (t.pid == s.pid) else P.at(s.idx + 6, clampf(P.line[P.wrapi_(s.idx + 6)], -P.half[s.idx] + 1, P.half[s.idx] - 1))
		if s.pid > 0 and s.idx >= P.n - 6: s.pid = 0; s.idx = track.main.locate_all(s.pos)
		var dir := goal - s.pos as Vector3; dir.y = 0
		s.vel = (s.vel as Vector3).lerp(dir.normalized() * sp, 1.0 - exp(-9.0 * DT))
		if t.done or t.inv_t > .5: s.tg = -1
	s.pos += s.vel * DT
	if s.pid > 0 and (s.idx >= P.n - 2 or s.idx <= 0): s.pid = 0; s.idx = track.main.locate_all(s.pos); P = track.main
	s.idx = P.locate(s.pos, s.idx); s.pos.y = P.height(s.pos, s.idx) + .5
	var l := P.lat(s.pos, s.idx); var lm := P.wall[s.idx] - .7
	if absf(l) > lm:
		s.pos -= P.right[s.idx] * (l - signf(l) * lm); var n := P.right[s.idx] * signf(l); var vn := (s.vel as Vector3).dot(n)
		if vn > 0.0: s.vel -= n * vn * 2.0; s.b += 1; ev("ping", null, {p = s.pos})
	if s.b > 5 or s.life <= 0.0: ev("gone", null, {p = s.pos, m = s.kind}); return true
	for k in karts:
		if k.id == s.by and s.age < .6: continue
		if k.air and k.pos.y - s.pos.y > .1:   # pulou por cima
			if k.id == s.tg and Vector2(k.pos.x - s.pos.x, k.pos.z - s.pos.z).length() < 2.4: _escape(s, k); return false
			continue
		var d := k.pos - s.pos as Vector3; d.y *= .5
		if d.length() < 1.75: hit(k, "melon", karts[s.by]); ev("gone", null, {p = s.pos, m = s.kind}); return true
	return false
func _blast(p: Vector3, r: float, by: Kart) -> void:
	ev("boom", null, {p = p, r = r})
	for k in karts: if k.pos.distance_to(p) < r: hit(k, "blast", by)

# ---------------------------------------------------------------- adversários
func _think(k: Kart) -> void:
	var P := track.path(k.pid); var v := maxf(k.speed(), 0.0); var i := k.idx; var M := track.main
	var look := 3 + int(v * .20)
	var bold: float = k.style.get("bold", .5); var curve: float = k.style.get("curve", .5); var atk: float = k.style.get("atk", .5)
	var j := P.wrapi_(i + look); var want := P.line[j]
	var tgt: Vector3; var half := P.half[j]
	# atalho: decide uma vez por volta
	var via := -1
	if k.pid == 0:
		for c in track.cuts.size():
			var q: Dictionary = track.cuts[c]
			if i > int(q.a) - 34 and i < int(q.a) + 12:
				var key := k.lap * 10 + c
				if k.cut_lap != key: k.cut_lap = key; k.want_cut = rng.randf() < .12 + .16 * diff + bold * .25
				if k.want_cut: via = c; want = float(q.side) * M.half[int(q.a)] * .66
	# desvios
	var lat := P.lat(k.pos, i); var dodge := 0.0; var got := false
	if k.pid == 0 and via < 0:
		if k.item == "" and k.roul_t <= 0.0:
			var bd := INF
			for b in track.boxes.size():
				if box_t[b] > .5: continue
				var d: Vector3 = track.boxes[b] - k.pos; var a := d.dot(P.tan[i])
				if a > 4.0 and a < 46.0:
					var q := absf(d.dot(P.right[i]) - (lat + want) * .5)
					if q < bd: bd = q; want = M.lat(track.boxes[b], j); got = true
		for p in track.pads:
			if int(p.get("cut", 0)) == 0 and int(p.i) > i and int(p.i) - i < 26 and k.skill > .93: want = lerpf(want, p.l, .8)
		for oi in track.obst.size():
			var o: Dictionary = track.obst[oi]; var da := int(o.i) - i
			if da > 0 and da < 9 + int(v * .5) and obst_t[oi] < 1.0:
				if absf(float(o.l) - want) < 2.6: want = float(o.l) + (2.9 if float(o.l) < 0.0 else -2.9)
				_ai_jump(k, da * Track.DS, float(o.l) - lat, v)
		for m in track.movers:
			var da := int(m.i) - i
			if da > 0 and da < 9 + int(v * .5):
				var ml := M.lat(track.mover_pos(m, time + da * Track.DS / maxf(v, 8.0)), int(m.i))
				if absf(ml - want) < 3.2: want = ml + (3.4 if ml < 0.0 else -3.4)
	for b in oils:
		var d: Vector3 = b.pos - k.pos; var a := d.dot(P.tan[i])
		if a > 1.0 and a < 8.0 + v * .7 * k.skill and absf(d.y) < 4.0:
			var bl := lat + d.dot(P.right[i])
			if absf(bl - want) < 2.0: want = bl + (2.3 if bl < want else -2.3)
			_ai_jump(k, a, bl - lat, v)
	for o in karts:
		if o == k: continue
		var d := o.pos - k.pos; var a := d.dot(P.tan[i])
		if a > 1.0 and a < 11.0 and absf(d.y) < 3.0 and o.vel.length() < v + 1.5:
			var ol := lat + d.dot(P.right[i])
			if absf(ol - want) < 2.4: dodge = (2.7 if want >= ol else -2.7) * (.6 + bold * .5); if absf(ol + dodge) > half - 1.2: dodge = -dodge
	k.offset = lerpf(k.offset, dodge, 1.0 - exp(-5.0 * DT)); want = clampf(want + k.offset, -half + 1.2, half - 1.2) if via < 0 else want
	tgt = P.at(j, want)
	if via >= 0 and i > int(track.cuts[via].a) - look: tgt = track.cuts[via].path.at(clampi(i - int(track.cuts[via].a) + look, 0, 9999), 0.0)
	elif k.pid > 0 and i + look >= P.n: var c: Dictionary = track.cuts[k.pid - 1]; tgt = M.at(int(c.b) + i + look - P.n, -0.0 + M.line[M.wrapi_(int(c.b) + 10)] * .5)
	var to := tgt - k.pos; to.y = 0
	var head := k.yaw if k.vel.length() < 4.0 else atan2(-k.vel.x, -k.vel.z)
	var err := -angle_difference(lerp_angle(k.yaw, head, .35), atan2(-to.x, -to.z))
	k.in_steer = clampf(err * 3.6, -1, 1)
	# velocidade segura até a frenagem
	var grip: float = k.st.grip[surf_i] * (.94 if damp and k.tyre != "chuva" else 1.0); var la: float = (37.0 + float(k.st.turn) * 2.7) * grip * (.86 + .10 * (k.skill - .9) * 10.0 * .5)
	var br: float = (20.0 + float(k.st.brake) * 2.4) * .8; var lim := 99.0
	for q in range(0, 26, 2):
		var jj := P.wrapi_(i + q); var c := absf(P.lcurv[jj]) if via < 0 else absf(track.cuts[via].path.curv[clampi(q, 0, track.cuts[via].path.n - 1)])
		var va := sqrt(la / maxf(c, .004)); lim = minf(lim, sqrt(va * va + 2.0 * br * maxf(0.0, q * Track.DS - v * .05)))
	if k.drift != 0: lim *= 1.12
	if absf(err) > .7: lim = minf(lim, 16.0)
	k.in_gas = 1.0 if v < lim else 0.0; k.in_brake = clampf((v - lim) / 5.0, 0, 1) if v > lim + 1.0 else 0.0
	# derrapagem para ganhar miniturbo
	var turn := 0.0
	for q in range(4, 20, 4): turn += P.lcurv[P.wrapi_(i + q)] * .25
	if k.drift == 0: k.in_drift = absf(turn) > .017 and signf(turn) == signf(k.steer) and absf(k.steer) > .3 and v > 18.0 and curve * (.55 + .2 * diff) > .38
	else: k.in_drift = absf(turn) > .009 and signf(turn) == float(k.drift) and absf(err) < .6 and absf(lat) < P.half[i] - .8
	# itens
	if k.item != "" and k.use_t <= 0.0 and time > 6.0 and not k.done: _ai_item(k, atk, turn)

## Os rivais também pulam o que não deu para desviar; quanto mais difícil, mais vezes acertam.
func _ai_jump(k: Kart, a: float, side: float, v: float) -> void:
	if not k.air and k.jump_t <= 0.0 and v > 9.0 and absf(side) < 1.7 and a > 1.5 + v * .08 and a < 1.5 + v * .26 and rng.randf() < .012 + .022 * diff: k.jump_q = .05

func _ai_item(k: Kart, atk: float, turn: float) -> void:
	var go := false; var ahead: Kart = null; var behind: Kart = null
	for o in karts:
		if o.place == k.place - 1: ahead = o
		elif o.place == k.place + 1: behind = o
	var gap := ahead.prog - k.prog if ahead else 999.0; var gb := k.prog - behind.prog if behind else 999.0
	match k.item:
		"melao_verde", "melao_verde3":
			for o in karts:
				if o == k or o.done: continue
				var d := o.pos - k.pos; var a := d.dot(k.fwd())
				if a > 4.0 and a < 32.0 and absf(d.dot(k.side())) < .9 + a * .03 and absf(turn) < .012: go = true
		"melao_amarelo": go = gap < 75.0 and gap > 5.0
		"melao_azul", "raio": go = k.place > 2
		"caveira": go = k.place > 1
		"bomba": go = gap > 9.0 and gap < 30.0
		"oleo": go = gb < 24.0 or k.use_t < -6.0
		"turbo": go = absf(turn) < .010 or k.off
		"mega": go = absf(turn) < .014 or k.off
		"escudo": go = shots.any(func(s): return s.kind != "melao_verde" and (s.tg == k.id or (s.kind == "melao_azul" and k.place == 1))) or rng.randf() < .004
		"ima": go = true
	if go and rng.randf() < .03 + atk * .10: use_item(k); k.use_t = rng.randf_range(.7, 1.6)
	elif rng.randf() < .0009: use_item(k)
