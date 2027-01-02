extends RefCounted
## Conferência automática. Uso:
##   godot --headless --path . -- --selftest          regras, salvamento e as 50 pistas (PART=regras ou R=0-49)
##   godot --path . -- --shots                        imagens das telas em SHOTS (ONLY=home,garage,race...)
var m: Node
var bad := 0
var dir := OS.get_environment("SHOTS") if OS.get_environment("SHOTS") != "" else "/tmp"
func ok(c: bool, t: String) -> void:
	print(("ok    " if c else "FALHA ") + t)
	if not c: bad += 1
func run(main: Node) -> void:
	m = main; main.set_meta("check", self)
	if "--shots" in OS.get_cmdline_user_args(): await _shots()
	else: await _tests()
	print("falhas: ", bad); m.get_tree().quit(1 if bad else 0)
func frames(n := 3) -> void: for i in n: await m.get_tree().process_frame
func shot(n: String, wait := 3) -> void:
	await frames(wait); m.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, n]); print("img ", n)
func want(n: String) -> bool: var o := OS.get_environment("ONLY"); return o == "" or n in o.split(",")

func _shots() -> void:
	Store.d.first = false; Store.d.cash = 48250; Store.d.name = "Willian"
	if OS.get_environment("LG") != "": Store.d.set.lang = OS.get_environment("LG")
	if want("home"): m.home(); await shot("home", 6)
	if want("quick"): m.scr.quick(); await shot("quick")
	if want("esp"):
		m.scr._spec = true; Store.d.cups = {}; m.scr.quick(); await shot("esp0"); Store.d.cups = {"0": 1, "1": 3}; m.scr.quick(); await shot("esp1"); m.scr._cup = 0; m.scr.cups(); await shot("esp2"); m.scr._cup = 1; m.scr.cups(); await shot("esp3")
		m.scr._after({cfg = {mode = "cup", cup = 0}}, {cup_place = 1, cup_prize = 9000, worlds = [70, 71], final = [{id = 9, name = "Willian", pts = 62, c = "#e8202e"}, {id = 1, name = "Nina", pts = 51, c = "#ff3da6"}]}); await shot("esp4"); m.scr._spec = false
	if want("cups"):
		Store.d.run = {cup = 0, round = 2, pts = [24, 18, 9, 21, 12, 7, 15, 5, 3, 27]}; m.scr.cups(); await shot("cups"); m.scr.standings_screen(); await shot("standings"); Store.d.run = {}; m.scr._cup = 3; m.scr.cups(); await shot("cups_lock")
	if want("garage"):
		for t in ["Carros", "Peças", "Pneus", "Pintura", "Aerofólio", "Piloto"]:
			m.gar.tab = t; m.gar.show(); m.gar.pick = "cometa" if t == "Carros" else "faisca"; m.gar.draw()
			await shot("garage_" + str(["Carros", "Peças", "Pneus", "Pintura", "Aerofólio", "Piloto"].find(t)), 5)
	if want("names"): m.scr.names(); await shot("names")
	if want("goals"): m.scr.goals(); await shot("goals")
	if want("settings"):
		for t in ["Gráficos", "Áudio", "Controles", "Jogabilidade", "Sistema"]: m.scr._tab = t; m.scr.settings(); await shot("set_" + str(["Gráficos", "Áudio", "Controles", "Jogabilidade", "Sistema"].find(t)))
		m.scr.layout_editor(); await shot("layout")
	if want("welcome"): m.scr.welcome(); m.update_ready = false; m._found(true); await shot("welcome"); m.scr.close_dialog()
	if want("pad"):
		Pad._names[0] = ["Xbox Wireless Controller", "xx"]; _press(JOY_BUTTON_DPAD_DOWN, true); await frames(1); _press(JOY_BUTTON_DPAD_DOWN, false); m.scr._tab = "Controles"; m.scr.settings(); await shot("pad_card", 6); m.scr.pad_screen(); await frames(3); _axis(5, .7); await shot("pad", 4); _axis(5, 0); m.scr._pad_ask("drift", "Derrapar"); await shot("pad_ask", 4); m.scr.close_dialog()
	if want("layout"): m.scr.layout_editor(); await shot("layout")
	if want("melao"):
		m.launch({mode = "quick", track = 7, laps = 4, diff = 1, tier = 2.0})
		while m.race == null or not m.race.is_processing(): await frames(1)
		var r: Race = m.race; r.demo = true; r.sim.autopilot = true
		while r.sim.time < 14.0: r.sim.step(); r.sim.events.clear()
		r.sim.shots.clear(); r.me.item = "oleo"; r.me.item_n = 1; r.cam_yaw = r.me.yaw; await frames(2)
		var n := 0
		r.sim.oils.append({pos = r.me.pos + r.me.fwd() * 7.0 - r.me.side() * 4.6, by = 9, age = 5.0, id = 77})
		for k in ["melao_verde", "melao_amarelo", "melao_azul"]: r.sim._fire(r.me, k, r.me.vel, 9.0); r.sim.shots[-1].pos += r.me.fwd() * 5.0 + r.me.side() * (n - 1) * 2.4; r.sim.shots[-1].life = 9.0; n += 1
		r._entities(); r.view.update_view(r.sim, 1.0, .01, r.cam.global_position); r.set_process(false); await shot("melao", 2)
	if want("race"):
		for q in (OS.get_environment("TR") if OS.get_environment("TR") != "" else "0").split(","):
			var i := int(q); m.scr._track = i; m.launch({mode = "quick", track = i, laps = 4, diff = 2, tier = 4.0}); await frames(1); await shot("load_%d" % i, 1)
			while m.race == null or not m.race.is_processing(): await frames(1)
			var r: Race = m.race; r.demo = true; r.sim.autopilot = true; r.me.item = "melao_amarelo"; r.me.item_n = 1; await shot("race_%d_a" % i, 2)
			for t in (OS.get_environment("AT") if OS.get_environment("AT") != "" else "2,14,30").split(","):
				while r.sim.time < float(t): r.sim.step()
				r.sim.events.clear(); r.cam_yaw = r.me.yaw; await shot("race_%d_%s" % [i, t], 4); print("desenho: %d chamadas, %d mil triângulos" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
			if want("pause"): r.pause(); await shot("pause"); r.resume()
			if want("results"):
				while not r.me.done: r.sim.step(); r.sim.events.clear()
				r._finish(); await shot("results", 8)
				m.scr._after({cfg = {mode = "cup", cup = 0}}, {cup_place = 1, cup_prize = 9000, final = [{id = 9, name = "Willian", pts = 62, c = "#e8202e"}, {id = 1, name = "Nina", pts = 51, c = "#ff3da6"}]}); await shot("cupend")

func _press(b: int, on: bool, dev := 0) -> void: var e := InputEventJoypadButton.new(); e.device = dev; e.button_index = b as JoyButton; e.pressed = on; Input.parse_input_event(e)
func _axis(a: int, v: float) -> void: var e := InputEventJoypadMotion.new(); e.device = 0; e.axis = a as JoyAxis; e.axis_value = v; Input.parse_input_event(e)
func _tap(b: int) -> void: _press(b, true); await frames(2); _press(b, false); await frames(2)
func _pad() -> void:
	Store.d.first = false; m.home(); await frames(2); ok(not Pad.active, "sem controle, nada muda")
	await _tap(JOY_BUTTON_DPAD_DOWN); await frames(3); var a := m.get_viewport().gui_get_focus_owner(); ok(Pad.active and a != null, "controle ativa a seleção no menu")
	await _tap(JOY_BUTTON_DPAD_DOWN); var b := m.get_viewport().gui_get_focus_owner(); ok(b != null and a != b, "direcional anda pelo menu")
	m.scr._tab = "Controles"; m.scr.settings(); await frames(4); m.scr.pad_screen(); await frames(4); ok(m.cur == "pad", "tela de botões do controle abre")
	# troca: item passa para R1 (que era da derrapagem) e a derrapagem herda o A
	m.scr._pad_ask("item", "Usar item"); await frames(30); await _tap(JOY_BUTTON_RIGHT_SHOULDER); await frames(3); ok(Pad.binds().item == "b:10" and Pad.binds().drift == "b:0", "botão trocado sem repetir função"); m.scr.close_dialog()
	m.scr._pad_ask("gas", "Acelerar"); await frames(30); _axis(5, .9); await frames(3); _axis(5, 0.0); ok(Pad.binds().gas == "a:5:+", "gatilho aceito como botão"); m.scr.close_dialog()
	await _tap(JOY_BUTTON_B); await frames(20); ok(m.cur == "settings", "B volta de tela")
	m.launch({mode = "quick", track = 0, laps = 4, diff = 1, tier = 0.0}); await frames(3)
	while m.race == null or not m.race.is_processing(): await frames(1)
	var r: Race = m.race
	while r.sim.time < .5: await frames(1)
	_axis(5, 1.0); await frames(60); var v := r.me.speed(); ok(v > 8.0, "gatilho acelera (%.0f m/s)" % v); _axis(0, 1.0); var y := r.me.yaw; await frames(15); ok(angle_difference(y, r.me.yaw) < -.05, "analógico vira à direita"); _axis(0, 0.0)
	r.me.item = "turbo"; r.me.item_n = 1; r.me.spin_t = 0.0; await _tap(JOY_BUTTON_RIGHT_SHOULDER); ok(r.me.item == "", "botão configurado usa o item")
	await _tap(JOY_BUTTON_START); ok(r.paused, "Start pausa"); await _tap(JOY_BUTTON_START); ok(not r.paused, "Start retoma")
	Pad._conn(0, false); await frames(2); ok(r.paused and not Pad.active, "controle desconectado pausa a corrida"); r.resume(); m.leave_race(); Store.clear_race(); m.home(); await frames(2)
	m.scr.welcome(); m._found(true); await frames(2); ok(m.scr._dlg.get_parent() == m.top and m.top.layer > m.ui.layer, "aviso fica à frente mesmo com o menu redesenhado"); m.scr.close_dialog()
## PART=equilibrio D=0..3: colocação de um piloto mediano com carro compatível em cada copa.
func _balance() -> void:
	var d := int(OS.get_environment("D")); var n0 := maxi(1, int(OS.get_environment("N")))
	for q in [[0, "faisca", {}, "rua"], [2, "faisca", {motor = 2, turbo = 1, susp = 1, cambio = 1, aero = 1}, "esporte"], [5, "trovao", {motor = 2, turbo = 2, susp = 2, cambio = 2, freio = 1, aero = 2, dif = 2, chassi = 1}, "esporte"], [9, "imperador", {motor = 4, turbo = 4, susp = 4, cambio = 4, freio = 3, aero = 4, dif = 3, chassi = 3}, "corrida"]]:
		var pl := []
		for n in n0:
			var tr: int = Data.cup_track(int(q[0] * 14 / 9.0), n); Store.d.cur = q[1]; Store.d.cars[q[1]] = {parts = q[2], tyre = q[3], tyres = [], look = CarView.default_look(), own = {}}
			var s := Sim.new(); s.setup(Track.make(tr), Race.grid({mode = "cup", track = tr, laps = 4, diff = d, tier = float(q[0])}), 4, d, n); s.autopilot = true; var h := s.human(); h.style = {bold = .5, atk = .5, curve = .7}
			while not h.done and s.time < 300.0: s.step(); s.events.clear()
			pl.append(h.place)
		print("dif ", d, " copa ", q[0] + 1, " ", q[1], " -> ", pl)
func _tests() -> void:
	if OS.get_environment("PART") == "equilibrio": _balance(); return
	if OS.get_environment("PART") != "pistas": await _rules()
	if OS.get_environment("PART") != "regras": _tracks()
func _rules() -> void:
	# salvamento e recuperação
	Store.d = Store.fresh(); Store.d.cash = 777; Store.save(); Store.d.cash = 888; Store.save(); ok(Store._read(Store.MAIN).cash == 888 and Store._read(Store.BACK).cash == 777, "progresso gravado com cópia de segurança")
	var f := FileAccess.open(Store.MAIN, FileAccess.WRITE); f.store_string("lixo"); f.close(); Store.d = Store.fresh(); Store._ready(); ok(int(Store.d.cash) == 777 and Store.recovered, "arquivo danificado volta para a cópia")
	# economia e desbloqueio
	Store.d = Store.fresh(); ok(Store.d.tracks == [0, 1], "2 pistas abertas no início"); ok(Store.open_by(0, 1) == [] and Store.open_by(1, 4) == [] and Store.open_by(1, 3) == [2] and Store.open_by(2, 2) == [3], "pódio abre a pista seguinte, 4º lugar não")
	for i in Data.count(): Store.open_by(i, 1)
	ok(Store.d.tracks.size() == 70 and Data.TRACKS.size() == 70 and Data.THEMES.size() == 20 and Data.CUPS.size() == 15 and Data.CARS.size() == 12 and Data.PARTS.size() == 8, "70 pistas, 20 ambientes, 15 copas, 12 carros, 8 peças"); var used := {}; var th := {}
	for c in Data.CUPS.size():
		for k in Data.ROUNDS: used[Data.cup_track(c, k)] = true
	for i in Data.TRACKS.size(): th[Data.TRACKS[i][1]] = true
	ok(used.size() == 70 and th.size() == 20, "as copas passam pelas 70 pistas e todo ambiente tem pista"); Store.d.cups = {}; ok(Store.cup_open(0) and not Store.cup_open(1), "segunda copa fechada no início"); Store.d.cups["0"] = 3; ok(Store.cup_open(1) and not Store.cup_open(2), "pódio na copa abre a seguinte")
	# pistas especiais: só o título da copa abre, duas por copa; jogo rápido e pódio não abrem nenhuma
	Store.d = Store.fresh(); for i in Data.count(): Store.open_by(i, 1)
	ok(Data.count() == 100 and Data.BASE == 70 and range(70, 100).all(func(i): return not Store.has_track(i)) and Store.open_count() == 70, "vencer tudo no jogo rápido não abre pista especial")
	var all_p := {}; for c in Data.CUPS.size(): for i in Data.prizes(c): all_p[i] = c; ok(Data.cup_of(i) == c, "pista especial %d é da copa %d" % [i, c]) if c % 7 == 0 else null
	ok(all_p.size() == 30, "as 15 copas dão as 30 pistas especiais")
	Store.d.cups["3"] = 2; ok(not Store.has_track(76) and not Store.has_track(77), "2º lugar na copa não abre"); Store.d.cups["3"] = 1; ok(Store.has_track(76) and Store.has_track(77) and not Store.has_track(78) and Store.open_count() == 72, "título da copa abre as duas dela, inclusive títulos antigos")
	# cada mundo: três acontecimentos, sons, música e modelos que existem
	var mus := {}; var nm := {}
	for i in range(70, 100):
		var w0: Dictionary = Data.theme(Data.track(i).theme); var miss := []; var snd := [w0.bed]
		for e in w0.events: snd.append(e.get("s", w0.bed)); nm[e.n] = 1
		for cl in w0.get("calls", []): snd.append(cl if cl is String else cl[0])
		for sn in snd: if not ResourceLoader.exists("res://assets/audio/%s.ogg" % sn): miss.append(sn)
		for lf in w0.life: if not Models.has(lf[0]): miss.append(lf[0])
		for e in w0.events: if e.has("m") and not Models.has(e.m): miss.append(e.m)
		ok(w0.events.size() == 3 and miss.is_empty(), "mundo %s completo %s" % [Data.track(i).name, miss])
		var mp2 := UI.raw_map(Track.make(i)); ok(mp2.pts.size() == Screens.trk(i).pts.size() and absf(mp2.len - Screens.trk(i).len) < 1.0, "mapa do mundo %d confere" % (i + 1))
	for fq in [[70, 85.0, 70.0, 24.0], [71, 65.0, 25.0, 22.0], [89, 65.0, 40.0, 15.0], [91, 75.0, 70.0, 40.0], [97, 55.0, 30.0, 20.0]]:
		var fv := TrackView.new(); m.add_child(fv); fv.build(Track.make(fq[0]), 2); var fm := Forest.measure(fv); var hid := 0
		for st in fv.life.sets: if st.kind == "anda": hid += st.it.filter(func(x): return x.c == Vector3.INF).size()
		fv.free(); ok(fm.lados > fq[1] and fm.dossel > fq[2] and fm.media > fq[3] and hid == 0, "%s na mata: %.0f%% da volta entre árvores altas, %.0f%% sob o dossel, altura típica %.0f m, maior %.0f m, bichos sem lugar %d" % [Data.track(fq[0]).name, fm.lados, fm.dossel, fm.media, fm.maior, hid])
	ok(nm.size() == 90, "90 acontecimentos diferentes"); Store.d = Store.fresh(); Store.d.cups["0"] = 3
	var wet := [0, 0, 0]
	for i in Data.TRACKS.size():
		for key in range(1, 40): var sk := Data.sky(i, key); wet[0] += int(sk.rain); wet[1] += int(sk.night); wet[2] += int(sk.rain and Data.THEMES[Data.TRACKS[i][1]].surf == "areia")
	ok(wet[0] > 400 and wet[1] > 800 and wet[2] == 0, "chuva e noite sorteadas, nunca chuva na areia %s" % [wet])
	for i in Data.TRACKS.size(): var mp := UI.raw_map(Track.make(i)); ok(mp.pts.size() == Screens.trk(i).pts.size() and absf(mp.len - Screens.trk(i).len) < 1.0, "mapa pronto da pista %d confere" % (i + 1)) if i % 7 == 0 else null
	# progresso da 1.5.0
	Store.d = Store.fresh(); Store.d.erase("v16"); Store.d.tracks = range(10); Store.d.res = {"0": {place = 2}, "1": {place = 1, best = 31.5}, "4": {place = 3}, "6": {place = 7}}; Store.d.cups = {"3": 1}; Store.d.run = {cup = 3, round = 2, pts = [0, 0, 0, 0, 0, 0, 0, 0, 0, 27]}; Store._to_16()
	ok(Store.res(6).place == 3 and Store.res(1).best == 31.5 and Store.has_track(7) and Store.has_track(2) and not Store.has_track(8) and not Store.has_track(4) and Store.d.cups == {"4": 1} and int(Store.d.run.cup) == 4, "progresso da 1.5.0 convertido %s" % [Store.d.tracks])
	# campeonato inteiro
	Store.d = Store.fresh(); Store.d.run = {cup = 0, round = 0, pts = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]}; var o := {}
	for k in 8:
		var order := [{id = 9}] + range(9).map(func(i): return {id = i}); o = m.settle({order = order, me = {place = 1, t = 100.0, best = 40.0 - k, coins = 10, over = 5, hits = 1, taken = 0, minis = 2, top = 190.0}, cfg = {mode = "cup", cup = 0, round = k, track = k, laps = 4, diff = 1, tier = 0.0}})
	ok(o.get("cup_place", 0) == 1 and o.final[0].pts == 120 and Store.d.run.is_empty() and Store.d.stats.cups == 1, "oito vitórias dão o título com 120 pontos"); ok(Store.cup_open(1) and Store.d.tracks == [0, 1], "torneio abre a copa seguinte e nenhuma pista do jogo rápido")
	var qk := func(t: int, pl: int): return m.settle({order = [{id = 9}], me = {place = pl, t = 90.0, best = 0.0, coins = 0, over = 0, hits = 0, taken = 1, minis = 0, top = 1.0}, cfg = {mode = "quick", track = t, laps = 4, diff = 1, tier = 0.0}})
	qk.call(1, 4); ok(Store.d.tracks == [0, 1], "4º no jogo rápido não abre"); qk.call(1, 3); ok(Store.d.tracks == [0, 1, 2], "3º no jogo rápido abre só a seguinte"); qk.call(2, 1); ok(Store.d.tracks == [0, 1, 2, 3], "uma a uma")
	# dificuldade fixa: rivais da última copa com o nível da primeira
	var fx := Race.grid({mode = "cup", track = 69, laps = 4, diff = 1, tier = 0.0}); var gr := Race.grid({mode = "cup", track = 69, laps = 4, diff = 1, tier = 9.0}); ok(range(9).all(func(q): return int(fx[q].parts.motor) <= 1 and int(gr[q].parts.motor) >= 3), "nível inicial até o fim mantém os rivais da primeira copa")
	Store.d.run = {}; var lone: Dictionary = m.settle({order = [{id = 9}], me = {place = 2, t = 90.0, best = 0.0, coins = 0, over = 0, hits = 0, taken = 1, minis = 0, top = 1.0}, cfg = {mode = "cup", cup = 0, round = 0, track = 0, laps = 4, diff = 1, tier = 0.0}}); ok(lone.total > 0 and not lone.has("pts"), "corrida de copa abandonada não quebra o resultado")
	# compra e efeito das peças
	var a := Data.stats("faisca", {}); var b := Data.stats("faisca", {motor = 5, turbo = 4, susp = 4, cambio = 4, freio = 3, aero = 4, dif = 4, chassi = 4}, "corrida"); for pk in Data.PARTS: ok(str(Data.stats("faisca", {pk: 1})) != str(a), "peça %s muda o carro" % pk)
	ok(b.vmax > a.vmax + 15 and b.acc > a.acc + 3 and b.turn > a.turn and b.brake > a.brake and b.grip[0] > a.grip[0], "peças mudam o desempenho")
	Store.d.cash = 100; ok(not Store.spend(101) and Store.spend(100) and int(Store.d.cash) == 0, "compra exige saldo")
	# corrida interrompida: a restaurada segue igual à original
	var cfg := {mode = "quick", track = 9, laps = 4, diff = 2, tier = 3.0}; var t := Track.make(9); var s := Sim.new(); s.setup(t, Race.grid(cfg), 4, 2, 99); s.autopilot = true
	while s.time < 40.0: s.step(); s.events.clear()
	Store.save_race({ver = 2, cfg = cfg, sim = s.save()}); var l := Store.load_race(); ok(not l.is_empty(), "corrida salva"); var z := Sim.new(); z.restore(Track.make(9), l.sim); z.autopilot = true
	for i in 1200: s.step(); z.step(); s.events.clear(); z.events.clear()
	var same := true
	for i in 10: if s.karts[i].pos.distance_to(z.karts[i].pos) > .01 or s.karts[i].place != z.karts[i].place or s.karts[i].coins != z.karts[i].coins: same = false
	ok(same and absf(s.time - z.time) < .001, "corrida retomada segue idêntica por mais 20 s")
	var old: Dictionary = l.sim.duplicate(true); old.karts[0].item = "casco_vermelho"; var zz := Sim.new(); zz.restore(Track.make(9), old); ok(zz.karts[0].item == "melao_amarelo", "corrida salva antes dos melões ainda abre")
	Store.save_race({ver = 2, cfg = cfg, sim = s.save()}); f = FileAccess.open(Store.RACE[1 - Store._slot], FileAccess.READ_WRITE); f.seek(200); f.store_32(0xDEAD); f.close(); ok(absf(Store.load_race().sim.time - l.sim.time) < .01, "corrida danificada usa a gravação anterior"); Store.clear_race(); ok(Store.load_race().is_empty(), "corrida apagada ao terminar")
	# pausa congela tudo
	m.launch(cfg)
	while m.race == null or not m.race.is_processing(): await frames(1)
	await frames(20); var r: Race = m.race; r.pause(); var tt := r.sim.time; var pp := r.sim.karts[0].pos; await frames(30); ok(r.sim.time == tt and r.sim.karts[0].pos == pp, "pausa congela cronômetro e adversários"); r.resume(); await frames(20); ok(r.sim.time > tt, "corrida volta depois da pausa"); m.leave_race()
	# itens
	for it in Data.ITEMS:
		var q := Sim.new(); q.setup(Track.make(0), Race.grid({mode = "quick", track = 0, laps = 4, diff = 1, tier = 0.0}), 4, 1, 3); q.autopilot = true
		while q.time < 12.0: q.step(); q.events.clear()
		var me := q.human(); me.item = it; me.item_n = 1; me.roul_t = 0.0; me.spin_t = 0.0; me.in_steer = 0; q.use_item(me); var seen := {}; var was_shield := me.shield_t > 5.0; var was_mag := me.magnet_t > 5.0; var was_boost := me.boost_t > 1.0
		if it == "melao_azul": q.shots[-1].seen = true     # sem isto o líder às vezes escapa pulando
		if it == "oleo": seen.gone = int(q.oils.size() > 0)
		for i in 2400:
			if i > 60 and seen.has({melao_azul = "boom", bomba = "boom", raio = "zap", turbo = "use", mega = "use", escudo = "use", ima = "use"}.get(it, "gone")): break
			q.step()
			for e in q.events: seen[e.t] = seen.get(e.t, 0) + 1
			q.events.clear()
		var need: String = {melao_verde = "gone", melao_verde3 = "gone", melao_amarelo = "gone", melao_azul = "boom", caveira = "gone", oleo = "gone", bomba = "boom", raio = "zap"}.get(it, "use")
		ok(seen.has("use") and seen.get(need, 0) > 0 and (it != "escudo" or was_shield) and (it != "ima" or was_mag) and (not it in ["turbo", "mega"] or was_boost), "item %s funciona (%s)" % [it, need])
	# garagem: carro comprado não substitui o anterior, e cada um guarda as próprias peças
	var keep: Dictionary = Store.d.duplicate(true); Store.d.cash = 999999; Store.d.cars = {faisca = {parts = {motor = 2}, tyre = "rua", tyres = ["rua"], look = CarView.default_look(), own = {}}}; Store.d.cur = "faisca"
	for id in ["zangao", "duna"]: Store.d.cars[id] = {parts = {}, tyre = "rua", tyres = ["rua"], look = CarView.default_look(), own = {}}; Store.d.cur = id
	Store.save(); var bk = Store._read(Store.MAIN); ok(bk.cars.size() == 3 and bk.cur == "duna", "carros comprados ficam todos na garagem")
	Store.d.cur = "faisca"; ok(int(Store.car().parts.motor) == 2, "carro antigo volta com as peças dele"); Store.d = keep; Store.save()
	# registro de falha
	Store.mark("montando teste"); Store._check_crash(); ok("montando teste" in Store.crashed and "montando teste" in Store.report(), "fechamento inesperado fica registrado")
	Store.mark("x"); Store.mark(""); Store._check_crash(); ok(Store.crashed == "", "saída normal não conta como falha")
	# caixas: itens variados, sem o líder receber melão azul ou raio, e a lista sobrevive ao salvamento
	var zi := Sim.new(); zi.time = 60.0; zi.rng.seed = 9; var types := 0; var bad_it := false
	for n in 200:
		var ki := Kart.new(); ki.place = 9; var got_it := {}
		for q in 10: got_it[zi._roll(ki)] = 1
		types += got_it.size(); ki.place = 1
		if zi._roll(ki) in ["melao_azul", "raio", "melao_amarelo"]: bad_it = true
	ok(types / 200.0 > 7.0 and not bad_it, "itens variados: %.1f tipos em 10 caixas" % (types / 200.0))
	# avaliação do aparelho: sobe enquanto aguenta, desce se não aguenta, e não grava nada sem aceite
	var flat := func(f: float): var qt := []; qt.resize(200); qt.fill(1.0 / f); return qt
	for q in [[[200, 190, 150, 124, 121, 70], 120.0, 5, 60], [[200, 190, 150, 124, 121, 40], 120.0, 4, 120], [[200, 190, 95, 50, 40, 30], 90.0, 2, 90], [[70, 61, 45, 30, 20, 10], 60.0, 1, 60], [[40, 30, 20, 10, 9, 8], 60.0, 0, 30]]:
		var rr := {}; var li := 2; var up := 1
		while li >= 0 and li < 6:
			rr[li] = Bench.score(flat.call(float(q[0][li])))
			if rr.size() == 1 and not rr[li].ok: up = -1
			if (up > 0 and not rr[li].ok) or (up < 0 and rr[li].ok): break
			li += up
		var p := Bench.pick(rr, q[1]); ok(p.level == q[2] and p.set.fps == q[3], "avaliação %s a %d Hz: nível %d, %d FPS" % [q[0], q[1], p.level, p.set.fps])
	ok(Bench.ceiling(3.0, -1)[0] == 2 and Bench.ceiling(8.0, -1)[0] == 5 and Bench.ceiling(8.0, 2)[0] == 2 and Bench.ceiling(8.0, 0)[0] == 0, "teto por memória e por fechamento")
	var keep_set: Dictionary = Store.d.set.duplicate(true); var got_r := [null]; var bt := Bench.new(); m.add_child(bt)
	bt.fake = func(i): return flat.call([200, 190, 100, 30, 20, 10][i])
	bt.done.connect(func(x): got_r[0] = x); bt.begin(m); await frames(3)
	ok(got_r[0] != null and got_r[0].level == 2 and Store.d.set == keep_set and Store.trial.is_empty(), "avaliar não muda as opções"); m.scr._apply_rec(got_r[0].set); ok(int(Store.opt("gfx")) == 1, "aceitar aplica a recomendação"); Store.d.set = keep_set; Store.apply(); m.home(); await frames(2)
	# pneu automático: o melhor entre os comprados, em toda pista e clima; no manual, o escolhido
	var kd: Dictionary = Store.d.duplicate(true); var seen_ty := {}; var bad_ty := 0; Store.d.set.auto_tyre = true
	for own_ty in [["rua"], ["rua", "corrida"], ["rua", "esporte", "corrida", "chuva", "terra", "gelo"]]:
		Store.car().tyres = own_ty; Store.car().tyre = "rua"
		for ti in 70:
			for rn in [false, true]:
				var sk2 := {night = false, rain = rn and Data.surf(ti, {}) != "areia"}; var id2: String = Store.tyre_for(ti, sk2); seen_ty[id2] = 1
				if not id2 in own_ty: bad_ty += 1
				for o2 in own_ty: if Data.grip(o2, Data.surf(ti, sk2), sk2.rain) > Data.grip(id2, Data.surf(ti, sk2), sk2.rain) + .002: bad_ty += 1
	ok(bad_ty == 0 and seen_ty.has("corrida") and seen_ty.has("chuva") and seen_ty.has("terra") and seen_ty.has("gelo"), "pneu automático é sempre o melhor dos comprados %s" % [seen_ty.keys()])
	var gr_ty := Race.grid({mode = "quick", track = 0, laps = 3, diff = 1, tier = 0.0, sky = {night = false, rain = true}}); ok(gr_ty[9].tyre == "chuva", "corrida usa o pneu automático"); Store.d.set.auto_tyre = false; ok(Store.tyre_for(0, {rain = true}) == "rua", "no manual vale o escolhido"); Store.d = kd
	# caveira: acerta o próximo carro de qualquer distância, na pista com ponte, mesmo pulando; em 1º vai no 2º; escudo segura
	for q in [[0, 5, false, false], [5, 5, false, false], [58, 9, false, false], [0, 1, false, false], [33, 4, false, true]]:
		var z2 := Sim.new(); z2.setup(Track.make(q[0]), Race.grid({mode = "quick", track = q[0], laps = 4, diff = 1, tier = 2.0}), 4, 1, 3); z2.autopilot = true
		while z2.time < 14.0: z2.step(); z2.events.clear()
		var P2 := z2.track.main; var by: Kart = null; var t2: Kart = null
		for k in z2.karts: k.item = ""; k.roul_t = 0.0; if k.place == q[1]: by = k
		for k in z2.karts: if k.place == (q[1] - 1 if q[1] > 1 else 2): t2 = k
		for bx in z2.box_t.size(): z2.box_t[bx] = 99.0
		z2.shots.clear()
		# põe o alvo a 40% da volta de distância
		var far := P2.wrapi_(by.idx + int(P2.n * .4) * (1 if q[1] > 1 else -1)); t2.pos = P2.at(far, 0.0); t2.idx = far; t2.pid = 0; t2.s = far * Track.DS; t2.yaw = P2.yaw(far); t2.vel = t2.fwd() * 40.0; t2.inv_t = 0.0; t2.spin_t = 0.0; t2.shield_t = 99.0 if q[3] else 0.0
		var was := t2.taken; by.item = "caveira"; by.item_n = 1; by.spin_t = 0.0; z2.use_item(by); z2.shots[-1].seen = true; var got := ""; var t0 := z2.time
		while z2.time < t0 + 30.0 and got == "":
			if q[2]: t2.jump_q = .1
			z2.step()
			for e in z2.events: if e.k == t2 and e.t in ["hit", "block"]: got = e.t
			z2.events.clear()
		ok(got == ("block" if q[3] else "hit"), "caveira do %dº na pista %d: %s em %.1f s" % [q[1], q[0] + 1, got, z2.time - t0])
	# poça de óleo: roda dois carros e some; banana de corrida antiga vira óleo
	var w := Sim.new(); w.setup(Track.make(0), Race.grid({mode = "quick", track = 0, laps = 4, diff = 1, tier = 0.0}), 4, 1, 3); w.time = 5.0; var hits := 0
	w.oils.append({pos = w.karts[0].pos, by = 9, age = 2.0, id = 1})
	for i in 3:
		for k in w.karts: k.pos = w.karts[0].pos + Vector3(60, 0, 60)
		w.karts[i].pos = w.oils[0].pos if w.oils.size() else Vector3.ZERO; w.karts[i].inv_t = 0.0; w._things(); hits += int(w.karts[i].spin_t > 0.0)
	ok(hits == 2 and w.oils.is_empty(), "óleo derruba dois carros e some"); ok(Data.item_id("banana") == "oleo", "banana de corrida salva vira óleo")
	var rel := Updater.parse_release({tag_name = "v1.2.0-29712345", assets = [{name = "Crazy-Cart.apk", browser_download_url = "https://x/a.apk"}]}); ok(rel.code == 29712345 and rel.url != "" and rel.name == "v1.2.0", "leitura da Release")
	await _pad()
	await _jump_and_reverse()
	# telas em todos os idiomas, sem erro
	for lg in ["pt", "en", "es"]:
		Store.d.set.lang = lg
		for fn in [m.home, func(): m.scr._spec = true; Store.d.cups = {}; m.scr.quick(), func(): Store.d.cups = {"0": 1}; m.scr.quick(), m.scr.cups, func(): m.scr._spec = false; m.scr.quick(), m.scr.cups, m.scr.names, m.scr.goals, m.scr.layout_editor, m.scr._help]: fn.call(); await frames(2)
		m.scr.close_dialog()
		for tb in Garage.TABS: m.gar.tab = tb[0]; m.gar.show(); await frames(2)
		for tb in ["Gráficos", "Áudio", "Controles", "Jogabilidade", "Sistema"]: m.scr._tab = tb; m.scr.settings(); await frames(2)
	Store.d.set.lang = "pt"; ok(true, "todas as telas abertas nos três idiomas")
func _tracks() -> void:
	var a := 0; var b := 99; var rg := OS.get_environment("R")
	if rg != "": a = int(rg.get_slice("-", 0)); b = int(rg.get_slice("-", 1))
	for i in range(a, b + 1):
		var info := Data.track(i); var sk := Data.sky(i, 7); var t := Track.make(i, sk); var tier := i * 9.0 / 69.0 if i < 70 else (i - 70) * 9.0 / 29.0; var s := Sim.new(); s.setup(t, Race.grid({mode = "cup", track = i, laps = info.laps, diff = 1, tier = tier, sky = sk}), info.laps, 1, 40 + i); s.autopilot = true; var c := {}; var laps := {}
		var maxd := 0.0
		while not s.over and s.time < 420.0:
			s.step()
			for e in s.events:
				c[e.t] = c.get(e.t, 0) + 1
				if e.t == "lap": laps[e.k.id] = laps.get(e.k.id, 0) + 1
			s.events.clear()
			for k in s.karts: maxd = maxf(maxd, absf(k.pos.y - t.ground(k.pos, k.pid, k.idx)))
		var o := s.karts.duplicate(); o.sort_custom(func(x, y): return x.place < y.place); var laps_ok := range(10).all(func(q): return laps.get(q, 0) == info.laps - 1)
		ok(s.finished == 10 and laps_ok and o[9].done_t < 260.0 and o[0].done_t > 95.0, "%2d %-22s %s %.0f a %.0f s, volta %.1f, muros %d, resgates %d, acertos %d, atalhos %d, salto %.1f m" % [i + 1, info.name, ("N" if sk.night else "D") + ("c" if sk.rain else "-") + ("P" if not t.bridge.is_empty() else " "), o[0].done_t, o[9].done_t, o[0].best, c.get("wall", 0), c.get("reset", 0), c.get("hit", 0), s.karts.filter(func(k): return k.want_cut).size(), maxd])

## Pulo sobre óleo, obstáculo e melão; o freio só reduz e nunca fica preso.
func _jump_and_reverse() -> void:
	for what in ["óleo", "obstáculo", "melão"]:
		var res := []
		for jump in [false, true]:
			var w := Sim.new(); w.setup(Track.make(0), Race.grid({mode = "quick", track = 0, laps = 4, diff = 0, tier = 0.0}), 4, 0, 3); w.time = 5.0; w.assist = false
			var me := w.human(); var P := w.track.main; w.karts = [me] as Array[Kart]; w.track = w.track; var i := 12
			me.id = 0; me.idx = i; me.pos = P.at(i, 0.0); me.pos.y = w.track.ground(me.pos, 0, i); me.yaw = P.yaw(i); me.vel = me.fwd() * 24.0; me.inv_t = 0.0; me.air = false; me.vy = 0.0
			w.track.boxes = []; w.box_t.clear(); w.track.obst = []; w.obst_t.clear(); w.track.movers = []; w.track.pads = []
			var spot: Vector3 = me.pos + me.fwd() * 9.0; spot.y = w.track.ground(spot, 0, i + 4); var smash := false
			if what == "óleo": w.oils.append({pos = spot, by = 0, age = 2.0, id = 1})
			elif what == "obstáculo": w.track.obst = [{pos = spot, r = .95, model = "", yaw = 0.0, i = i + int(9.0 / Track.DS), l = 0.0}]; w.obst_t.append(0.0)
			else: w.shots.append({kind = "melao_verde", pos = spot, vel = -me.fwd() * 8.0, vy = 0.0, by = 0, life = 9.0, pid = 0, idx = i + 4, tg = -1, b = 0, id = 5, age = 2.0})
			if jump: w.jump(me)
			for q in 50:
				me.in_gas = 1.0; w.step()
				for e in w.events: if e.t == "smash": smash = true
				w.events.clear()
			res.append(me.taken > 0 or smash)
		ok(res == [true, false], "pular evita %s (%s)" % [what, res])
	var old: Dictionary = Store.d.set.duplicate(true); Store.d.set.auto = true; Store.d.set.steer = 0
	var r := Race.new(); r.setup({mode = "quick", track = 0, laps = 3, diff = 0, tier = 0.0}); m.add_child(r); r.set_process(false); await frames(2); var h := r.hud; var me := r.me
	var run := func(t: float):
		for q in int(t * 60): r.time += 1.0 / 60; h.read_input(1.0 / 60); me.in_steer = 0.0; me.in_gas = h.gas_v; me.in_brake = h.brake_v; me.in_drift = false; r._assist(); r.sim.step(); r.sim.events.clear()
	var touch := func(i: int, z: String, on: bool): var e := InputEventScreenTouch.new(); e.index = i; e.pressed = on; e.position = h._zones[z][0]; h._input(e)
	while r.sim.time < 4.0: run.call(.1)
	run.call(3.0); var v0 := me.speed(); touch.call(0, "brake", true); run.call(1.0); ok(me.speed() < v0 - 8.0 and me.speed() > 5.0, "freio reduz e nunca dá ré (%.1f para %.1f m/s)" % [v0, me.speed()])
	touch.call(0, "brake", false); run.call(1.5); ok(me.speed() > 10.0, "soltou: volta a acelerar (%.1f m/s)" % me.speed())
	touch.call(0, "brake", true); run.call(6.0); ok(me.speed() > 15.0, "freio preso é ignorado (%.1f m/s)" % me.speed()); touch.call(0, "brake", false); run.call(.1)
	touch.call(1, "brake", true); run.call(.3); ok(h.brake, "depois disso o botão volta a funcionar"); touch.call(1, "brake", false)
	h._brk_lock = true; h._touch[7] = "brake"; run.call(1.0); ok(not h.brake, "freio que já vem ligado na largada não vale"); h._touch.clear()
	# pulo na hora certa escapa dos três perseguidores; cedo demais, não
	for it in ["melao_amarelo", "melao_azul", "caveira"]:
		for when in [.30, 1.1]:
			var esc := 0; var hits := 0
			for sd in 6:
				var z := Sim.new(); z.setup(Track.make(0), Race.grid({mode = "quick", track = 0, laps = 4, diff = 0, tier = 2.0}), 4, 0, sd); z.autopilot = true
				while z.time < 12.0: z.step(); z.events.clear()
				var hu := z.human(); var by: Kart = null
				for k in z.karts:
					k.item = ""; k.roul_t = 0.0; k.spin_t = 0.0; k.inv_t = 0.0; k.shield_t = 0.0
					if k != hu and by == null: by = k
				for k in z.karts: if k != hu and k != by: k.done = true; k.idx = z.track.main.wrapi_(hu.idx + z.track.main.n / 2); k.pos = z.track.main.at(k.idx, 0.0); k.pid = 0
				for b in z.box_t.size(): z.box_t[b] = 99.0
				for b in z.obst_t.size(): z.obst_t[b] = 99.0
				z.oils.clear(); z.shots.clear(); z.track.movers.clear(); hu.place = 1; by.place = 2; hu.prog = by.prog + 60.0; var at := z.track.main.wrapi_(hu.idx - int(38.0 / Track.DS)); by.pos = z.track.main.at(at, 0.0); by.idx = at; by.yaw = z.track.main.yaw(at); by.vel = by.fwd() * hu.speed()
				by.item = it; by.item_n = 1; z.use_item(by); var end := false; var t1 := z.time; var did := false
				while z.time < t1 + 8.0 and not end:
					if not did and not z.shots.is_empty() and z.eta(z.shots[0], hu) < when: did = true; z.jump(hu)
					z.step()
					for e in z.events:
						if e.k == hu and e.t == "dodge": esc += 1; end = true
						elif e.k == hu and e.t == "hit": hits += 1; end = true
					z.events.clear()
			ok(esc >= 5 if when < 1.0 else hits >= 5, "%s, pulo a %.2f s: escapou %d, acertado %d de 6" % [it, when, esc, hits])
	run.call(2.0); me.air = false; touch.call(0, "jump", true); run.call(.15); ok(me.air and r.sim.height(me) > .5, "botão de pular tira o carro do chão (%.2f m)" % r.sim.height(me)); touch.call(0, "jump", false)
	r.queue_free(); await frames(2); Store.d.set = old
