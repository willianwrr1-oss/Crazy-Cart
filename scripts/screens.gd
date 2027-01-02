extends RefCounted
class_name Screens
## Menu, jogo rápido, torneio, competidores, objetivos, configurações, resultado e pódio.
var m: Node
var _dlg: Control
var _track := 0
var _laps := 4
var _cup := 0
var _tab := "Gráficos"
static var _tc := {}
static func trk(i: int) -> Dictionary:
	if _tc.is_empty():
		var l: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/mapas.json")); var pk := func(a: Array) -> PackedVector2Array:
			var o := PackedVector2Array()
			for q in range(0, a.size(), 2): o.append(Vector2(a[q], a[q + 1]))
			return o
		for k in l.size(): _tc[k] = {pts = pk.call(l[k].p), cuts = l[k].c.map(func(c): return pk.call(c)), len = float(l[k].l)}
	return _tc[i]
## Etiquetas de hora e clima.
static func _sky_chips(i: int, sk: Dictionary) -> Array:
	var n := Data.sky_name(i, sk); return [UI.chip(UI.L(n[0]), Color("#27356f") if sk.night else Color("#f2a516"), Color.WHITE if sk.night else UI.INK, 15), UI.chip(UI.L(n[1]), Color("#1d7fd0") if sk.rain else Color("#4a5470"), Color.WHITE, 15)]

# ---------------------------------------------------------------- avisos
func dialog(t: String, body: String, btns: Array, extra: Control = null) -> void:
	close_dialog(); _dlg = Control.new(); _dlg.set_anchors_preset(Control.PRESET_FULL_RECT); m.top.add_child(_dlg); var bg := ColorRect.new(); bg.color = Color(UI.INK, .94 if extra else .8); bg.set_anchors_preset(Control.PRESET_FULL_RECT); _dlg.add_child(bg)
	var c := CenterContainer.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); _dlg.add_child(c); var v := UI.vb(14); v.custom_minimum_size.x = 560; v.add_child(UI.title(t, 34, UI.GOLD))
	if body != "": var l := UI.wrap(UI.label(body, 21)); l.custom_minimum_size.x = 560; v.add_child(l)
	if extra: v.add_child(extra)
	var h := UI.hb(12); v.add_child(h)
	for b in btns: h.add_child(UI.grow(UI.button(b[0], func(): close_dialog(); b[1].call(), b[2], "", 22)))
	var pn := UI.panel(v, UI.PANEL, 26, 18, UI.LINE); c.add_child(pn)
	# com campo de texto, a janela sobe para o teclado não cobrir
	if extra and not extra.find_children("*", "LineEdit", true, false).is_empty(): c.remove_child(pn); c.queue_free(); pn.set_anchors_preset(Control.PRESET_CENTER_TOP); pn.grow_horizontal = Control.GROW_DIRECTION_BOTH; pn.offset_top = 22; _dlg.add_child(pn)
func close_dialog() -> bool:
	if _dlg and is_instance_valid(_dlg): _dlg.queue_free(); _dlg = null; return true
	return false
func welcome() -> void:
	var f := _field(Store.d.name, 14); var ex := UI.vb(10, [UI.label(UI.L("Como você quer aparecer nas corridas?"), 21), f, UI.wrap(UI.label(UI.L("Segure o botão de derrapagem nas curvas e solte para ganhar um miniturbo. Pegue as caixas para receber itens."), 19, UI.MUTED))])
	var go := func():
		Store.d.first = false; var n := f.text.strip_edges()
		if n != "": Store.d.name = n
		Store.touch(); m.home()
	dialog(UI.L("Bem-vindo ao Kart Racer"), "", [[UI.L("Começar"), go, "main"]], ex)
func _field(t: String, mx: int) -> LineEdit:
	var f := LineEdit.new(); f.text = t; f.max_length = mx; f.custom_minimum_size.y = 52; f.add_theme_font_override("font", UI.font_s); f.add_theme_font_size_override("font_size", 24); f.add_theme_stylebox_override("normal", UI.box(UI.INK, 10, UI.LINE, 2)); f.add_theme_stylebox_override("focus", UI.box(UI.INK, 10, UI.CYAN, 2)); f.select_all_on_focus = false; f.caret_column = t.length(); return f

# ---------------------------------------------------------------- menu principal
func home() -> void:
	var v: VBoxContainer = m.open("home", "", Callable(), true); m.stage.side = -1.9; m.stage.dist = 7.6; m.stage.high = 1.7; m.stage.auto = true; m.refresh_car()
	var h := UI.hb(24); h.size_flags_vertical = Control.SIZE_EXPAND_FILL; h.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(h); var L := UI.vb(9); L.custom_minimum_size.x = 440; L.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(L)
	var lg := UI.pic("logo", 10); lg.custom_minimum_size = Vector2(430, 300); L.add_child(lg)
	var sv := Store.load_race()
	if not sv.is_empty(): L.add_child(UI.button(UI.L("Continuar corrida interrompida"), m.resume_saved, "gold", "play", 23, 60))
	L.add_child(UI.button(UI.L("Torneio"), func(): _cup = int(Store.d.run.cup) if Store.d.run.has("cup") else _best_cup(); cups(), "main", "cup", 32, 74)); L.add_child(UI.button(UI.L("Jogo rápido"), quick, "main" if sv.is_empty() else "dark", "bolt", 28, 64))
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 9); g.add_theme_constant_override("v_separation", 9); L.add_child(g)
	for b in [["Garagem", func(): m.gar.show(), "garage"], ["Competidores", names, "people"], ["Objetivos", goals, "target"], ["Opções", settings, "gear"]]: g.add_child(UI.grow(UI.button(UI.L(b[0]), b[1], "dark", b[2], 21, 54)))
	var R := UI.vb(8); R.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(UI.grow(R)); var top := UI.hb(10); top.alignment = BoxContainer.ALIGNMENT_END; top.mouse_filter = Control.MOUSE_FILTER_IGNORE; R.add_child(top)
	if m.update_ready: top.add_child(UI.button(UI.L("Atualizar"), func(): _tab = "Sistema"; settings(), "gold", "update", 20, 48))
	top.add_child(m.wallet()); R.add_child(_vfill()); var c := Data.car(Store.d.cur); var card := UI.panel(UI.vb(0, [UI.label(UI.L(c.name).to_upper(), 34, Color.WHITE, UI.slant(), 2), UI.label("%s  ·  %d/%d %s  ·  v%s" % [Store.d.name, Store.open_count(), Data.count(), UI.L("pistas"), m.V.NAME], 18, UI.MUTED, UI.font_s, 2)]), Color(UI.INK, .72), 10, 12); card.size_flags_horizontal = Control.SIZE_SHRINK_END; R.add_child(card)
func _vfill() -> Control: var s := UI.space(); s.size_flags_vertical = Control.SIZE_EXPAND_FILL; return s
func _best_cup() -> int:
	var b := 0
	for i in Data.CUPS.size(): if Store.cup_open(i): b = i
	return b

# ---------------------------------------------------------------- jogo rápido
func _lap_opts(i: int) -> int: return Data.track(i).laps
var _spec := false              # aba das pistas especiais
func quick() -> void:
	if not Store.has_track(_track): _track = 0
	if _spec and _track < Data.BASE:
		for c in Data.CUPS.size(): if Store.champion(c): _track = Data.prizes(c)[0]; break
	elif not _spec and _track >= Data.BASE: _track = 0
	var v: VBoxContainer = m.open("quick", UI.L("Jogo rápido"), m.home); var h := UI.hb(18); h.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(h)
	var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10); var sc := UI.scroll(g, "pistas%s" % _spec); var tb := UI.hb(8); var left := UI.vb(8, [tb, sc]); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; left.size_flags_horizontal = Control.SIZE_EXPAND_FILL; left.size_flags_stretch_ratio = 1.75; h.add_child(left); var side := UI.vb(9); var sp := UI.panel(side, Color(UI.PANEL, .92), 18, 16); h.add_child(UI.grow(sp)); var cells := {}
	var fill := func():
		for c in side.get_children(): c.queue_free()
		_track_info(side, _track); var lap := UI.label(str(_laps), 28, Color.WHITE, UI.font_b, 1); lap.custom_minimum_size.x = 40
		var st := func(d: int):
			_laps = clampi(_laps + d, 1, 9); lap.text = str(_laps)
		side.add_child(UI.hb(8, [UI.grow(UI.label(UI.L("Voltas"), 21, UI.MUTED)), UI.button("-", func(): st.call(-1), "ghost", "", 26, 46), lap, UI.button("+", func(): st.call(1), "ghost", "", 26, 46)]))
		side.add_child(_choice(UI.L("Dificuldade"), ["Fácil", "Médio", "Difícil", "Insano"], "diff")); side.add_child(_vfill())
		side.add_child(UI.hb(10, [UI.button(UI.L(Data.car(Store.d.cur).name), func(): m.gar.show(quick), "dark", "garage", 21, 64), UI.grow(UI.button(UI.L("Correr"), func(): m.start_quick(_track, _laps), "main", "flag", 30, 64))]))
	for q in [[false, "Pistas", Store.d.tracks.size(), Data.BASE, "flag"], [true, "Pistas especiais", Store.open_count() - Store.d.tracks.size(), Worlds.TRACKS.size(), "cup"]]:
		tb.add_child(UI.grow(UI.button("%s  %d/%d" % [UI.L(q[1]), q[2], q[3]], func(): _spec = q[0]; _track = 0 if not _spec else _track; quick(), "main" if _spec == q[0] else "dark", q[4], 20, 50)))
	for i in (range(Data.BASE, Data.count()) if _spec else range(Data.BASE)):
		var on := Store.has_track(i); var b := _track_cell(i, on); g.add_child(b); cells[i] = b
		b.pressed.connect(func():
			Audio.play("toque", .7)
			if not Store.has_track(i): dialog(UI.L("Pista bloqueada"), "%s\n%s" % [UI.L(Data.track(i).name), Store.need(i)], [[UI.L("Certo"), func(): pass, "main"]]); return
			if cells.has(_track): _mark(cells[_track], false)
			_track = i; _mark(b, true); fill.call())
	if cells.has(_track): _mark(cells[_track], true); fill.call()
	else:
		side.add_child(UI.title(UI.L("Pistas especiais"), 30)); side.add_child(UI.wrap(UI.label(UI.L("São 30 mundos. Cada copa vencida em 1º lugar abre dois deles, aqui e na tela do torneio. Elas não abrem no jogo rápido."), 20, UI.MUTED))); side.add_child(_vfill()); side.add_child(UI.button(UI.L("Ir para o torneio"), cups, "main", "cup", 26, 64))
	await m.get_tree().process_frame
	if is_instance_valid(sc) and cells.has(_track) and is_instance_valid(cells[_track]): sc.ensure_control_visible(cells[_track])
func _mark(b: Button, on: bool) -> void:
	if not is_instance_valid(b): return
	b.add_theme_stylebox_override("normal", UI.box(Color("#3a2fa0") if on else Color("#241d68"), 12, UI.GOLD if on else Color.TRANSPARENT, 3 if on else 0)); b.add_theme_stylebox_override("hover", b.get_theme_stylebox("normal"))
func _track_cell(i: int, on: bool) -> Button:
	var t := Data.track(i); var b := Button.new(); UI.foc(b); b.custom_minimum_size = Vector2(150, 132); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.clip_contents = true; b.add_theme_stylebox_override("pressed", UI.box(Color("#4a3cc0"), 12)); _mark(b, false); var th: Dictionary = Data.theme(t.theme)
	var o := Control.new(); o.set_anchors_preset(Control.PRESET_FULL_RECT); o.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(o); var best: int = int(Store.res(i).get("quick", 99)); var lock := UI.icon("lock"); var star := UI.icon("cup"); var tk := trk(i)
	o.draw.connect(func():
		var c := Color(th.sky[0]).lerp(Color(th.ground), .35) if on else Color("#3a3566"); o.draw_style_box(UI.box(c, 9), Rect2(6, 6, o.size.x - 12, 82)); var mp := UI.map_points(tk, Rect2(14, 14, o.size.x - 28, 66)); o.draw_polyline(mp.main, Color(0, 0, 0, .3), 7, true); o.draw_polyline(mp.main, Color(1, 1, 1, 1.0 if on else .35), 3.5, true)
		if not on: o.draw_texture_rect(lock, Rect2(o.size.x * .5 - 15, 30, 30, 30), false)
		o.draw_string(UI.font_h, Vector2(10, 107), ("%d  %s" % [i + 1, UI.L(t.name)]) if i < Data.BASE else UI.L(t.name), HORIZONTAL_ALIGNMENT_LEFT, o.size.x - 18, 18, Color.WHITE if on else Color("#9d98cc")); o.draw_string(UI.font_t, Vector2(10, 125), UI.L(th.name) if i < Data.BASE else UI.L(Data.CUPS[Data.cup_of(i)][0]), HORIZONTAL_ALIGNMENT_LEFT, o.size.x - 44, 15, UI.MUTED)
		if best <= 3: o.draw_texture_rect(star, Rect2(o.size.x - 30, 108, 20, 20), false, [UI.GOLD, Color("#dfe6f2"), Color("#e89a5a")][best - 1]))
	return b
func _track_info(p: VBoxContainer, i: int) -> void:
	var t := Data.track(i); var tk := trk(i); var th: Dictionary = Data.theme(t.theme); p.add_child(UI.wrap(UI.title(UI.L(t.name), 30))); var hc := UI.hb(6, [UI.chip(UI.L(th.name) if i < Data.BASE else UI.L("Pista especial"), Color(th.sky[0]).darkened(.15), Color.WHITE, 16), UI.chip(UI.L(Data.SHAPES[t.shape].name), UI.LINE, Color.WHITE, 16)]); p.add_child(hc); var sk := Store.sky(i);
	if i < Data.BASE: p.add_child(UI.hb(6, _sky_chips(i, sk))); p.add_child(UI.outline(tk, Vector2(200, 118)))
	else: p.add_child(UI.outline(tk, Vector2(200, 52))); p.add_child(UI.wrap(UI.label("★ " + "\n★ ".join(th.events.map(func(e): return UI.L(e.n))), 16, UI.GOLD)))
	var sf := Data.surf(i, sk)
	var r := Store.res(i); var ty := Data.tyre(Store.tyre_for(i, sk)); var gr := Data.grip(ty.id, sf, sk.rain)
	for q in [["Extensão", "%.1f km" % (tk.len * .003)], ["Piso", UI.L(Data.SURF_NAME[sf])], ["Melhor volta", UI.clock(r.get("best", 0.0))]]: p.add_child(UI.hb(8, [UI.grow(UI.label(UI.L(q[0]), 18, UI.MUTED)), UI.label(q[1], 19, Color.WHITE, UI.font_s)]))
	p.add_child(UI.hb(8, [UI.grow(UI.label("%s: %s" % [UI.L("Pneu automático") if Store.opt("auto_tyre") else UI.L("Pneu"), UI.L(ty.name)], 18, UI.MUTED)), UI.chip(UI.L("Ideal") if gr >= 1.05 else (UI.L("Bom") if gr >= .95 else UI.L("Fraco aqui")), UI.GREEN if gr >= 1.05 else (UI.LINE if gr >= .95 else UI.RED), UI.INK if gr >= 1.05 else Color.WHITE, 15)]))
## Linha com opções lado a lado ligada a uma configuração.
func _choice(t: String, opts: Array, key: String, after := Callable(), vals := []) -> Control:
	var h := UI.hb(6); var bs := []
	var paint := func():
		var now = Store.opt(key)
		if not now is String: now = int(now)
		for i in bs.size():
			var val = vals[i] if vals.size() else i; var on: bool = str(val) == str(now)
			bs[i].add_theme_stylebox_override("normal", UI.box(UI.RED if on else Color(1, 1, 1, .08), 8, Color.WHITE, 0, 0, 8)); bs[i].add_theme_stylebox_override("hover", bs[i].get_theme_stylebox("normal"))
	for i in opts.size():
		var tap := func():
			Store.put(key, vals[i] if vals.size() else i); paint.call()
			if after.is_valid(): after.call()
		var b := UI.button(UI.L(opts[i]), tap, "ghost", "", 18, 44); b.clip_text = true; bs.append(b); h.add_child(UI.grow(b))
	paint.call(); return UI.vb(4, [UI.label(t, 18, UI.MUTED), h])

# ---------------------------------------------------------------- torneio
func cups() -> void:
	var v: VBoxContainer = m.open("cups", UI.L("Torneio"), m.home); var run: Dictionary = Store.d.run; var h := UI.hb(18); h.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(h); var list := UI.vb(8); var sc := UI.scroll(list, "copas"); h.add_child(sc)
	for i in Data.CUPS.size():
		var c: Array = Data.CUPS[i]; var on := Store.cup_open(i); var pl := int(Store.d.cups.get(str(i), 99)); var live: bool = run.has("cup") and int(run.cup) == i; var b := Button.new(); UI.foc(b); b.custom_minimum_size.y = 66; b.add_theme_stylebox_override("normal", UI.box(Color("#3a2fa0") if i == _cup else Color("#241d68"), 12, UI.GOLD if i == _cup else Color.TRANSPARENT, 3 if i == _cup else 0)); b.add_theme_stylebox_override("hover", b.get_theme_stylebox("normal")); b.add_theme_stylebox_override("pressed", UI.box(Color("#4a3cc0"), 12))
		var r := UI.hb(12); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.offset_left = 14; r.offset_right = -14; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.add_child(UI.pic("cup" if on else "lock", 34, Color(c[2]) if on else Color("#7d77b5"))); r.add_child(UI.grow(UI.label(UI.L(c[0]), 24, Color.WHITE if on else Color("#9d98cc"), UI.font_h)))
		if live: r.add_child(UI.chip(UI.L("Em disputa"), UI.RED, Color.WHITE, 15))
		elif pl <= 10: r.add_child(UI.chip(UI.ord(pl), UI.GOLD if pl == 1 else UI.LINE, UI.INK if pl == 1 else Color.WHITE))
		b.add_child(r); b.pressed.connect(func(): Audio.play("toque", .7); _cup = i; cups()); list.add_child(b)
	var d := UI.vb(10); var pn := UI.panel(d, Color(UI.PANEL, .92), 20, 16); pn.size_flags_stretch_ratio = 1.5; h.add_child(UI.grow(pn, 1.6)); var cu: Array = Data.CUPS[_cup]; var open := Store.cup_open(_cup); var mine: bool = run.has("cup") and int(run.cup) == _cup
	d.add_child(UI.hb(12, [UI.grow(UI.title(UI.L(cu[0]), 32, Color(cu[2]).lightened(.25))), UI.chip(UI.L("Prêmios ×%s") % str(cu[1]), UI.LINE)])); var rl := UI.vb(6); d.add_child(UI.scroll(rl))
	for k in Data.ROUNDS:
		var i := Data.cup_track(_cup, k); var sk := Store.cup_sky(_cup, k); var t := Data.track(i); var done: bool = mine and k < int(run.round); var now: bool = mine and k == int(run.round); var best := int(Store.res(i).get("cup", 99)); var th: Dictionary = Data.theme(t.theme)
		var row := UI.hb(12, [UI.label(str(k + 1), 26, UI.GOLD if now else UI.MUTED, UI.font_b), UI.outline(trk(i), Vector2(70, 46), Color.WHITE, 3.0), UI.grow(UI.vb(0, [UI.label(UI.L(t.name), 22, Color.WHITE, UI.font_h), UI.label("%s · %s · %s" % [UI.L(th.name), UI.L(Data.SHAPES[t.shape].name), UI.L(Data.SURF_NAME[Data.surf(i, sk)])] + ("  ·  %s: %s" % [UI.L("Pneu"), UI.L(Data.tyre(Store.tyre_for(i, sk)).name)] if now else ""), 15, UI.MUTED)]))] + (_sky_chips(i, sk) if mine and not done else []))
		if done: row.add_child(UI.pic("check", 26, UI.GREEN))
		elif best <= 3: row.add_child(UI.pic("cup", 26, [UI.GOLD, Color("#dfe6f2"), Color("#e89a5a")][best - 1]))
		rl.add_child(UI.panel(row, Color(1, 1, 1, .10 if now else .04), 8, 10, UI.GOLD if now else Color.TRANSPARENT))
	# as duas pistas especiais deste título: dá para correr nelas daqui, antes de começar o campeonato
	var won := Store.champion(_cup); var wr := UI.hb(8); d.add_child(UI.vb(4, [UI.label(UI.L("Pistas especiais abertas: toque para correr") if won else UI.L("Seja campeão (1º lugar) para abrir 2 pistas especiais"), 17, UI.GREEN if won else UI.GOLD), wr]))
	for i in Data.prizes(_cup):
		var tap2 := func():
			if Store.has_track(i): _track = i; _spec = true; m.start_quick(i, Data.track(i).laps)
			else: dialog(UI.L("Pista bloqueada"), "%s\n%s" % [UI.L(Data.track(i).name), Store.need(i)], [[UI.L("Certo"), func(): pass, "main"]])
		var wb := UI.button(UI.L(Data.track(i).name), tap2, "gold" if won else "ghost", "play" if won else "lock", 19, 50); wb.clip_text = true; wr.add_child(UI.grow(wb))
	if not open:
		d.add_child(UI.wrap(UI.label(UI.L("Para abrir:") + " " + UI.L("Termine a %s no pódio") % UI.L(Data.CUPS[_cup - 1][0]), 17, UI.GOLD))); return
	if mine:
		d.add_child(UI.label("%s: %s  ·  %s" % [UI.L("Dificuldade"), UI.L(["Fácil", "Médio", "Difícil", "Insano"][int(run.get("diff", 1))]), UI.L("Nível inicial até o fim") if run.get("fixed", false) else UI.L("Evoluem a cada copa")], 17, UI.MUTED))
		var bs := UI.hb(10, [UI.button(UI.L("Classificação"), standings_screen, "dark", "chart", 21, 64), UI.grow(UI.button(UI.L("Corrida %d de 8") % (int(run.round) + 1), m.start_cup, "main", "flag", 28, 64))]); d.add_child(bs)
		d.add_child(UI.button(UI.L("Abandonar campeonato"), func(): dialog(UI.L("Abandonar campeonato?"), UI.L("Os pontos deste campeonato serão perdidos. Dinheiro, peças e pistas continuam com você."), [[UI.L("Abandonar"), func(): Store.d.run = {}; Store.clear_race(); Store.touch(); cups(), "main"], [UI.L("Continuar"), func(): pass, "dark"]]), "ghost", "", 17, 38))
	else:
		d.add_child(UI.hb(12, [UI.grow(_choice(UI.L("Dificuldade"), ["Fácil", "Médio", "Difícil", "Insano"], "diff"), 1.2), UI.grow(_choice(UI.L("Adversários"), ["Evoluem a cada copa", "Nível inicial até o fim"], "grow"))]))
		var go := func(): Store.d.run = {cup = _cup, round = 0, seed = randi() % 900000 + 1, diff = int(Store.opt("diff")), fixed = int(Store.opt("grow")) == 1, pts = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]}; Store.touch(); m.start_cup()
		var tap := func():
			if run.has("cup"): dialog(UI.L("Trocar de campeonato?"), UI.L("Você está no meio da %s. Começar outro apaga aquela pontuação.") % UI.L(Data.CUPS[int(run.cup)][0]), [[UI.L("Trocar"), go, "main"], [UI.L("Voltar"), func(): pass, "dark"]])
			else: go.call()
		d.add_child(UI.button(UI.L("Começar campeonato"), tap, "main", "flag", 28, 64))
func _table(rank: Array, hot := 9, extra := []) -> Control:
	var v := UI.vb(4)
	for i in rank.size():
		var q: Dictionary = rank[i]; var me: bool = q.id == hot; var r := UI.hb(12, [UI.label(str(i + 1), 22, [UI.GOLD, Color("#dfe6f2"), Color("#e89a5a")][i] if i < 3 else Color.WHITE, UI.font_b)]); r.get_child(0).custom_minimum_size.x = 28; var sw := ColorRect.new(); sw.color = q.c if q.c is Color else Color(str(q.c)); sw.custom_minimum_size = Vector2(8, 22); sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER; r.add_child(sw); r.add_child(UI.grow(UI.label(q.name, 21, Color.WHITE, UI.font_s if me else UI.font_t)))
		if extra.size(): r.add_child(UI.label(extra[i], 19, UI.MUTED))
		if q.has("pts"):
			var l := UI.label(str(q.pts), 23, UI.GOLD if me else Color.WHITE, UI.font_b, 2); l.custom_minimum_size.x = 52; r.add_child(l)
		v.add_child(UI.panel(r, Color(UI.RED, .55) if me else Color(1, 1, 1, .05), 6, 8))
	return v
func standings_screen() -> void:
	var v: VBoxContainer = m.open("rank", UI.L("Classificação geral"), cups); var run: Dictionary = Store.d.run; v.add_child(UI.label("%s   ·   %s" % [UI.L(Data.CUPS[int(run.cup)][0]), UI.L("%d de 8 corridas disputadas") % int(run.round)], 21, UI.MUTED)); v.add_child(UI.scroll(_table(m.standings())))

# ---------------------------------------------------------------- competidores
func names() -> void:
	var v: VBoxContainer = m.open("names", UI.L("Competidores"), m.home); v.add_child(UI.label(UI.L("Toque num nome para trocar. Cada competidor tem cor, carro e capacete próprios."), 19, UI.MUTED)); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 12); g.add_theme_constant_override("v_separation", 10); v.add_child(UI.scroll(g))
	for i in 10:
		var idx := i - 1; var me := idx < 0; var rv: Dictionary = {} if me else Data.RIVALS[idx]; var c := Color(str(Store.car().look.c if me else rv.c)); var c2 := Color(str(Store.car().look.c2 if me else rv.c2)); var dot := Control.new(); dot.custom_minimum_size = Vector2(46, 46); dot.draw.connect(func(): dot.draw_circle(Vector2(23, 23), 22, c2); dot.draw_circle(Vector2(23, 23), 17, c); dot.draw_rect(Rect2(8, 18, 30, 9), UI.INK))
		var nm := UI.label(Store.d.name if me else str(Store.d.names[idx]), 24, Color.WHITE, UI.font_h); var car: String = Data.car(Store.d.cur if me else rv.car).name; var tx := UI.vb(0, [nm, UI.label(UI.L("Você") if me else "%s · %s" % [UI.L(car), _style(rv)], 16, UI.GOLD if me else UI.MUTED)])
		g.add_child(UI.grow(UI.panel(UI.hb(12, [dot, UI.grow(tx), UI.icon_btn("edit", func(): _rename(idx), 48)]), Color(UI.PANEL, .92), 12, 12, UI.GOLD if me else Color.TRANSPARENT)))
	v.add_child(UI.button(UI.L("Restaurar nomes originais"), func(): Store.d.names = Data.RIVALS.map(func(r): return r.name); Store.touch(); names(), "ghost", "restart", 18, 44))
func _style(r: Dictionary) -> String: return UI.L("ataca muito") if r.atk >= .8 else (UI.L("mestre da derrapagem") if r.curve >= .9 else (UI.L("ousado na ultrapassagem") if r.bold >= .8 else UI.L("corrida limpa")))
func _rename(idx: int) -> void:
	var old: String = Store.d.name if idx < 0 else str(Store.d.names[idx]); var f := _field(old, 18); var err := UI.label("", 18, UI.RED); var ex := UI.vb(8, [f, err])
	dialog(UI.L("Nome do competidor"), "", [[UI.L("Cancelar"), func(): pass, "dark"]], ex)
	var save := func():
		var t := f.text.strip_edges(); var used := ([Store.d.name] if idx >= 0 else []) + range(9).filter(func(q): return q != idx).map(func(q): return str(Store.d.names[q]))
		if t.length() < 2: err.text = UI.L("Use pelo menos 2 letras."); return
		if used.any(func(u): return str(u).to_lower() == t.to_lower()): err.text = UI.L("Esse nome já está em uso."); return
		if idx < 0: Store.d.name = t
		else: Store.d.names[idx] = t
		Store.touch(); close_dialog(); names()
	var ok := UI.button(UI.L("Salvar"), save, "main", "check", 24); ex.add_child(ok); f.caret_column = f.text.length(); f.grab_focus()

# ---------------------------------------------------------------- objetivos e estatísticas
func goals() -> void:
	var v: VBoxContainer = m.open("goals", UI.L("Objetivos"), m.home); var h := UI.hb(18); h.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(h); var L := UI.vb(8); var sc := UI.scroll(L); sc.size_flags_stretch_ratio = 1.5; h.add_child(sc); var st: Dictionary = Store.d.stats; st.cars = Store.d.cars.size(); st.tracks = Store.d.tracks.size()
	for g in Data.GOALS:
		var done: bool = g.id in Store.d.goals; var n := mini(int(st.get(g.k, 0)), g.n); L.add_child(UI.panel(UI.hb(14, [UI.pic("check" if done else "target", 30, UI.GREEN if done else UI.MUTED), UI.grow(UI.vb(5, [UI.label(UI.L(g.t), 21, Color.WHITE, UI.font_s), UI.bar(n, g.n, 0, UI.GREEN if done else UI.CYAN, 9)])), UI.label("%d/%d" % [n, g.n], 18, UI.MUTED), UI.hb(5, [UI.pic("item_moeda", 24), UI.label(UI.money(g.r), 20, UI.GOLD, UI.font_b)])]), Color(UI.PANEL, .92), 12, 12))
	var R := UI.vb(9); R.add_child(UI.title(UI.L("Estatísticas"), 26)); h.add_child(UI.grow(UI.panel(R, Color(UI.PANEL, .92), 20, 16)))
	for q in [["Corridas", str(int(st.races))], ["Vitórias", str(int(st.wins))], ["Pódios", str(int(st.podiums))], ["Campeonatos vencidos", str(int(st.cups))], ["Moedas coletadas", UI.money(int(st.coins))], ["Ultrapassagens", UI.money(int(st.overtakes))], ["Acertos com itens", str(int(st.hits))], ["Miniturbos", str(int(st.minis))], ["Velocidade máxima", "%d km/h" % int(st.top)], ["Distância", "%.1f km" % float(st.km)], ["Tempo de pista", "%d min" % int(st.time / 60.0)], ["Dinheiro ganho", UI.money(int(st.cash))]]: R.add_child(UI.hb(8, [UI.grow(UI.label(UI.L(q[0]), 19, UI.MUTED)), UI.label(q[1], 21, Color.WHITE, UI.font_b)]))

# ---------------------------------------------------------------- configurações
func settings() -> void:
	var v: VBoxContainer = m.open("settings", UI.L("Opções"), m.home); var h := UI.hb(18); h.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(h); var tabs := UI.vb(8); tabs.custom_minimum_size.x = 230; h.add_child(tabs)
	for t in [["Gráficos", "phone"], ["Áudio", "sound"], ["Controles", "drift"], ["Jogabilidade", "flag"], ["Sistema", "gear"]]: tabs.add_child(UI.button(UI.L(t[0]), func(): _tab = t[0]; settings(), "main" if t[0] == _tab else "dark", t[1], 22, 58))
	var b := UI.vb(16); h.add_child(UI.grow(UI.panel(UI.scroll(b, "opcoes " + _tab), Color(UI.PANEL, .92), 20, 16)))
	match _tab:
		"Gráficos":
			b.add_child(UI.button(UI.L("Avaliar o aparelho e recomendar"), evaluate, "gold", "gear", 22, 58))
			b.add_child(_choice(UI.L("Qualidade"), ["Baixa", "Média", "Alta", "Ultra"], "gfx")); b.add_child(_choice(UI.L("Sombras"), ["Desligadas", "Simples", "Completas"], "shadow")); b.add_child(_choice(UI.L("Limite de FPS"), ["30", "60", "90", "120"], "fps", Callable(), [30, 60, 90, 120])); b.add_child(_slider(UI.L("Resolução de renderização"), "scale", 50, 100, 5))
			b.add_child(_toggle(UI.L("Efeitos visuais (fumaça, faíscas, marcas de pneu)"), "fx")); b.add_child(_toggle(UI.L("Mostrar FPS na corrida"), "fpsview"))
		"Áudio":
			b.add_child(_slider(UI.L("Volume geral"), "vol", 0, 100, 5))
			for q in [["Música", "music"], ["Efeitos sonoros", "sfx"], ["Motores", "motor"]]: b.add_child(_slider(UI.L(q[0]), q[1], 0, 100, 5, "m_" + q[1]))
		"Controles":
			b.add_child(_pad_card()); b.add_child(UI.title(UI.L("Toque na tela"), 22)); b.add_child(_choice(UI.L("Direção"), ["Botões", "Volante deslizante", "Inclinar o celular"], "steer")); b.add_child(_slider(UI.L("Sensibilidade"), "sens", 50, 200, 10)); b.add_child(_slider(UI.L("Tamanho dos botões"), "size", 70, 140, 5))
			b.add_child(_toggle(UI.L("Acelerar automaticamente"), "auto")); b.add_child(_toggle(UI.L("Inverter direção"), "invert")); b.add_child(UI.button(UI.L("Mudar a posição dos botões"), layout_editor, "dark", "edit", 21, 56))
		"Jogabilidade":
			b.add_child(_choice(UI.L("Dificuldade dos adversários"), ["Fácil", "Médio", "Difícil", "Insano"], "diff")); b.add_child(_choice(UI.L("Câmera"), ["Perto", "Normal", "Longe", "Capô"], "cam")); b.add_child(_toggle(UI.L("Assistência de direção"), "assist")); b.add_child(_toggle(UI.L("Pneu automático"), "auto_tyre")); b.add_child(_toggle(UI.L("Vibração"), "vib")); b.add_child(_toggle(UI.L("Tremor de câmera"), "shake"))
		"Sistema":
			b.add_child(_choice(UI.L("Idioma"), ["Português", "English", "Español"], "lang", settings, ["pt", "en", "es"])); var st := UI.label("%s %s" % [UI.L("Versão instalada:"), m.V.NAME], 19, UI.MUTED); var ib := UI.button(UI.L("Baixar e instalar"), m.upd.install, "gold", "update", 21, 54); ib.visible = m.update_ready
			var cb := func(t: String, has: bool): if is_instance_valid(st): st.text = t; ib.visible = has
			m.upd.status.connect(cb); st.tree_exiting.connect(func(): m.upd.status.disconnect(cb)); b.add_child(UI.panel(UI.vb(10, [UI.label(UI.L("Atualização"), 22, Color.WHITE, UI.font_h), st, UI.hb(10, [UI.button(UI.L("Procurar atualização"), m.upd.check, "dark", "restart", 21, 54), ib])]), Color(1, 1, 1, .05), 14, 12))
			b.add_child(UI.hb(10, [UI.grow(UI.button(UI.L("Como jogar"), _help, "dark", "play", 20, 54)), UI.grow(UI.button(UI.L("Créditos"), _credits, "dark", "people", 20, 54))]))
			if Store.report() != "": b.add_child(UI.button(UI.L("Copiar relatório de falha"), copy_report, "dark", "gear", 20, 54))
			b.add_child(UI.hb(10, [UI.grow(UI.button(UI.L("Restaurar configurações padrão"), func(): var l = Store.opt("lang"); Store.d.set = Store.defaults(); Store.put("lang", l); settings(), "ghost", "restart", 18, 50)), UI.grow(UI.button(UI.L("Apagar progresso"), func(): dialog(UI.L("Apagar todo o progresso?"), UI.L("Carros, dinheiro, pistas e campeonatos serão apagados. Não dá para desfazer."), [[UI.L("Apagar"), func(): var s = Store.d.set; Store.d = Store.fresh(); Store.d.set = s; Store.clear_race(); Store.save(); Store.save(); m.home(), "main"], [UI.L("Cancelar"), func(): pass, "dark"]]), "ghost", "", 18, 50))]))
func evaluate() -> void:
	var t := Bench.new(); m.add_child(t); t.done.connect(_evaluated); t.begin(m)
const _GN := [["gfx", "Qualidade"], ["shadow", "Sombras"], ["fps", "Limite de FPS"], ["scale", "Resolução de renderização"], ["fx", "Efeitos visuais"]]
func _gval(k: String, v) -> String:
	match k:
		"gfx": return UI.L(["Baixa", "Média", "Alta", "Ultra"][int(v)])
		"shadow": return UI.L(["Desligadas", "Simples", "Completas"][int(v)])
		"scale": return "%d%%" % int(v)
		"fx": return UI.L("Ligados") if v else UI.L("Desligados")
	return str(int(v))
func _evaluated(r: Dictionary) -> void:
	_tab = "Gráficos"; settings()
	if r.is_empty(): return
	var ex := UI.vb(8); var same := true
	ex.add_child(UI.label("%s  ·  %.0f GB  ·  %d × %d%s" % [RenderingServer.get_video_adapter_name(), ceilf(Bench.ram()), DisplayServer.window_get_size().x, DisplayServer.window_get_size().y, "  ·  %.0f Hz" % DisplayServer.screen_get_refresh_rate() if DisplayServer.screen_get_refresh_rate() > 1.0 else ""], 18, UI.MUTED))
	var ks: Array = r.res.keys(); ks.sort()
	for i in ks: ex.add_child(UI.hb(10, [UI.grow(UI.label(UI.L(Bench.LEVELS[i].name), 19)), UI.label("%d FPS" % roundi(r.res[i].fps), 19, UI.GREEN if r.res[i].ok else UI.RED, UI.font_b)]))
	ex.add_child(UI.label(UI.L("Recomendado"), 22, UI.GOLD, UI.font_h))
	for q in _GN:
		var a := _gval(q[0], Store.opt(q[0])); var b := _gval(q[0], r.set[q[0]])
		if a != b: same = false
		ex.add_child(UI.hb(10, [UI.grow(UI.label(UI.L(q[1]), 19, UI.MUTED)), UI.label(b if a == b else "%s  →  %s" % [a, b], 19, Color.WHITE if a == b else UI.CYAN, UI.font_b)]))
	var note: String = UI.L("Mesmo no nível mais leve o aparelho não manteve 60 FPS. Limitar em 30 deixa a corrida mais regular.") if r.weak else (UI.L(r.why) if r.why != "" else "")
	if note != "": var l := UI.wrap(UI.label(note, 17, UI.MUTED)); l.custom_minimum_size.x = 560; ex.add_child(l)
	if same: dialog(UI.L("Já está no recomendado"), "", [[UI.L("Certo"), func(): pass, "main"]], ex); return
	dialog(UI.L("Avaliação do aparelho"), "", [[UI.L("Aplicar"), func(): _apply_rec(r.set), "main"], [UI.L("Manter como está"), func(): pass, "dark"]], ex)
func _apply_rec(s: Dictionary) -> void:
	for k in s: Store.d.set[k] = s[k]
	Store.apply(); Store.touch(); Audio.play("compra", .7); settings()
func copy_report() -> void: DisplayServer.clipboard_set(Store.report()); Audio.play("moeda", .6)
func _toggle(t: String, key: String, after := Callable()) -> Control:
	var sw := Control.new(); sw.custom_minimum_size = Vector2(76, 40); sw.mouse_filter = Control.MOUSE_FILTER_IGNORE; sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER; sw.draw.connect(func(): var on: bool = Store.opt(key); sw.draw_style_box(UI.box(UI.GREEN if on else Color(1, 1, 1, .14), 20), Rect2(0, 2, 76, 36)); sw.draw_circle(Vector2(56 if on else 20, 20), 14, Color.WHITE))
	var b := Button.new(); UI.foc(b); b.custom_minimum_size.y = 48
	for s in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	var h := UI.hb(12, [UI.grow(UI.label(t, 21)), sw]); h.set_anchors_preset(Control.PRESET_FULL_RECT); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(h)
	b.pressed.connect(func():
		Store.put(key, not Store.opt(key)); Audio.play("toque", .7); sw.queue_redraw()
		if after.is_valid(): after.call())
	return b
func _slider(t: String, key: String, a: float, z: float, step: float, mute := "") -> Control:
	var val := UI.label("%d%%" % int(Store.opt(key)), 20, UI.CYAN, UI.font_b, 2); val.custom_minimum_size.x = 62; var s := HSlider.new(); s.min_value = a; s.max_value = z; s.step = step; s.value = float(Store.opt(key)); s.custom_minimum_size.y = 40; UI.foc(s); var tr := UI.box(Color(1, 1, 1, .14), 5); tr.content_margin_top = 5; tr.content_margin_bottom = 5; s.add_theme_stylebox_override("slider", tr); var ar := UI.box(UI.CYAN, 5); s.add_theme_stylebox_override("grabber_area", ar); s.add_theme_stylebox_override("grabber_area_highlight", ar)
	var gt := GradientTexture2D.new(); var gg := Gradient.new(); gg.offsets = [0.0, .86, .96]; gg.colors = [Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)]; gt.gradient = gg; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(.5, .5); gt.fill_to = Vector2(1, .5); gt.width = 34; gt.height = 34; s.add_theme_icon_override("grabber", gt); s.add_theme_icon_override("grabber_highlight", gt)
	s.value_changed.connect(func(x): val.text = "%d%%" % int(x); Store.put(key, x)); s.drag_ended.connect(func(_c): Audio.play("moeda", .5)); var h := UI.hb(12, [UI.grow(s), val])
	if mute != "":
		var mb: Button = UI.icon_btn("mute" if Store.opt(mute) else "sound", func(): Store.put(mute, not Store.opt(mute)); settings(), 46, UI.RED if Store.opt(mute) else Color("#2a2275")); h.add_child(mb)
	return UI.vb(2, [UI.label(t, 19, UI.MUTED), h])
func _help() -> void:
	dialog(UI.L("Como jogar"), "\n".join([UI.L("• Largada: segure o acelerador (ou a derrapagem) no último segundo da contagem."), UI.L("• Derrape segurando o botão na curva. A barra muda de cor: amarelo, azul e rosa dão miniturbos cada vez maiores."), UI.L("• Pule para passar por cima de óleo, obstáculos e melões no chão."), UI.L("• Algo persegue você? Pule quando aparecer PULE! na tela, ou use o escudo."), UI.L("• Siga colado em outro carro para pegar o vácuo."), UI.L("• Moedas viram dinheiro e deixam o carro um pouco mais rápido."), UI.L("• O escudo segura um ataque. Guarde o óleo para quem vem colado."), UI.L("• A caveira persegue o carro da frente de qualquer distância."), UI.L("• Tenha um pneu para cada piso: o jogo usa o melhor deles em cada pista.")]), [[UI.L("Entendi"), func(): pass, "main"]])
func _credits() -> void: dialog(UI.L("Créditos"), "KART RACER %s\n“Race Hard. Win Big!”\n\n%s\n%s\n%s" % [m.V.NAME, UI.L("Criação e direção: Willian"), UI.L("Carros, pistas, personagens, sons e músicas originais, feitos para este jogo."), UI.L("Motor Godot 4 (MIT). Fonte Barlow (OFL).")], [[UI.L("Fechar"), func(): pass, "main"]])
# ---------------------------------------------------------------- controle externo
func _pad_card() -> Control:
	var on := Pad.connected(); var t := UI.label(Pad.pad_name() if on else UI.L("Nenhum controle conectado"), 22, UI.GREEN if on else Color.WHITE, UI.font_h); var s := UI.wrap(UI.label(UI.L("Pronto para jogar e navegar nos menus.") if on else UI.L("Ligue pelo cabo USB ou pareie no Bluetooth do celular. O jogo reconhece na hora."), 18, UI.MUTED))
	var bt := UI.button(UI.L("Configurar botões"), pad_screen, "gold" if on else "dark", "edit", 21, 54); bt.disabled = not on
	var c := UI.panel(UI.hb(16, [UI.grow(UI.vb(2, [UI.label(UI.L("Controle externo (USB ou Bluetooth)"), 18, UI.MUTED), t, s])), bt]), Color(1, 1, 1, .06), 14, 12, UI.GREEN if on else Color.TRANSPARENT); bt.size_flags_vertical = Control.SIZE_SHRINK_CENTER; _on_pad(c, settings); return c
## Redesenha a tela quando um controle conecta ou cai.
func _on_pad(c: Control, fn: Callable) -> void:
	var had := [Pad.device]; var f := func():
		if Pad.device != had[0]: had[0] = Pad.device; fn.call_deferred()
	Pad.changed.connect(f); c.tree_exiting.connect(func(): Pad.changed.disconnect(f), CONNECT_ONE_SHOT)
func pad_screen() -> void:
	_tab = "Controles"
	if not Pad.connected(): settings(); return
	var v: VBoxContainer = m.open("pad", UI.L("Botões do controle"), settings); _on_pad(v, pad_screen); v.add_child(UI.label("%s   ·   %s" % [Pad.pad_name(), UI.L("Escolha uma ação e aperte o botão que você quer usar.")], 19, UI.MUTED))
	var h := UI.hb(18); h.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(h); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10); var sc := UI.scroll(g); sc.size_flags_stretch_ratio = 1.7; h.add_child(sc); var bd := Pad.binds()
	for q in Pad.ACTIONS:
		var b := Button.new(); UI.foc(b); b.custom_minimum_size.y = 74; b.pressed.connect(_pad_ask.bind(q[0], q[1])); g.add_child(UI.grow(b))
		for s in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(s, UI.box(Color("#241d68") if s != "pressed" else Color("#4a3cc0"), 12))
		var r := UI.hb(10, [UI.grow(UI.label(UI.L(q[1]), 20)), UI.chip(Pad.label(bd[q[0]]), UI.LINE, Color.WHITE, 19)]); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.offset_left = 16; r.offset_right = -14; b.add_child(r)
		for n in [r, r.get_child(1)]: n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# luz de teste: acende conforme a força do comando
		var led := Control.new(); led.set_anchors_preset(Control.PRESET_FULL_RECT); led.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(led); led.draw.connect(func(): var f := Pad.strength(q[0]); if f > 0.0: led.draw_style_box(UI.box(UI.GREEN, 3), Rect2(12, led.size.y - 9, (led.size.x - 24) * f, 5)))
		m.get_tree().process_frame.connect(led.queue_redraw); led.tree_exiting.connect(func(): m.get_tree().process_frame.disconnect(led.queue_redraw), CONNECT_ONE_SHOT)
	var side := UI.vb(14); h.add_child(UI.grow(UI.panel(side, Color(UI.PANEL, .92), 18, 16))); side.add_child(_slider(UI.L("Folga do analógico"), "dead", 5, 45, 5)); side.add_child(_toggle(UI.L("Acelerar automaticamente"), "auto_pad")); side.add_child(_toggle(UI.L("Vibração"), "vib"))
	side.add_child(UI.wrap(UI.label(UI.L("A barra verde acende quando a ação é apertada: use para testar. Cada modelo de controle guarda a própria configuração."), 18, UI.MUTED))); side.add_child(_vfill()); side.add_child(UI.button(UI.L("Restaurar botões"), func(): Pad.reset_binds(); pad_screen(), "dark", "restart", 20, 54))
func _pad_ask(a: String, t: String) -> void:
	var cd := UI.label("", 19, UI.MUTED); dialog(UI.L("Aperte o novo botão"), UI.L(t), [[UI.L("Cancelar"), Pad.stop_capture, "dark"]], cd); var dl := _dlg; Pad.capture(); var end := Time.get_ticks_msec() + 8000
	var done := func(v: String):
		if not is_instance_valid(dl): return
		var other := Pad.bind(a, v); Audio.play("compra", .7); close_dialog(); pad_screen()
		if other != "":
			for q in Pad.ACTIONS: if q[0] == other: dialog(UI.L("Botões trocados"), UI.L("%s passou a usar %s.") % [UI.L(q[1]), Pad.label(Pad.binds()[other])], [[UI.L("Certo"), func(): pass, "main"]])
	Pad.captured.connect(done, CONNECT_ONE_SHOT)
	while is_instance_valid(dl) and Pad.capturing():
		var left := end - Time.get_ticks_msec(); cd.text = UI.L("Cancela sozinho em %d s") % ceili(left / 1000.0)
		if left <= 0: Pad.stop_capture(); close_dialog(); break
		await m.get_tree().process_frame
	if Pad.captured.is_connected(done): Pad.captured.disconnect(done)
	Pad.stop_capture()
func layout_editor() -> void:
	var v: VBoxContainer = m.open("layout", UI.L("Posição dos botões"), settings); v.add_child(UI.label(UI.L("Arraste cada botão para onde preferir."), 20, UI.MUTED)); var hd := Hud.new(); hd.preview = true; m.page.add_child(hd); m.page.move_child(hd, 1)
	var drag := Control.new(); drag.set_anchors_preset(Control.PRESET_FULL_RECT); drag.mouse_filter = Control.MOUSE_FILTER_PASS; m.page.add_child(drag); m.page.move_child(drag, 2); var hold := {n = ""}
	var move := func(e: InputEvent):
		if e is InputEventMouseButton:
			hold.n = ""
			if e.pressed:
				for n in hd._zones:
					if hd.visible_zone(n) and e.position.distance_to(hd._zones[n][0]) < hd._zones[n][1] * 1.2: hold.n = n
			else: Store.touch()
		elif e is InputEventMouseMotion and hold.n != "":
			var ps: Dictionary = Store.opt("pos"); var q: Vector2 = e.position.clamp(Vector2(60, 110), drag.size - Vector2(60, 50)); ps[hold.n] = [q.x / drag.size.x, q.y / drag.size.y]; hd.layout()
	drag.gui_input.connect(move)
	v.add_child(_vfill()); var bt := UI.button(UI.L("Voltar ao padrão"), func(): Store.put("pos", {}); hd.layout(), "gold", "restart", 21, 54); bt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; bt.size_flags_vertical = Control.SIZE_SHRINK_CENTER; v.add_child(bt); v.add_child(UI.space(0, 200))

# ---------------------------------------------------------------- carregamento
func loading(cfg: Dictionary) -> void:
	var t := Data.track(cfg.track); var th: Dictionary = Data.theme(t.theme); var v: VBoxContainer = m.open("load", "", Callable(), false, ""); m.page.get_node("pad").modulate.a = 1.0; var bg := ColorRect.new(); bg.color = Color(th.sky[0]).darkened(.45); bg.set_anchors_preset(Control.PRESET_FULL_RECT); m.page.add_child(bg); m.page.move_child(bg, 1); v.alignment = BoxContainer.ALIGNMENT_CENTER
	var L := UI.vb(8, [UI.label((UI.L("%s · corrida %d de 8") % [UI.L(Data.CUPS[int(cfg.cup)][0]), int(cfg.round) + 1]) if cfg.mode == "cup" else UI.L("Jogo rápido"), 22, UI.GOLD, UI.font_h), UI.title(UI.L(t.name), 62), UI.label("%s · %s · %s" % [UI.L(th.name), UI.L(Data.SHAPES[t.shape].name), UI.L("%d voltas") % cfg.laps], 22, Color.WHITE), UI.hb(8, ([] if int(cfg.track) >= Data.BASE else _sky_chips(cfg.track, {night = cfg.get("sky", {}).get("night", false), rain = cfg.get("sky", {}).get("rain", false)})) + [UI.chip("%s: %s" % [UI.L("Pneu"), UI.L(Data.tyre(Store.tyre_for(cfg.track, cfg.get("sky", {}))).name)], UI.LINE, Color.WHITE, 16)])]); L.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(UI.hb(40, [UI.grow(L, 1.3), UI.grow(UI.outline(trk(cfg.track), Vector2(320, 300), Color.WHITE, 8.0))])); var tips := ["Solte a derrapagem na saída da curva para usar o miniturbo onde ele rende mais.", "O pneu certo para o piso vale mais do que um nível de motor.", "Atalhos são de terra: guarde um turbo para eles.", "Dez moedas no bolso deixam o carro 3% mais rápido.", "Melão azul a caminho? Um escudo resolve.", "Carro pesado empurra. Carro leve arranca.", "Não deu para desviar? Pule pouco antes do óleo ou do obstáculo.", "Com chuva, o pneu de chuva segura em qualquer piso. O clima aparece antes da largada."]
	v.add_child(UI.label(UI.L(tips[randi() % tips.size()]), 20, Color(1, 1, 1, .8), null, 1))
	for i in 2: await m.get_tree().process_frame

# ---------------------------------------------------------------- resultado e pódio
func results(r: Dictionary, o: Dictionary) -> void:
	var cup: bool = o.has("pts"); var next := _after.bind(r, o); var v: VBoxContainer = m.open("results", "", next, true, "podio"); m.stage.podium(r.order); m.stage.side = 4.1; var h := UI.hb(20); h.size_flags_vertical = Control.SIZE_EXPAND_FILL; h.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(h)
	var L := UI.vb(6); L.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(UI.grow(L, 1.15)); var pl: int = r.me.place; L.add_child(UI.title(UI.L("Vitória!") if pl == 1 else UI.L("%s lugar") % UI.ord(pl), 60, UI.GOLD if pl <= 3 else Color.WHITE)); L.add_child(UI.label(UI.L(Data.track(r.cfg.track).name), 24, UI.MUTED, UI.font_h)); L.add_child(_vfill())
	var R := UI.vb(10); h.add_child(UI.grow(UI.panel(R, Color(UI.PANEL, .94), 18, 16))); var body := UI.vb(10); R.add_child(UI.scroll(body))
	body.add_child(UI.title(UI.L("Recompensas"), 24)); 
	for q in o.lines: body.add_child(UI.hb(8, [UI.grow(UI.label(q[0], 19, UI.MUTED)), UI.label("+" + UI.money(q[1]), 21, Color.WHITE, UI.font_b)]))
	body.add_child(UI.panel(UI.hb(10, [UI.pic("item_moeda", 36), UI.grow(UI.label(UI.L("Total"), 24, UI.INK, UI.font_b)), UI.label("+" + UI.money(o.total), 32, UI.INK, UI.font_b)]), UI.GOLD, 10, 10))
	if cup: body.add_child(UI.hb(8, [UI.grow(UI.label(UI.L("Pontos do torneio"), 20)), UI.chip("+%d" % o.pts, UI.RED, Color.WHITE, 22)]))
	for i in o.open: body.add_child(UI.panel(UI.hb(10, [UI.pic("lock", 24, UI.INK), UI.grow(UI.label(UI.L("Nova pista: %s") % UI.L(Data.track(i).name), 19, UI.INK, UI.font_s))]), UI.GREEN, 10, 10))
	for g in o.goals: body.add_child(UI.panel(UI.hb(10, [UI.pic("target", 24, UI.INK), UI.grow(UI.wrap(UI.label("%s  +%s" % [UI.L(g.t), UI.money(g.r)], 18, UI.INK, UI.font_s)))]), UI.CYAN, 10, 10))
	body.add_child(UI.title(UI.L("Sua corrida"), 24)); var me: Dictionary = r.me
	for q in [["Tempo total", UI.clock(me.t)], ["Melhor volta", UI.clock(me.best) + ("  ·  " + UI.L("recorde") if o.record else "")], ["Velocidade máxima", "%d km/h" % int(me.top)], ["Ultrapassagens", str(me.over)], ["Miniturbos", str(me.minis)], ["Acertos feitos e recebidos", "%d / %d" % [me.hits, me.taken]]]: body.add_child(UI.hb(8, [UI.grow(UI.label(UI.L(q[0]), 18, UI.MUTED)), UI.label(q[1], 19, Color.WHITE, UI.font_s)]))
	body.add_child(UI.title(UI.L("Chegada"), 24)); body.add_child(_table(r.order.map(func(q): return {id = q.id, name = q.name, c = UI.tag(q.look)}), 9, r.order.map(func(q): return UI.clock(q.t))))
	var bs := UI.hb(10); R.add_child(bs)
	if not cup: bs.add_child(UI.button(UI.L("De novo"), func(): m.start_quick(int(r.cfg.track), int(r.cfg.laps)), "dark", "restart", 21, 60))
	bs.add_child(UI.grow(UI.button(UI.L("Continuar"), next, "main", "play", 26, 60)))
	if o.open.size(): m.get_tree().create_timer(1.2).timeout.connect(func(): Audio.play("desbloqueio"))
func _after(r: Dictionary, o: Dictionary) -> void:
	if not o.has("pts") and not o.has("cup_place"): quick(); return
	if o.has("cup_place"): _cup_end(r, o)
	else: _cup = int(r.cfg.cup); standings_screen()
func _cup_end(r: Dictionary, o: Dictionary) -> void:
	_cup = int(r.cfg.cup); var v: VBoxContainer = m.open("cupend", UI.L("Fim do campeonato"), cups, false, "podio"); var h := UI.hb(20); h.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(h); var L := UI.vb(14); L.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(UI.grow(L)); var pl: int = o.cup_place; var c: Array = Data.CUPS[_cup]
	var p := UI.pic("cup", 170, [UI.GOLD, Color("#dfe6f2"), Color("#e89a5a")][pl - 1] if pl <= 3 else UI.LINE); L.add_child(p); L.add_child(UI.label(UI.L(c[0]).to_upper(), 40, Color(c[2]).lightened(.3), UI.slant(), 1)); L.add_child(UI.label(UI.L("Campeão!") if pl == 1 else UI.L("%s no campeonato") % UI.ord(pl), 34, Color.WHITE, UI.font_b, 1)); L.add_child(UI.label("+" + UI.money(o.cup_prize), 40, UI.GOLD, UI.font_b, 1))
	for i in o.get("worlds", []): L.add_child(UI.panel(UI.label("%s  %s" % [UI.L("Pista especial aberta:"), UI.L(Data.track(i).name)], 21, UI.INK, UI.font_s, 1), UI.GREEN, 10, 10))
	if pl > 3: L.add_child(UI.wrap(UI.label(UI.L("Fique entre os três primeiros para abrir o próximo campeonato."), 19, UI.MUTED, null, 1)))
	h.add_child(UI.scroll(_table(o.final))); v.add_child(UI.button(UI.L("Continuar"), cups, "main", "play", 26, 62)); Audio.play("vitoria" if pl <= 3 else "derrota")
