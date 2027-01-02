extends Node
## Navegação entre telas e regras de progressão. As telas ficam em screens_*.gd.
const V := preload("res://scripts/version.gd")
var ui := CanvasLayer.new()
var top := CanvasLayer.new()     # avisos: camada própria, sempre à frente das telas
var page: Control
var stage: Stage
var race: Race
var upd := Updater.new()
var back: Callable
var cur := ""
var update_ready := false
var scr: Screens
var gar: Garage

func _ready() -> void:
	Pad.main = self; process_mode = Node.PROCESS_MODE_ALWAYS; ui.layer = 5; add_child(ui); top.layer = 9; add_child(top); add_child(upd); scr = Screens.new(); scr.m = self; gar = Garage.new(); gar.m = self
	get_tree().root.size_changed.connect(_safe_pad)
	upd.status.connect(func(_t, has): _found(has))
	if "--selftest" in OS.get_cmdline_user_args() or "--shots" in OS.get_cmdline_user_args(): load("res://tools/check.gd").new().run(self); return
	_intro()

func _found(has: bool) -> void:
	if not has or update_ready: return
	update_ready = true
	if cur == "home": home()

func _intro() -> void:
	home()
	if OS.has_feature("mobile"): upd.check()
	if Store.recovered: scr.dialog(UI.L("Progresso recuperado"), UI.L("O arquivo principal estava danificado. O jogo voltou para a cópia de segurança mais recente."), [[UI.L("Certo"), func(): pass, "main"]])
	elif Store.d.first: scr.welcome()
	elif Store.crashed != "":
		var b := [[UI.L("Copiar relatório"), scr.copy_report, "dark"], [UI.L("Continuar"), func(): pass, "main"]]
		if int(Store.opt("gfx")) > 1: b.push_front([UI.L("Usar gráficos mais leves"), func(): Store.put("gfx", 1); Store.put("shadow", mini(1, int(Store.opt("shadow")))), "gold"])
		scr.dialog(UI.L("O jogo fechou sozinho"), UI.L("Seu progresso está salvo. Se acontecer de novo, copie o relatório e envie para quem mantém o jogo: ele diz em que ponto parou."), b)

func _notification(w: int) -> void: if w == NOTIFICATION_WM_GO_BACK_REQUEST: go_back()
## Parte da tela em que o controle navega; nulo durante a corrida.
func focus_scope() -> Control:
	if scr and scr._dlg and is_instance_valid(scr._dlg) and not scr._dlg.is_queued_for_deletion(): return scr._dlg
	if race: return race.pause_box if race.paused and is_instance_valid(race.pause_box) else null
	return page if page and not page.is_queued_for_deletion() and cur != "load" else null
var _back_t := 0
## Voltar do Android e botão B do controle. Alguns controles mandam os dois juntos: vale um só.
func go_back() -> void:
	if Pad.capturing() or Time.get_ticks_msec() - _back_t < 250: return
	_back_t = Time.get_ticks_msec()
	if true:
		if race:
			if race.paused: race.resume()
			elif not Pad.active: race.pause()
		elif scr and scr.close_dialog(): pass
		elif back.is_valid(): Audio.play("volta_menu"); back.call()
		else: scr.dialog(UI.L("Sair do jogo?"), "", [[UI.L("Sair"), func(): Store.save(); get_tree().quit(), "main"], [UI.L("Ficar"), func(): pass, "dark"]])

func want_stage(on: bool) -> void:
	if on and stage == null: stage = Stage.new(); add_child(stage); refresh_car(); Models.keep(stage)
	elif not on and stage: stage.queue_free(); stage = null
func refresh_car() -> void:
	if stage: var c := Store.car(); stage.show_car(Store.d.cur, c.look, Data.tyre(c.tyre).model)

func _safe_pad() -> Vector4:
	var s := Vector4(30, 18, 30, 20)
	if OS.has_feature("mobile"):
		var r := DisplayServer.get_display_safe_area(); var win := Vector2(DisplayServer.window_get_size()); var f := get_viewport().get_visible_rect().size.y / maxf(1.0, win.y); s = Vector4(maxf(30, r.position.x * f + 8), maxf(18, r.position.y * f), maxf(30, (win.x - r.end.x) * f + 8), maxf(20, (win.y - r.end.y) * f))
	if page and page.has_node("pad"):
		var p: MarginContainer = page.get_node("pad"); p.add_theme_constant_override("margin_left", int(s.x)); p.add_theme_constant_override("margin_top", int(s.y)); p.add_theme_constant_override("margin_right", int(s.z)); p.add_theme_constant_override("margin_bottom", int(s.w))
	return s
## Troca de tela: devolve a coluna onde o conteúdo entra.
func open(name: String, title: String, back_fn := Callable(), use_stage := false, music := "menu") -> VBoxContainer:
	if page: page.queue_free()
	cur = name; back = back_fn; want_stage(use_stage)
	if music != "": Audio.music(music)
	page = Control.new(); page.set_anchors_preset(Control.PRESET_FULL_RECT); page.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(page)
	if not use_stage:
		var bg := ColorRect.new(); bg.set_anchors_preset(Control.PRESET_FULL_RECT); var m := ShaderMaterial.new(); m.shader = load("res://shaders/menu_bg.gdshader"); bg.material = m; page.add_child(bg)
	var pad := MarginContainer.new(); pad.name = "pad"; pad.set_anchors_preset(Control.PRESET_FULL_RECT); pad.mouse_filter = Control.MOUSE_FILTER_IGNORE; page.add_child(pad); var v := UI.vb(12); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; pad.add_child(v); _safe_pad()
	if title != "":
		var h := UI.hb(16); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(h); var bb := UI.icon_btn("back", func(): Audio.play("volta_menu", .6); back.call()); bb.set_meta("back", true); h.add_child(bb); h.add_child(UI.grow(UI.title(title, 38))); h.add_child(wallet())
	pad.modulate.a = 0.0; create_tween().tween_property(pad, "modulate:a", 1.0, .16); return v
func wallet() -> Control:
	var l := UI.label(UI.money(int(Store.d.cash)), 28, UI.GOLD, UI.font_b); var p := UI.panel(UI.hb(8, [UI.pic("item_moeda", 32), l]), Color(UI.INK, .7), 8, 10); p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var f := func(): l.text = UI.money(int(Store.d.cash))
	Store.changed.connect(f); l.tree_exiting.connect(func(): Store.changed.disconnect(f), CONNECT_ONE_SHOT); return p

func home() -> void: scr.home()

# ---------------------------------------------------------------- corridas
func part_tier() -> float:
	var c := Store.car(); var s := 0.0
	for p in c.parts: s += float(c.parts[p])
	var i := 0
	for q in Data.CARS.size(): if Data.CARS[q].id == Store.d.cur: i = q
	return clampf(s * .19 + i * .36, 0.0, 9.0)
func start_quick(track: int, laps: int) -> void: launch({mode = "quick", track = track, laps = laps, diff = int(Store.opt("diff")), tier = part_tier(), sky = Store.sky(track)})
func start_cup() -> void:
	var r: Dictionary = Store.d.run; var c := int(r.cup); var tr := Data.cup_track(c, int(r.round)); launch({mode = "cup", cup = c, round = int(r.round), track = tr, laps = Data.track(tr).laps, diff = int(r.get("diff", Store.opt("diff"))), tier = 0.0 if r.get("fixed", false) else c * 9.0 / (Data.CUPS.size() - 1), sky = Store.cup_sky(c, int(r.round))})
var _busy := false
func launch(cfg: Dictionary, saved := {}) -> void:
	if _busy: return                     # dois toques seguidos não podem montar duas corridas
	_busy = true; await scr.loading(cfg); want_stage(false)
	if race: race.queue_free(); await get_tree().process_frame
	var tag := "%s, pista %d (%s)" % [cfg.mode + (" corrida %d" % (int(cfg.round) + 1) if cfg.has("round") else ""), int(cfg.track) + 1, Data.track(cfg.track).name]; Store.mark("montando " + tag)
	race = Race.new(); race.setup(cfg, saved); race.process_mode = Node.PROCESS_MODE_PAUSABLE
	race.finished.connect(_done); race.restart.connect(func(): launch(cfg)); race.quit_menu.connect(func(): leave_race(); home())
	add_child(race); cur = "race"; back = Callable(); race.set_process(false)
	Store.session += 1; await race.prewarm(func(t): Store.mark("preparando %s de %s" % [t, tag])); _busy = false
	if race == null: return
	Store.mark("correndo " + tag)
	if page:
		var p := page; page = null; var t := create_tween(); t.tween_property(p, "modulate:a", 0.0, .3); t.tween_callback(p.queue_free)
	if race: race.set_process(true)
func leave_race() -> void:
	if race: race.queue_free(); race = null; Store.mark("")
func resume_saved() -> void:
	var s := Store.load_race()
	if s.is_empty(): home(); return
	await launch(s.cfg, s.sim)
	if race: race.pause()

## Prêmios, recordes, pontos e pistas abertas.
func settle(r: Dictionary) -> Dictionary:
	var c: Dictionary = r.cfg; var me: Dictionary = r.me; var st: Dictionary = Store.d.stats; var cup: bool = c.mode == "cup" and Store.d.run.has("pts"); var o := {lines = [], total = 0, open = [], goals = [], record = false}
	var mult: float = Data.CUPS[int(c.cup)][1] if cup else .45 * (1.0 + float(c.tier) * .10); mult *= [.85, 1.0, 1.15, 1.3][int(c.diff)]
	if not cup: mult *= clampf(float(c.laps) / 4.0, .3, 1.5)
	var add := func(t: String, v: int):
		if v > 0: o.lines.append([t, v]); o.total += v
	add.call(UI.L("Prêmio pela colocação"), int(Data.PRIZE[me.place - 1] * mult / 10.0) * 10); add.call(UI.L("Moedas (%d)") % me.coins, int(me.coins) * Data.COIN)
	add.call(UI.L("Ultrapassagens (%d)") % me.over, int(me.over) * 15); add.call(UI.L("Acertos com itens (%d)") % me.hits, int(me.hits) * 30)
	if int(me.taken) == 0: add.call(UI.L("Corrida limpa"), 250)
	var tr: Dictionary = Store.res(c.track).duplicate()
	if me.best > 0.0 and (float(tr.get("best", 0)) <= 0.0 or me.best < tr.best): 
		o.record = tr.has("best"); tr.best = me.best
		if o.record: add.call(UI.L("Recorde da volta"), 200)
	tr.place = mini(int(tr.get("place", 99)), me.place)
	if cup: tr.cup = mini(int(tr.get("cup", 99)), me.place)
	if c.mode == "quick": tr.quick = mini(int(tr.get("quick", 99)), me.place)
	Store.d.res[str(int(c.track))] = tr
	st.races += 1; st.wins += int(me.place == 1); st.podiums += int(me.place <= 3); st.coins += me.coins; st.overtakes += me.over; st.hits += me.hits; st.minis += me.minis; st.time += me.t; st.km += float(Screens.trk(c.track).len) * c.laps * .003; st.top = maxf(st.top, me.top)
	Store.earn(o.total); o.open = Store.open_by(int(c.track), me.place) if c.mode == "quick" else []   # torneio só abre copas
	if cup:
		var run: Dictionary = Store.d.run; o.pts = Data.POINTS[me.place - 1]
		for q in r.order: run.pts[int(q.id)] = int(run.pts[int(q.id)]) + Data.POINTS[r.order.find(q)]
		run.round = int(run.round) + 1
		if int(run.round) >= Data.ROUNDS:
			var rank := standings(); var pl := 1
			for i in rank.size(): if rank[i].id == 9: pl = i + 1
			var k := str(int(c.cup)); var first := int(Store.d.cups.get(k, 99)) > 1 and pl == 1; Store.d.cups[k] = mini(int(Store.d.cups.get(k, 99)), pl); o.cup_place = pl
			o.cup_prize = int([14000, 8500, 5500, 3200, 2400, 1600, 1200, 1000, 800, 600][pl - 1] * Data.CUPS[int(c.cup)][1] / 100.0) * 100; Store.earn(o.cup_prize)
			if first: st.cups += 1; o.worlds = Data.prizes(int(c.cup))
			o.final = rank; Store.d.run = {}
	o.goals = Store.check_goals(); Store.touch(); Store.save(); return o
func standings() -> Array:
	var run: Dictionary = Store.d.run; var a := []
	for i in 10: a.append({id = i, pts = int(run.pts[i]) if run.has("pts") else 0, name = str(Store.d.names[i]) if i < 9 else Store.d.name, c = UI.tag(Data.RIVALS[i] if i < 9 else Store.car().look)})
	a.sort_custom(func(x, y): return x.pts > y.pts if x.pts != y.pts else x.id > y.id); return a
func _done(r: Dictionary) -> void: var o := settle(r); leave_race(); Store.clear_race(); scr.results(r, o)
