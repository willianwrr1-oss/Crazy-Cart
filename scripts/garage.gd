extends RefCounted
class_name Garage
## Garagem e loja: carros, peças, pneus e visual, com prévia no carro antes da compra.
var m: Node
var tab := "Carros"
var ret: Callable
var pick := ""                  # carro em prévia
var try_look := {}              # visual em prévia
var try_part := ""
var try_tyre := ""
const TABS := [["Carros", "garage"], ["Peças", "motor"], ["Pneus", "pneu"], ["Pintura", "tinta"], ["Adesivos", "bolt"], ["Rodas", "gear"], ["Aerofólio", "drift"], ["Para-choque", "podium"], ["Efeitos", "turbo"], ["Piloto", "people"]]
func show(back_to := Callable()) -> void:
	ret = back_to if back_to.is_valid() else m.home
	pick = Store.d.cur; draw()
func owned() -> bool: return Store.d.cars.has(pick)
func draw() -> void:
	try_look = {}; try_part = ""; try_tyre = ""; var v: VBoxContainer = m.open("garage", UI.L("Garagem"), ret, true); m.stage.side = 1.15; m.stage.dist = 6.9; m.stage.high = 1.75; m.stage.auto = true; _preview()
	var h := UI.hb(14); h.size_flags_vertical = Control.SIZE_EXPAND_FILL; h.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(h); var tl := UI.vb(6); var ts := UI.scroll(tl, "abas"); ts.size_flags_horizontal = Control.SIZE_FILL; ts.custom_minimum_size.x = 190; h.add_child(ts)
	for t in TABS: tl.add_child(UI.button(UI.L(t[0]), _go.bind(t[0]), "main" if t[0] == tab else "dark", t[1], 18, 46))
	var mid := UI.vb(6); mid.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(UI.grow(mid, 1.35)); var drag := Control.new(); drag.size_flags_vertical = Control.SIZE_EXPAND_FILL; drag.mouse_filter = Control.MOUSE_FILTER_STOP; drag.gui_input.connect(func(e): if e is InputEventMouseMotion and e.button_mask != 0: m.stage.auto = false; m.stage.yaw += e.relative.x * .012); mid.add_child(drag); var info := UI.vb(5); info.name = "info"; mid.add_child(UI.panel(info, Color(UI.INK, .72), 14, 14)); _info(info)
	var side := UI.vb(8); h.add_child(UI.grow(UI.panel(side, Color(UI.PANEL, .94), 14, 16)))
	match tab:
		"Carros": _cars(side)
		"Peças": _parts(side, info)
		"Pneus": _tyres(side, info)
		"Pintura": _paint(side, info)
		"Piloto": _pilot(side)
		"Adesivos": _look(side, "dec", range(Data.DECALS.size()).map(func(i): return [Data.DECALS[i][0], Data.DECALS[i][1]]))
		"Rodas": _look(side, "rim", Data.RIMS.map(func(x): return [x[1], x[2]]))
		"Aerofólio": _look(side, "wing", Data.WINGS.map(func(x): return [x[1], x[2]]))
		"Para-choque": _look(side, "bump", Data.BUMPS.map(func(x): return [x[1], x[2]]))
		"Efeitos": _look(side, "fx", Data.FX.map(func(x): return [x[0], x[1]]))
func _go(t: String) -> void:
	tab = t
	if not owned(): pick = Store.d.cur
	draw()
func _g() -> Dictionary: return Store.d.cars[pick] if owned() else {parts = {}, tyre = "rua", look = _stock(pick), tyres = ["rua"], own = {}}
static func _stock(id: String) -> Dictionary:
	var l := CarView.default_look(); var q: Array = {faisca = ["#e8202e", "#f4f6fa"], zangao = ["#ffc21a", "#1b1f2a"], duna = ["#12c4b8", "#ff6a13"], rolo = ["#17b34f", "#f4f6fa"], trovao = ["#2447e8", "#ffc21a"], flecha = ["#f4f6fa", "#e8202e"], cometa = ["#7a2cf0", "#19e3ff"], imperador = ["#1b1f2a", "#ffc21a"], tatu = ["#8a5a2b", "#ffc21a"], raposa = ["#ff6a13", "#f4f6fa"], tornado = ["#1d9bf0", "#b7ff3c"], tita = ["#e8202e", "#1b1f2a"]}[id]; l.c = q[0]; l.c2 = q[1]; return l
func _preview() -> void:
	var g := _g(); var l: Dictionary = g.look.duplicate(); l.merge(try_look, true); m.stage.show_car(pick, l, Data.tyre(try_tyre if try_tyre != "" else g.tyre).model)
func _info(p: VBoxContainer) -> void:
	for c in p.get_children(): c.queue_free()
	var c := Data.car(pick); var g := _g(); var a := Data.stats(pick, g.parts, g.tyre); var parts: Dictionary = g.parts.duplicate()
	if try_part != "": parts[try_part] = int(parts.get(try_part, 0)) + 1
	var b := Data.stats(pick, parts, try_tyre if try_tyre != "" else g.tyre); p.add_child(UI.hb(10, [UI.title(UI.L(c.name), 30), UI.grow(UI.label(UI.L(c.desc), 16, UI.MUTED))])); var gr := GridContainer.new(); gr.columns = 2; gr.add_theme_constant_override("h_separation", 22); gr.add_theme_constant_override("v_separation", 4); p.add_child(gr)
	var ga := 0.0; var gb := 0.0
	for i in 7: ga += a.grip[i]; gb += b.grip[i]
	for q in [["Velocidade", a.vmax - 160, 88.0, b.vmax - a.vmax], ["Aceleração", a.acc, 13.0, b.acc - a.acc], ["Curvas", a.turn, 10.6, b.turn - a.turn], ["Estabilidade", a.stab, 12.4, b.stab - a.stab], ["Derrapagem", a.drift, 12.4, b.drift - a.drift], ["Peso", a.weight, 11.6, b.weight - a.weight], ["Recuperação", a.recov, 11.6, b.recov - a.recov], ["Freios", a.brake, 9.5, b.brake - a.brake], ["Turbo", (a.boost - .9) * 20.0, 9.0, (b.boost - a.boost) * 20.0], ["Aderência", (ga / 7.0 - .7) * 30.0, 9.0, (gb - ga) / 7.0 * 30.0]]:
		var l := UI.label(UI.L(q[0]), 15, UI.MUTED); l.custom_minimum_size.x = 92; gr.add_child(UI.grow(UI.hb(8, [l, UI.bar(q[1], q[2], q[3], UI.CYAN, 10)])))
func _refresh() -> void: _preview(); var i: Node = m.page.find_child("info", true, false); _info(i) if i else null
## Botão de compra: avisa quando falta dinheiro.
func _buy(t: String, price: int, fn: Callable) -> Button:
	var can: bool = int(Store.d.cash) >= price
	return UI.button("%s  %s" % [t, UI.money(price)], _pay.bind(price, fn), "gold" if can else "dark", "item_moeda", 23, 58)
func _pay(price: int, fn: Callable) -> void:
	if not Store.spend(price):
		Audio.play("erro"); m.scr.dialog(UI.L("Falta dinheiro"), UI.L("Faltam %s. Dispute o torneio para ganhar mais.") % UI.money(price - int(Store.d.cash)), [[UI.L("Certo"), func(): pass, "main"]]); return
	Audio.play("compra"); fn.call(); Store.check_goals(); Store.touch(); draw()
func _row(t: String, sub: String, on: bool, right: Control, fn: Callable) -> Button:
	var b := Button.new(); UI.foc(b); b.custom_minimum_size.y = 56; for s in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(s, UI.box(Color("#3a2fa0") if on else Color(1, 1, 1, .06), 10, UI.GOLD if on else Color.TRANSPARENT, 2 if on else 0))
	var h := UI.hb(10, [UI.grow(UI.vb(0, [UI.label(t, 20, Color.WHITE, UI.font_h)] + ([UI.label(sub, 14, UI.MUTED)] if sub != "" else [])))]); 
	if right: h.add_child(right)
	h.set_anchors_preset(Control.PRESET_FULL_RECT); h.offset_left = 12; h.offset_right = -12; h.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.get_child(0).mouse_filter = Control.MOUSE_FILTER_IGNORE; h.get_child(0).alignment = BoxContainer.ALIGNMENT_CENTER; b.add_child(h); b.pressed.connect(func(): Audio.play("toque", .7); fn.call()); return b
func _price(v: int) -> Control: var h := UI.hb(4, [UI.pic("item_moeda", 20), UI.label(UI.money(v), 19, UI.GOLD, UI.font_b)]); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; return h
func _cars(p: VBoxContainer) -> void:
	var l := UI.vb(6); p.add_child(UI.scroll(l, "garagem " + tab))
	for c in Data.CARS:
		var has: bool = Store.d.cars.has(c.id); var r: Control = UI.pic("check", 24, UI.GREEN) if c.id == Store.d.cur else (UI.label(UI.L("Seu"), 17, UI.MUTED) if has else _price(c.price))
		l.add_child(_row(UI.L(c.name), "%d km/h" % int(c.vmax), c.id == pick, r, _pick_car.bind(c.id)))
	if not owned(): p.add_child(_buy(UI.L("Comprar"), Data.car(pick).price, func(): Store.d.cars[pick] = {parts = {}, tyre = "rua", tyres = ["rua"], look = _stock(pick), own = {}}; Store.d.cur = pick))
func _pick_car(id: String) -> void:
	pick = id
	if Store.d.cars.has(id): Store.d.cur = id; Store.touch()
	draw()
func _parts(p: VBoxContainer, info: VBoxContainer) -> void:
	var l := UI.vb(8); p.add_child(UI.scroll(l, "garagem " + tab)); var g := _g()
	for k in Data.PARTS:
		var d: Dictionary = Data.PARTS[k]; var lv := int(g.parts.get(k, 0)); var mx: int = d.lv.size() - 1; var box := UI.vb(6); var top := UI.hb(10, [UI.pic(d.icon, 30, UI.CYAN), UI.grow(UI.vb(0, [UI.label("%s: %s" % [UI.L(d.name), UI.L(d.lv[lv][0])], 19, Color.WHITE, UI.font_h), UI.label(UI.L(d.desc), 14, UI.MUTED)])), UI.label("%d/%d" % [lv, mx], 20, UI.GOLD, UI.font_b)]); box.add_child(top); box.add_child(UI.bar(lv, mx, 1.0 if lv < mx else 0.0, UI.CYAN, 8))
		if lv < mx:
			var see := UI.button(UI.L("Ver ganho"), func(): try_part = k; _info(info), "ghost", "", 16, 46); var by := _buy(UI.L(d.lv[lv + 1][0]), d.lv[lv + 1][1], func(): g.parts[k] = lv + 1); by.add_theme_font_size_override("font_size", 18); by.custom_minimum_size.y = 46; by.clip_text = true; box.add_child(UI.hb(8, [see, UI.grow(by)]))
		else: box.add_child(UI.label(UI.L("No máximo"), 16, UI.GREEN))
		l.add_child(UI.panel(box, Color(1, 1, 1, .05), 10, 12))
func _tyres(p: VBoxContainer, info: VBoxContainer, sel := "") -> void:
	for c in p.get_children(): c.queue_free()
	var g := _g(); sel = sel if sel != "" else g.tyre; var l := UI.vb(6); var auto: bool = Store.opt("auto_tyre"); p.add_child(m.scr._toggle(UI.L("Pneu automático"), "auto_tyre", func(): _tyres(p, info, sel)))
	p.add_child(UI.wrap(UI.label(UI.L("Em cada pista, o carro usa o melhor pneu que você comprou para ele.") if auto else UI.L("O carro corre sempre com o pneu marcado."), 15, UI.MUTED))); p.add_child(UI.scroll(l, "garagem " + tab))
	for t in Data.TYRES:
		var r: Control = UI.pic("check", 24, UI.GREEN) if t.id == g.tyre or (auto and t.id in g.tyres) else (null if t.id in g.tyres else _price(t.price))
		l.add_child(_row(UI.L(t.name), UI.L(t.desc), t.id == sel, r, _pick_tyre.bind(p, info, t.id)))
	var ty := Data.tyre(sel); var gr := GridContainer.new(); gr.columns = 2; gr.add_theme_constant_override("h_separation", 14); p.add_child(gr)
	for i in 7: var lb := UI.label(UI.L(["Asfalto", "Molhado", "Terra", "Areia", "Neve", "Gelo", "Energia"][i]), 14, UI.MUTED); lb.custom_minimum_size.x = 96; lb.clip_text = true; gr.add_child(UI.grow(UI.hb(6, [lb, UI.bar(ty.grip[i] - .5, .68, 0, UI.GREEN if ty.grip[i] >= 1.05 else (UI.CYAN if ty.grip[i] >= .9 else UI.RED), 9)])))
	if not sel in g.tyres: p.add_child(_buy(UI.L("Comprar"), ty.price, func(): g.tyres.append(sel); g.tyre = sel))
func _pick_tyre(p: VBoxContainer, info: VBoxContainer, id: String) -> void:
	var g := _g()
	if id in g.tyres: g.tyre = id; try_tyre = ""; Store.touch()
	else: try_tyre = id
	_tyres(p, info, id); _refresh()
func _paint(p: VBoxContainer, info: VBoxContainer) -> void:
	var g := _g(); var l := UI.vb(10); p.add_child(UI.scroll(l, "garagem " + tab))
	for q in [["Cor principal", "c"], ["Segunda cor", "c2"]]:
		l.add_child(UI.label(UI.L(q[0]), 18, UI.MUTED)); var f := HFlowContainer.new(); f.add_theme_constant_override("h_separation", 7); f.add_theme_constant_override("v_separation", 7); l.add_child(f)
		for c in Data.PAINTS: f.add_child(UI.swatch(Color(c), g.look[q[1]] == c, func(): g.look[q[1]] = c; Store.touch(); draw(), 42))
	l.add_child(UI.label(UI.L("Acabamento"), 18, UI.MUTED)); _options(l, p, "fin", Data.FINISH)
func _look(p: VBoxContainer, key: String, opts: Array) -> void: var l := UI.vb(6); p.add_child(UI.scroll(l, "garagem " + tab)); _options(l, p, key, opts)
func _options(l: VBoxContainer, p: VBoxContainer, key: String, opts: Array) -> void:
	var g := _g(); var own: Array = g.own.get(key, [0]); own = own.map(func(x): return int(x)); var rows := []; var slot := UI.vb(0); p.add_child(slot)
	for i in opts.size():
		var has := i in own; var on: bool = int(g.look[key]) == i; var rt: Control = UI.pic("check", 22, UI.GREEN) if on else (null if has else _price(opts[i][1]))
		var tap := func():
			for c in slot.get_children(): c.queue_free()
			if has: g.look[key] = i; Store.touch(); draw(); return
			try_look = {key: i}; _preview()
			for r in rows:
				var me: bool = rows.find(r) == i
				for s in ["normal", "hover"]: r.add_theme_stylebox_override(s, UI.box(Color("#3a2fa0") if me else Color(1, 1, 1, .06), 10, UI.CYAN if me else Color.TRANSPARENT, 2))
			slot.add_child(_buy(UI.L("Comprar"), opts[i][1], func(): own.append(i); g.own[key] = own; g.look[key] = i))
		var b := _row(UI.L(opts[i][0]), "", on, rt, tap)
		b.custom_minimum_size.y = 48; rows.append(b); l.add_child(b)
func _pilot(p: VBoxContainer) -> void:
	var g := _g(); var l := UI.vb(10); p.add_child(UI.scroll(l, "garagem " + tab)); l.add_child(UI.label(UI.L("Capacete"), 18, UI.MUTED)); var f := HFlowContainer.new(); f.add_theme_constant_override("h_separation", 7); f.add_theme_constant_override("v_separation", 7); l.add_child(f)
	for c in Data.PAINTS: f.add_child(UI.swatch(Color(c), g.look.helm == c, func(): g.look.helm = c; Store.touch(); draw(), 42))
	l.add_child(UI.label(UI.L("Enfeite"), 18, UI.MUTED)); var gr := GridContainer.new(); gr.columns = 2; gr.add_theme_constant_override("h_separation", 7); gr.add_theme_constant_override("v_separation", 7); l.add_child(gr); var nm := ["Orelhas de gato", "Moicano", "Chifres", "Antenas", "Hélice", "Barbatana", "Coroa", "Coelho", "Fones", "Boné"]
	for i in 10: var b := _row(UI.L(nm[i]), "", int(g.look.orn) == i, null, func(): g.look.orn = i; Store.touch(); draw()); b.custom_minimum_size.y = 46; gr.add_child(UI.grow(b))
