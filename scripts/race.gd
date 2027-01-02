extends Node3D
class_name Race
## Cena da corrida: junta simulação, visual, câmera, som, painel, pausa e salvamento.
signal finished(result: Dictionary)
signal restart
signal quit_menu
var cfg := {}               # track, laps, mode ("quick"/"cup"), cup, round, diff
var track: Track
var sim := Sim.new()
var view: TrackView
var nodes: Array[KartNode] = []
var me: Kart
var hud: Hud
var layer := CanvasLayer.new()
var cam := Camera3D.new()
var acc := 0.0
var time := 0.0
var shake := 0.0
var cam_yaw := 0.0
var cam_pos := Vector3.ZERO
var fov := 66.0
var fx := true
var shot_nodes := {}
var ban_nodes := {}
var fx_pool := {}
var skids: MeshInstance3D
var save_t := 0.0
var end_t := -1.0
var sent := false
var pause_box: Control
var paused := false
var demo := false
var speed_lines: ColorRect
var rain: CPUParticles3D
var _last_lap := false

func setup(c: Dictionary, saved := {}) -> void:
	cfg = c; track = Track.make(cfg.track, cfg.get("sky", {})); fx = Store.opt("fx")
	if saved.is_empty(): sim.setup(track, grid(cfg), cfg.laps, cfg.diff, int(Time.get_unix_time_from_system()) % 100000)
	else: sim.restore(track, saved)
	sim.assist = Store.opt("assist"); me = sim.human()

## Monta os dez competidores.
static func grid(c: Dictionary) -> Array:
	var out := []; var d: Dictionary = Store.d; var tier: float = c.get("tier", 0.0); var df: int = c.diff; var rng := RandomNumberGenerator.new(); rng.randomize()
	var order := range(9); order.shuffle(); var col := 0
	for q in 9:
		var r: Dictionary = Data.RIVALS[q]; var k := Kart.new(); k.name = str(d.names[q]); k.style = {bold = r.bold, atk = r.atk, curve = r.curve}; k.skill = [.875, .925, .97, 1.0][df] + rng.randf_range(-.012, .012) + r.curve * .008
		# carro e peças dos rivais acompanham o campeonato
		var cars := Data.CARS.map(func(x): return x.id); var home := cars.find(r.car); k.car = r.car if home <= 1 + int(tier * 1.25) else cars[mini(home, int(tier * 1.2) + (q % 2))]
		var lv := clampi(int(tier * .5 + rng.randf_range(-.5, .7)), 0, 4); k.parts = {motor = clampi(lv, 0, 5), turbo = lv, susp = lv, cambio = lv, freio = mini(lv, 3), aero = lv, dif = lv, chassi = lv}
		var su: String = Data.surf(c.track, c.get("sky", {})); k.tyre = "rua" if tier < 1.0 else {asfalto = "esporte", neon = "esporte", molhado = "chuva", terra = "terra", areia = "terra", neve = "gelo", gelo = "gelo"}[su]
		k.look = {c = r.c, c2 = r.c2, dec = r.dec, fin = q % 4, rim = q % 6, wing = [2, 3, 0, 5, 3, 0, 1, 4, 2][q], bump = [0, 3, 2, 4, 1, 2, 0, 1, 0][q], fx = 0 if tier < 3 else [0, 1, 0, 5, 0, 0, 0, 6, 0][q], orn = r.orn, helm = r.c2}
		out.append(k)
	var h := Kart.new(); var g: Dictionary = Store.car(); h.human = true; h.name = d.name; h.car = d.cur; h.parts = g.parts.duplicate(); h.tyre = Store.tyre_for(int(c.track), c.get("sky", {})); h.look = g.look.duplicate(); out.append(h)
	var slot := 7; var places := range(1, 11); places.erase(slot + 1)
	for i in 9: out[order[i]].place = places[i]
	h.place = slot + 1
	return out

func _ready() -> void:
	view = TrackView.new(); add_child(view); view.build(track, int(Store.opt("gfx"))); view.sun.shadow_enabled = int(Store.opt("shadow")) > 0 and int(Store.opt("gfx")) > 0
	if int(Store.opt("shadow")) == 1: view.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; view.sun.directional_shadow_max_distance = 40.0
	var dc := Color(str(track.theme.road if track.theme.surf in ["terra", "areia"] else track.theme.ground)).lerp(Color.WHITE, .25)
	for k in sim.karts: var n := KartNode.new(); add_child(n); n.setup(k, fx, dc); nodes.append(n)
	if track.theme.get("glow", false) or float(track.theme.get("stars", 0.0)) > 0.0:
		var hl := SpotLight3D.new(); hl.light_color = Color("#fff0cf"); hl.light_energy = 20.0; hl.spot_range = 46.0; hl.spot_angle = 30.0; hl.spot_attenuation = .8; hl.position = Vector3(0, 2.6, -1.4); hl.rotation_degrees.x = -13.0; nodes[sim.karts.find(me)].add_child(hl)   # farol do jogador à noite
	cam.far = 1700.0; cam.near = .12; add_child(cam); cam.current = true
	_skid_mesh(); add_child(layer)
	speed_lines = ColorRect.new(); speed_lines.set_anchors_preset(Control.PRESET_FULL_RECT); speed_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE; var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/speed.gdshader"); speed_lines.material = sm; layer.add_child(speed_lines)
	hud = Hud.new(); hud.race = self; hud.k = me; layer.add_child(hud); hud.pause_pressed.connect(pause); hud.item_pressed.connect(func(): if not paused: sim.use_item(me)); hud.jump_pressed.connect(func(): if not paused: sim.jump(me))
	if fx and track.theme.get("snow", false): rain = Fx.emitter({n = 220, life = 2.2, size = .10, c = Color(1, 1, 1, .85), v = 5.0, spread = 25.0, g = -3.0, dir = Vector3(.3, -1, .1), box = Vector3(18, 6, 18)}); add_child(rain); rain.emitting = true
	elif fx and track.theme.get("rain", false): rain = Fx.emitter({n = 260, life = .55, size = .055, c = Color(.8, .9, 1, .55), v = 24.0, spread = 3.0, g = -30.0, dir = Vector3(.1, -1, 0), box = Vector3(14, 3, 14)}); rain.amount = 420; rain.angle_max = 0.0; (rain.mesh as QuadMesh).size = Vector2(.022, .85); add_child(rain); rain.emitting = true
	if fx and track.info.theme == "neve": rain = Fx.emitter({n = 170, life = 3.0, size = .10, c = Color(1, 1, 1, .9), c2 = Color(1, 1, 1, .7), v = 3.0, spread = 25.0, g = -1.5, dir = Vector3(.3, -1, 0), box = Vector3(22, 2, 22)}); add_child(rain); rain.emitting = true
	if fx and track.info.theme == "vulcao": rain = Fx.emitter({n = 70, life = 3.0, size = .12, c = Color(1, .6, .15, 1), c2 = Color(1, .2, 0, 0), v = 3.0, spread = 50.0, g = .8, add = true, box = Vector3(22, 3, 22)}); add_child(rain); rain.emitting = true
	Pad.lost.connect(_pad_lost); Pad.changed.connect(_pad_changed)
	cam_yaw = me.yaw; cam_pos = me.pos + Vector3(0, 6, 0) - me.fwd() * 12.0; Audio.music(track.theme.music); _camera(1.0, 1.0); Store.clear_race()

func _pad_lost() -> void:
	if me.done or paused: return
	pause()
	if pause_box: var l := UI.label(UI.L("O controle foi desconectado."), 22, UI.GOLD, UI.font_s, 1); l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); l.position.y += 40; l.grow_horizontal = Control.GROW_DIRECTION_BOTH; pause_box.add_child(l)
## Mostra por alguns quadros, atrás da tela de carregamento, tudo o que só apareceria no meio da corrida.
## Sem isto, o primeiro item, a primeira batida ou a primeira explosão trava o jogo enquanto a placa de vídeo prepara o material.
func prewarm(mark := Callable()) -> void:
	var tell := func(t: String): if mark.is_valid(): mark.call(t)
	Models.keep(self)
	# a pista aparece por partes: desenhar tudo pela primeira vez num quadro só sobrecarrega o aparelho
	tell.call("pista"); var hid := []
	for c in view.get_children(): if c is VisualInstance3D and not c is Light3D and c.visible: c.visible = false; hid.append(c)
	for n in nodes: n.visible = false
	await get_tree().process_frame
	for q in hid.size():
		if is_instance_valid(hid[q]): hid[q].visible = true
		if q % 6 == 5:
			await get_tree().process_frame
			if not is_inside_tree(): return
	tell.call("carros")
	for n in nodes:
		n.visible = true; await get_tree().process_frame
		if not is_inside_tree(): return
	tell.call("sons")
	for f in DirAccess.get_files_at("res://assets/audio"):
		var n := f.get_slice(".", 0)
		if not n.begins_with("mus_") and not n.begins_with("motor_"): Audio.stream(n, n in ["derrapa", "terra", "vento", "torcida", "chuva"])
	tell.call("itens")
	var box := Node3D.new(); add_child(box); box.global_transform = cam.global_transform; var x := 0
	for it in ["melao_verde", "melao_amarelo", "melao_azul", "caveira", "bomba", "oleo", "escudo", "raio", "ima", "turbo", "mega", "moeda", "caixa", "caixa_aro"]:
		if not Models.has(it): continue
		for o in ([{vc = Models.material("oil")}] if it == "oleo" else [{}]): var n := Models.node(it, o); box.add_child(n); n.position = Vector3((x % 7 - 3) * 1.1, x / 7 - 1.0, -9.0); x += 1
		if x % 4 == 0:      # aos poucos: tudo num quadro só trava aparelho mais lento
			await get_tree().process_frame
			if not is_inside_tree(): return
	var ring := MeshInstance3D.new(); ring.mesh = TorusMesh.new(); ring.material_override = Models.tinted("glow", Color("#ffb347")); box.add_child(ring); ring.position = Vector3(0, 0, -10)
	for o in [{}, {add = true}, {tex = Fx.puff()}, {tex = Fx.puff(), add = true}, {tex = UI.icon("cifrao")}, {tex = UI.icon("cifrao"), add = true}]:
		o.merge({n = 6, life = .5, v = 1.0, size = .5}); var e := Fx.emitter(o); box.add_child(e); e.position = Vector3(0, 0, -7); e.emitting = true
	var lt := OmniLight3D.new(); lt.omni_range = 30.0; lt.light_energy = .5; box.add_child(lt); lt.position = Vector3(0, 1, -8)
	var im: ImmediateMesh = skids.mesh; im.surface_begin(Mesh.PRIMITIVE_TRIANGLES); im.surface_set_color(Color(0, 0, 0, .3))
	for v in [Vector3(-1, 0, -8), Vector3(1, 0, -8), Vector3(0, 1, -8)]: im.surface_add_vertex(skids.to_local(box.to_global(v)))
	im.surface_end(); var was := []
	Models.keep(box); tell.call("efeitos")
	# fumaça, faísca, poeira e chama dos carros, e o escudo, também entram no aquecimento
	for n in nodes:
		for c in n.find_children("*", "CPUParticles3D", true, false): was.append([c, c.emitting]); c.emitting = true
		for c in n.find_children("*", "MeshInstance3D", true, false): if not c.visible: was.append([c, null]); c.visible = true
	for i in 10:
		if not is_inside_tree(): return
		lt.visible = i < 6; await get_tree().process_frame
	for w in was:
		if w[1] == null: w[0].visible = false
		else: w[0].emitting = w[1]
	im.clear_surfaces(); box.queue_free()
	for i in 2: if is_inside_tree(): await get_tree().process_frame
func _pad_changed() -> void: if Pad.active and not paused: hud.release_all(); hud.toast(UI.L("Controle conectado"), UI.CYAN)

func snapshot() -> Dictionary: return {ver = 2, cfg = cfg, sim = sim.save()}
func save_now() -> void: if not me.done and not demo and sim.time > 0.0: Store.save_race(snapshot())

func _process(dt: float) -> void:
	if paused: return
	dt = minf(dt, .1); time += dt; hud.read_input(dt)
	if paused: return
	if not demo: me.in_steer = hud.steer; me.in_gas = hud.gas_v; me.in_brake = hud.brake_v; me.in_drift = hud.drift
	if sim.assist and not demo and not me.done and sim.time > 0.0: _assist()
	acc += dt; var n := 0
	while acc >= Sim.DT and n < 8:
		acc -= Sim.DT; n += 1; sim.step()
		if not sim.events.is_empty(): _events(); sim.events.clear()
	if n == 8: acc = 0.0
	var f := acc / Sim.DT
	for q in nodes: q.update(f, dt, sim, cam.global_position)
	view.update_view(sim, time, dt, cam.global_position); _entities()
	if view.life: view.life.update(maxf(sim.time, 0.0) + 4.0 if not demo else time, dt, cam.global_position, me); if view.life.shake > shake: shake = view.life.shake
	_camera(f, dt); _loops(); _skid(dt)
	save_t += dt; if save_t > 2.5: save_t = 0.0; save_now()
	if me.done and end_t < 0.0: end_t = 0.0; Store.clear_race()
	if end_t >= 0.0:
		end_t += dt
		if (end_t > 5.5 or sim.over) and end_t > 3.5 and not sent: sent = true; _finish()

## Ajuda de direção: corrige aos poucos para o traçado, sem tirar o controle.
func _assist() -> void:
	if me.drift != 0 or me.spin_t > 0.0: return
	var P := track.path(me.pid); var i := me.idx; var v := maxf(me.speed(), 0.0); var j := P.wrapi_(i + 3 + int(v * .22)); var lat := P.lat(me.pos, i)
	var tgt := P.at(j, clampf(lat, -P.half[j] * .7, P.half[j] * .7)); var to := tgt - me.pos; var err := -angle_difference(me.yaw, atan2(-to.x, -to.z))
	if absf(err) > 1.2: return
	var help := clampf(err * 2.4, -1, 1); var edge := smoothstep(P.half[i] * .5, P.half[i], absf(lat))
	if absf(me.in_steer) < .1: me.in_steer = help * (.30 + .35 * edge)
	elif signf(me.in_steer) != signf(help) and edge > .3: me.in_steer *= 1.0 - .45 * edge

# ---------------------------------------------------------------- câmera
func _camera(f: float, dt: float) -> void:
	var n: KartNode = nodes[me.id]; var p := n.global_position; var v := maxf(me.speed(), 0.0); var mode := int(Store.opt("cam"))
	var ty := me.yaw if me.vel.length() < 3.0 else lerp_angle(me.yaw, atan2(-me.vel.x, -me.vel.z), .35); if me.spin_t > 0.0: ty = cam_yaw
	cam_yaw = lerp_angle(cam_yaw, ty, 1.0 - exp(-6.5 * dt))
	var dist: float = [4.9, 6.3, 8.4, -.35][mode]; var hgt: float = [2.0, 2.65, 3.9, 1.05][mode]; var look := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
	if me.done: # volta da vitória: câmera gira em torno do carro
		cam_yaw += dt * .55; look = Vector3(-sin(cam_yaw), 0, -cos(cam_yaw)); dist = 6.2; hgt = 2.0; mode = 1
	if sim.time < -1.0: var u := clampf((-1.0 - sim.time) / (Sim.COUNT - 1.0), 0, 1); u = u * u; look = look.rotated(Vector3.UP, u * 2.2); dist += u * 3.0; hgt += u * 1.5
	var boost := clampf(me.boost_t * 3.0, 0, 1)
	if mode == 3: cam.global_position = p + n.up * hgt - look * dist; cam.look_at(cam.global_position + look * 10.0 - Vector3.UP * .8 + Vector3.UP * me.slope_y(track) * 8.0, n.up.lerp(Vector3.UP, .4)); n.view.visible = false
	else:
		n.view.visible = true
		var goal := p - look * (dist + boost * .9) + Vector3.UP * hgt; cam_pos.x = goal.x; cam_pos.z = goal.z; cam_pos.y = lerpf(cam_pos.y, goal.y, 1.0 - exp(-9.0 * dt)) if absf(cam_pos.y - goal.y) < 12.0 else goal.y
		var gi := track.path(me.pid).locate(cam_pos, me.idx); cam_pos.y = maxf(cam_pos.y, track.path(me.pid).height(cam_pos, gi) + .9)
		var tgt := p + look * (4.5 + v * .06) + Vector3.UP * (1.05 if not me.done else .6); cam.global_position = cam_pos; cam.look_at(tgt if not me.done else p + Vector3.UP * .7)
		cam.rotate_object_local(Vector3.FORWARD, me.steer * clampf(v / 45.0, 0, 1) * .028 + me.drift * .035)
	if shake > .001 and Store.opt("shake"): cam.global_position += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * shake * .22
	shake *= exp(-6.0 * dt)
	fov = lerpf(fov, 62.0 + clampf(v / 52.0, 0, 1.2) * 13.0 + boost * 12.0, 1.0 - exp(-5.0 * dt)); cam.fov = fov
	speed_lines.visible = fx and (boost > 0.0 or v > 46.0); if speed_lines.visible: speed_lines.material.set_shader_parameter("amount", clampf(boost * .75 + (v - 44.0) / 40.0, 0, 1))
	if rain: rain.global_position = cam.global_position + Vector3.UP * 5.0 + look * 9.0

# ---------------------------------------------------------------- sons contínuos e marcas de pneu
func _loops() -> void:
	var v := absf(me.speed()); var g := not me.air and sim.time > 0.0
	Audio.loop("derrapa", .42 if g and me.drift != 0 and not me.off and sim.surf_i in [0, 1, 6] else 0.0, .92 + v * .004); Audio.loop("terra", clampf(v / 45.0, 0, 1) * (.6 if me.off or (sim.surf_i in [2, 3, 4] and me.drift != 0) else (.22 if sim.surf_i in [2, 3, 4] else 0.0)) if g else 0.0, .8 + v * .008)
	Audio.loop("vento", clampf((v - 18.0) / 45.0, 0, .5), .8 + v * .008); var near := minf(absf(me.s), track.length - absf(me.s)); Audio.loop("torcida", clampf(1.0 - near / 130.0, 0, 1) * .5)
	if track.theme.get("rain", false): Audio.loop("chuva", .3)
var _sk := {v = PackedVector3Array(), a = PackedFloat32Array(), n = 0, last = [Vector3.INF, Vector3.INF]}
func _skid_mesh() -> void:
	skids = MeshInstance3D.new(); skids.mesh = ImmediateMesh.new(); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.render_priority = 1; skids.material_override = m; skids.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; skids.custom_aabb = AABB(Vector3(-3000, -300, -3000), Vector3(6000, 600, 6000)); add_child(skids)
var _strips: Array = []
var _skt := 0.0
func _skid(dt: float) -> void:
	if not fx: return
	_skt += dt; if _skt < .045: return
	_skt = 0.0; var changed := false
	for n in nodes:
		var k := n.k; var on := not k.air and not k.off and k.pos.distance_squared_to(cam.global_position) < 5000.0 and (k.drift != 0 or k.spin_t > .2 or (k.braking and k.speed() > 22.0))
		if not on: n.set_meta("st", -1); continue
		var w: Array = n.view.info.wheels[1]; var L := n.tilt.global_transform * Vector3(-float(w[0]), .045, -float(w[1])); var R := n.tilt.global_transform * Vector3(float(w[0]), .045, -float(w[1])); var sd := n.tilt.global_transform.basis.x * .14
		var id: int = n.get_meta("st", -1)
		if id < 0 or id >= _strips.size() or _strips[id].size() > 60: _strips.append([]); id = _strips.size() - 1; n.set_meta("st", id)
		_strips[id].append([L - sd, L + sd, R - sd, R + sd]); changed = true
	while _strips.size() > 26:
		_strips.pop_front()
		for n in nodes: n.set_meta("st", n.get_meta("st", -1) - 1)
	if not changed: return
	var im: ImmediateMesh = skids.mesh; im.clear_surfaces(); var any := false
	for s in _strips: if s.size() > 1: any = true
	if not any: return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES); im.surface_set_color(Color(.05, .05, .07, .38) if sim.surf_i in [0, 1, 6] else Color(.15, .1, .05, .28))
	for s in _strips:
		for i in s.size() - 1:
			for o in [0, 2]: for v in [s[i][o], s[i][o + 1], s[i + 1][o], s[i][o + 1], s[i + 1][o + 1], s[i + 1][o]]: im.surface_add_vertex(v)
	im.surface_end()

# ---------------------------------------------------------------- melões, oils e explosões
func _entities() -> void:
	var seen := {}
	for s in sim.shots:
		seen[s.id] = true; var n: Node3D = shot_nodes.get(s.id)
		if n == null:
			n = Node3D.new(); add_child(n); var m := Models.node(s.kind); m.name = "m"; n.add_child(m); shot_nodes[s.id] = n
			if fx: var e := Fx.emitter({n = 18, life = .4, size = .5, c = Color(str(Data.ITEMS[s.kind].c)), v = .6, add = true, grow = .1}); n.add_child(e); e.emitting = true
			n.scale = Vector3.ONE * (1.3 if s.kind in ["melao_azul", "caveira"] else 1.0)
		n.position = s.pos; var m: Node3D = n.get_node("m")
		if s.kind == "bomba": m.position.y = -.5; m.rotation = Vector3(-s.age * 7.0, atan2(-s.vel.x, -s.vel.z), 0); m.scale = Vector3.ONE * (1.0 + .12 * sin(s.age * 30.0) * clampf(s.age - 1.6, 0, 1))
		elif s.kind == "caveira": m.rotation = Vector3(0, s.age * 7.0, sin(s.age * 6.0) * .2); m.position.y = -.9 + sin(s.age * 8.0) * .12
		elif s.kind == "melao_azul": m.rotation = Vector3(.25, s.age * 9.0, 0); m.position.y = .15
		else: m.position.y = .2; m.rotation = Vector3(-s.age * 13.0, atan2(-s.vel.x, -s.vel.z), 0)
	for id in shot_nodes.keys(): if not seen.has(id): shot_nodes[id].queue_free(); shot_nodes.erase(id)
	seen.clear()
	for b in sim.oils:
		seen[b.id] = true
		if not ban_nodes.has(b.id):
			var n := Models.node("oleo", {vc = Models.material("oil")}); add_child(n); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ban_nodes[b.id] = n
			# deitada no piso, acompanhando a inclinação da pista
			var mi := track.main.locate_all(b.pos); var P := track.main; var c := track.in_cut(b.pos, mi, .5)
			if not c.is_empty(): P = track.path(c[0]); mi = c[1]
			var up := (Vector3.UP - P.right[mi] * P.bank[mi] - P.tan[mi] * P.slope[mi]).normalized(); var fw := P.tan[mi].slide(up).normalized(); n.basis = Basis(fw.cross(up), up, -fw) * Basis(Vector3.UP, b.id * 1.7); n.position = b.pos; n.position.y = P.height(b.pos, mi) + .02; n.set_meta("b", n.basis)
		var u := minf(1.0, b.age * 3.0); var dry := clampf((45.0 - b.age) / 3.0, .01, 1); ban_nodes[b.id].basis = (ban_nodes[b.id].get_meta("b") as Basis) * Basis.from_scale(Vector3.ONE * maxf(.05, (u + sin(u * PI) * .18) * dry * (.8 if int(b.get("n", 0)) > 0 else 1.0)))
	for id in ban_nodes.keys(): if not seen.has(id): ban_nodes[id].queue_free(); ban_nodes.erase(id)

func burst(p: Vector3, o: Dictionary) -> void:
	if not fx or p.distance_squared_to(cam.global_position) > 14000.0: return
	o.once = true; var e := Fx.emitter(o); add_child(e); e.global_position = p; e.emitting = true; get_tree().create_timer(float(o.get("life", .6)) + .4, false).timeout.connect(e.queue_free)
func boom(p: Vector3, r: float) -> void:
	burst(p + Vector3.UP, {n = 34, life = .55, size = 2.4, c = Color("#ffd23f"), c2 = Color(1, .2, 0, 0), v = 13.0, spread = 180.0, add = true, grow = 1.6}); burst(p + Vector3.UP, {n = 26, life = 1.3, size = 2.2, c = Color(.18, .16, .2, .9), v = 6.0, spread = 180.0, g = 2.0, grow = 2.6, tex = Fx.puff()}); burst(p + Vector3.UP, {n = 40, life = .8, size = .25, c = Color("#fff2b0"), c2 = Color("#ff4a1a"), v = 22.0, spread = 180.0, g = -22.0, add = true})
	var l := OmniLight3D.new(); l.light_color = Color("#ff9a2a"); l.light_energy = 6.0; l.omni_range = r * 2.6; add_child(l); l.global_position = p + Vector3.UP * 2.0; var t := create_tween(); t.tween_property(l, "light_energy", 0.0, .45); t.tween_callback(l.queue_free)
	var ring := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = .88; tm.outer_radius = 1.0; ring.mesh = tm; ring.material_override = Models.tinted("glow", Color("#ffb347")); add_child(ring); ring.global_position = p + Vector3.UP * .4; t = create_tween().set_parallel(); t.tween_property(ring, "scale", Vector3(r, .4, r), .32); t.chain().tween_callback(ring.queue_free)

func vib(ms: int) -> void:
	if not Store.opt("vib") or demo: return
	if Pad.active: Pad.vibrate(ms)
	else: Input.vibrate_handheld(ms)
func _snd(n: String, k: Kart, vol := 1.0, p := 1.0) -> void:
	var v := vol
	if k and k != me: v *= clampf(1.0 - k.pos.distance_to(me.pos) / 55.0, 0, 1) * .8
	if v > .03: Audio.play(n, v, p * randf_range(.96, 1.04))
func _snd_at(n: String, p: Vector3) -> void: var v := clampf(1.0 - p.distance_to(me.pos) / 50.0, 0, 1); if v > .05: Audio.play(n, v * .8, .75)
func _events() -> void:
	for e in sim.events:
		var k: Kart = e.k; var mine := k == me
		match e.t:
			"count": hud.banner(str(e.n), [Color.WHITE, UI.GREEN, UI.GOLD, UI.RED][e.n], .9, 170); Audio.play("conta")
			"go": hud.banner(UI.L("VAI!"), UI.GREEN, .9, 170); Audio.play("vai"); vib(60)
			"start_boost": hud.toast(UI.L("Largada perfeita!"), UI.CYAN); Audio.play("faixa"); shake = .5
			"drift": if mine: Audio.play("salto", .35, 1.3)
			"spark": Audio.play("faisca%d" % e.n, .7); vib(12)
			"mini":
				_snd("mini1" if e.n < 3 else "mini2", k, .8); if mine: shake = maxf(shake, .2 * e.n)
			"wall": _snd("muro", k, .9 * e.f); burst(k.pos + Vector3.UP * .5, {n = 14, life = .35, size = .16, c = Color("#ffd27a"), v = 9.0, spread = 80.0, g = -16.0, add = true}); if mine: shake = maxf(shake, e.f); vib(int(40 * e.f))
			"scrape": if mine: Audio.play("raspa", .25)
			"bump": _snd("batida", k, e.f); burst(e.p + Vector3.UP * .5, {n = 10, life = .3, size = .14, c = Color("#fff0b0"), v = 7.0, spread = 90.0, g = -14.0, add = true}); if mine: shake = maxf(shake, e.f * .6); vib(20)
			"jump": _snd("salto", k)
			"land": _snd("pouso", k, e.f); nodes[k.id].squash = .28 * e.f; burst(k.pos, {n = 12, life = .5, size = .8, c = Color(1, 1, 1, .5), v = 4.0, spread = 85.0, grow = 2.2, tex = Fx.puff()}); if mine: shake = maxf(shake, e.f * .5)
			"box":
				_snd("caixa", k); burst(track.boxes[e.i], {n = 22, life = .55, size = .3, c = Color("#8fe8ff"), c2 = Color(.7, .3, 1, 0), v = 9.0, spread = 180.0, add = true})
			"item": if mine and k.item != "": Audio.play("item"); hud.toast(UI.L(Data.ITEMS[k.item].name), Color(str(Data.ITEMS[k.item].c)).lightened(.3))
			"coin": if mine: Audio.play("moeda", .55, 1.0 + minf(.5, fmod(k.coins, 10) * .035)); burst(track.coins[e.i], {n = 6, life = .55, size = .42, c = UI.GOLD, c2 = Color(1, .76, .1, 0), v = 4.5, spread = 60.0, g = -4.0, tex = UI.icon("cifrao")})
			"pad": _snd("faixa", k); if mine: shake = .35; vib(25)
			"smash": _snd("caixote", k); burst(track.obst[e.i].pos + Vector3.UP * .7, {n = 16, life = .7, size = .35, c = Color("#c08a4c"), c2 = Color("#8f6231"), v = 9.0, spread = 80.0, g = -20.0}); if mine: shake = .6; vib(40)
			"use":
				_snd({melao_verde = "tiro", melao_verde3 = "tiro", melao_amarelo = "busca", melao_azul = "azul", caveira = "caveira", oleo = "oleo", bomba = "tiro", raio = "raio", turbo = "turbo", mega = "mega", escudo = "escudo", ima = "ima"}[e.item], k)
				if e.item == "raio": hud.flash(Color(1, 1, .8, .75)); if not mine: Audio.play("raio", .8)
				if mine and e.item in ["turbo", "mega"]: shake = .6; vib(40)
				if e.item == "melao_azul" and not mine: Audio.play("azul", .5)
			"hit":
				_snd("acerto", k); _snd("rodar", k, .8); burst(k.pos + Vector3.UP, {n = 9, life = .8, size = .5, c = UI.GOLD, c2 = Color(1, .7, .1, 0), v = 7.0, spread = 75.0, g = -13.0, tex = UI.icon("cifrao")}); if mine: shake = 1.0; vib(120); hud.flash(Color(1, .1, .2, .28)); 
				if e.by == me and not mine: hud.toast(UI.L("Acertou %s!") % k.name, UI.GREEN)
			"oil": _snd_at("oleo", e.p); burst(e.p + Vector3.UP * .2, {n = 18, life = .6, size = .28, c = Color("#15151f"), c2 = Color("#2a1b4a"), v = 7.0, spread = 75.0, g = -18.0})
			"dodge":
				if mine: hud.toast(UI.L("Escapou!"), UI.GREEN); Audio.play("passa", .8)
				elif e.by == me: hud.toast(UI.L("%s pulou e escapou") % k.name, UI.RED)
			"block": _snd("bloqueio", k); if mine: hud.toast(UI.L("Defendido!"), UI.CYAN)
			"zap": _snd("encolhe", k, .6); burst(k.pos + Vector3.UP, {n = 12, life = .3, size = .4, c = Color("#fff27a"), v = 5.0, spread = 180.0, add = true}); if mine: shake = .8; vib(80)
			"boom": boom(e.p, e.r); var ds: float = e.p.distance_to(me.pos); Audio.play("explosao", clampf(1.0 - ds / 90.0, .05, 1)); shake = maxf(shake, clampf(1.4 - ds / 30.0, 0, 1.4))
			"ping": if e.p.distance_to(me.pos) < 40.0: Audio.play("ricochete", .4)
			"gone":
				# melão estourado: polpa e casca voando
				if e.has("m"): _snd_at("polpa", e.p); burst(e.p + Vector3.UP * .3, {n = 20, life = .7, size = .30, c = {melao_verde = Color("#ff4f5e"), melao_amarelo = Color("#fff0b8"), melao_azul = Color("#8fe3ff"), caveira = Color("#e6d6ff")}[e.m], c2 = {melao_verde = Color("#2f9a3f"), melao_amarelo = Color("#ffc21a"), melao_azul = Color("#1c49d8"), caveira = Color("#7a2cf0")}[e.m], v = 8.0, spread = 85.0, g = -18.0})
				burst(e.p, {n = 10, life = .35, size = .5, c = Color(1, 1, 1, .8), v = 4.0, spread = 180.0})
			"draft": hud.toast(UI.L("Vácuo!"), UI.CYAN)
			"cut": hud.toast(UI.L("Atalho!"))
			"pass": Audio.play("passa", .35)
			"lap":
				if mine:
					if e.n == sim.laps: hud.banner(UI.L("ÚLTIMA VOLTA"), UI.GOLD, 1.8, 84); Audio.play("ultima"); Audio.music(track.theme.music, 1.09)
					elif e.n > 1: hud.banner("%s %d" % [UI.L("VOLTA"), e.n], Color.WHITE, 1.1, 74); Audio.play("volta")
			"finish":
				if mine:
					Audio.play("chegada"); hud.banner(UI.L("%s lugar!") % UI.ord(k.place) if k.place > 1 else UI.L("VITÓRIA!"), UI.GOLD if k.place <= 3 else Color.WHITE, 3.0, 110); Audio.play("vitoria" if k.place <= 3 else "derrota", .8); vib(150)
					for q in 5: burst(k.pos + Vector3(randf_range(-6, 6), 5, randf_range(-6, 6)), {n = 40, life = 2.2, size = .28, c = Color.from_hsv(randf(), .8, 1), c2 = Color.from_hsv(randf(), .8, 1, .4), v = 7.0, spread = 180.0, g = -5.0})

# ---------------------------------------------------------------- pausa e fim
func pause() -> void:
	if paused or sent: return
	paused = true; hud.release_all(); save_now(); Audio.stop_loops(); Audio.play("volta_menu"); get_tree().paused = true
	pause_box = Control.new(); pause_box.process_mode = Node.PROCESS_MODE_ALWAYS; pause_box.set_anchors_preset(Control.PRESET_FULL_RECT); layer.add_child(pause_box); var bg := ColorRect.new(); bg.color = Color(UI.INK, .78); bg.set_anchors_preset(Control.PRESET_FULL_RECT); pause_box.add_child(bg)
	var c := CenterContainer.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); pause_box.add_child(c); var v := UI.vb(14); v.custom_minimum_size.x = 430; c.add_child(v)
	v.add_child(UI.label(UI.L("Corrida pausada").to_upper(), 46, Color.WHITE, UI.slant(), 1)); v.add_child(UI.label("%s   ·   %s %d/%d" % [UI.L(track.info.name), UI.L("Volta"), clampi(me.lap + 1, 1, sim.laps), sim.laps], 20, UI.MUTED, null, 1)); v.add_child(UI.space(0, 6))
	v.add_child(UI.button(UI.L("Continuar corrida"), resume, "main", "play", 28, 68)); v.add_child(UI.button(UI.L("Reiniciar corrida"), func(): _leave(); Store.clear_race(); restart.emit(), "dark", "restart")); v.add_child(UI.button(UI.L("Voltar ao menu principal"), func(): _leave(); quit_menu.emit(), "dark", "home"))
	v.add_child(UI.label(UI.L("A corrida fica salva para continuar depois."), 17, UI.MUTED, null, 1))
func resume() -> void:
	if not paused: return
	pause_box.queue_free(); get_tree().paused = false; paused = false; acc = 0.0; me.ppos = me.pos
func _leave() -> void: get_tree().paused = false; paused = false; Audio.stop_loops()
func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_PAUSED and is_inside_tree() and not demo and me: save_now(); if not paused and not me.done: pause()
func _finish() -> void:
	sim.close(); Audio.stop_loops(); var o := sim.karts.duplicate(); o.sort_custom(func(a, b): return a.place < b.place)
	finished.emit({order = o.map(func(k): return {id = k.id, name = k.name, human = k.human, t = k.done_t, best = k.best, car = k.car, look = k.look, tyre = k.tyre, coins = k.coins}), me = {place = me.place, t = me.done_t, best = me.best, coins = me.coins, over = me.over, hits = me.hits, taken = me.taken, minis = me.minis, top = me.top * Sim.KMH}, cfg = cfg})
