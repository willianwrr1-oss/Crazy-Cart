extends Control
class_name Hud
## Painel da corrida: posição, volta, tempo, item, mini mapa, avisos e controles de toque.
signal pause_pressed
signal item_pressed
signal jump_pressed
var race
var k: Kart
var steer := 0.0
var gas := false
var brake := false
var gas_v := 0.0                 # gatilhos do controle são graduais
var brake_v := 0.0
var drift := false
var _t := 0.0
var _touch := {}                 # dedo -> botão
var _zones := {}                 # nome -> [centro, raio]
var _map := {}
var _map_r := Rect2()
var _banner: Label
var _banner_t := 0.0
var _toast := []
var _pos_pop := 0.0
var _last_place := 0
var _coin_pop := 0.0
var _coins := -1
var _icons := {}
var _safe := Vector4.ZERO        # esquerda, topo, direita, base
var _tilt := 0.0
var _item_press := 0.0
var _flash := Color.TRANSPARENT
var _brk := 0.0                   # há quanto tempo o freio está apertado
var _brk_lock := true            # sinal que já vem ligado, ou que não solta, é ignorado até soltar
const BRK_MAX := 2.5
var preview := false             # usado pela tela de posição dos botões

static func default_zones(sz: Vector2, s: Vector4, k: float) -> Dictionary:
	var L := s.x; var R := sz.x - s.z; var B := sz.y - s.w
	var auto: bool = Store.opt("auto"); var right := {gas = [Vector2(R - 92 * k, B - 98 * k), 74 * k], drift = [Vector2(R - 252 * k, B - 84 * k), 66 * k], brake = [Vector2(R - 392 * k, B - 66 * k), 48 * k], jump = [Vector2(R - 304 * k, B - 214 * k), 54 * k], item = [Vector2(R - 150 * k, B - 256 * k), 68 * k]}
	if auto: right.drift = [Vector2(R - 96 * k, B - 100 * k), 78 * k]; right.brake = [Vector2(R - 252 * k, B - 72 * k), 54 * k]; right.item = [Vector2(R - 130 * k, B - 270 * k), 72 * k]; right.jump = [Vector2(R - 284 * k, B - 204 * k), 58 * k]
	right.merge({left = [Vector2(L + 92 * k, B - 98 * k), 74 * k], right = [Vector2(L + 262 * k, B - 98 * k), 74 * k]}); return right

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	for n in Data.ITEMS: _icons[n] = UI.icon("item_" + n.trim_suffix("3"))
	_banner = UI.label("", 92, Color.WHITE, UI.slant(), 1); _banner.add_theme_constant_override("outline_size", 22); _banner.add_theme_color_override("font_outline_color", UI.INK); _banner.set_anchors_preset(Control.PRESET_FULL_RECT); _banner.offset_top = -210; add_child(_banner); _banner.visible = false
	resized.connect(layout); layout()
	if not preview: var b := UI.icon_btn("pause", func(): pause_pressed.emit(), 60, Color(0.05, 0.04, 0.18, .6)); b.name = "pause"; b.focus_mode = Control.FOCUS_NONE; add_child(b); layout()

func layout() -> void:
	var win := Vector2(DisplayServer.window_get_size()); var sr := DisplayServer.get_display_safe_area(); var f := size.y / maxf(win.y, 1.0)
	_safe = Vector4(18, 14, 18, 16)
	if OS.has_feature("mobile") and sr.size.x > 0: _safe = Vector4(maxf(18, sr.position.x * f), maxf(14, sr.position.y * f), maxf(18, (win.x - sr.end.x) * f), maxf(16, (win.y - sr.end.y) * f))
	var s: float = float(Store.opt("size")) / 100.0; _zones = default_zones(size, _safe, s); var ps: Dictionary = Store.opt("pos")
	for n in ps: if _zones.has(n): _zones[n][0] = Vector2(float(ps[n][0]) * size.x, float(ps[n][1]) * size.y)
	_map_r = Rect2(size.x - _safe.z - 250, _safe.y + 4, 176, 150)
	if race: _map = UI.map_points(race.track, _map_r.grow(-12))
	var b := get_node_or_null("pause"); if b: b.position = Vector2(size.x - _safe.z - 60, _safe.y + 4)

func mode() -> int: return int(Store.opt("steer"))
func visible_zone(n: String) -> bool:
	if n in ["left", "right"]: return mode() == 0
	if n == "gas": return not Store.opt("auto")
	return true

func _input(e: InputEvent) -> void:
	if preview or not is_visible_in_tree() or get_tree().paused: return
	if e is InputEventScreenTouch:
		if e.pressed:
			# segundo dedo não vira clique de mouse: a pausa também é lida aqui
			var pb := get_node_or_null("pause") as Control
			if pb and Rect2(pb.position, pb.size).grow(10).has_point(e.position): pause_pressed.emit(); return
			var best := ""; var bd := 1.28   # botões vizinhos: vale o mais perto do dedo
			for n in ["item", "jump", "brake", "drift", "gas", "left", "right"]:
				var q: float = e.position.distance_to(_zones[n][0]) / _zones[n][1]
				if visible_zone(n) and q < bd: bd = q; best = n
			_touch.erase(e.index)
			if best != "":
				for i in _touch.keys(): if _touch[i] == best: _touch.erase(i)   # toque antigo que não avisou que soltou
				_touch[e.index] = best
				if best == "item": item_pressed.emit(); _item_press = .2
				elif best == "jump": jump_pressed.emit()
			if mode() == 1 and not _touch.has(e.index) and e.position.x < size.x * .45 and e.position.y > size.y * .30: _touch[e.index] = "stick"; set_meta("sx", e.position.x); set_meta("sp", e.position); set_meta("cur", e.position.x)
		else: _touch.erase(e.index)
	elif e is InputEventScreenDrag:
		var n = _touch.get(e.index, "")
		if n == "stick": set_meta("cur", e.position.x)
		elif n in ["left", "right", "gas", "drift", "brake"]:
			for q in (["left", "right"] if n in ["left", "right"] else ["gas", "drift", "brake"]):
				if visible_zone(q) and e.position.distance_to(_zones[q][0]) < _zones[q][1] * 1.2: _touch[e.index] = q
func held(n: String) -> bool: return n in _touch.values()
func release_all() -> void: _touch.clear()
## Saiu do jogo ou voltou da pausa: nenhum botão continua apertado.
func _notification(w: int) -> void: if w in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_UNPAUSED, NOTIFICATION_PAUSED]: release_all()
## Teclado só no computador: no celular, uma tecla perdida ficaria apertada para sempre.
func _key(a: Key, b: Key) -> bool: return not OS.has_feature("mobile") and (Input.is_key_pressed(a) or Input.is_key_pressed(b))

func read_input(dt: float) -> void:
	var s := 0.0; var sens: float = float(Store.opt("sens")) / 100.0
	match mode():
		0:
			var t := float(held("right")) - float(held("left")); steer = move_toward(steer, t, dt * 7.0 * sens if t != 0.0 else dt * 10.0); s = steer
		1:
			s = clampf((float(get_meta("cur")) - float(get_meta("sx"))) / (95.0 / sens), -1, 1) if held("stick") else 0.0
		2:
			var g := Input.get_gravity(); if g == Vector3.ZERO: g = Input.get_accelerometer()
			_tilt = lerpf(_tilt, clampf(g.x / 9.8 * 2.7 * sens, -1, 1), 1.0 - exp(-14.0 * dt)); s = _tilt if absf(_tilt) > .05 else 0.0
	if Store.opt("invert"): s = -s
	if Pad.active: s = clampf(Pad.steer() * maxf(.6, sens), -1, 1) * (-1.0 if Store.opt("invert") else 1.0)
	var key := float(_key(KEY_RIGHT, KEY_D)) - float(_key(KEY_LEFT, KEY_A))
	if key != 0.0: s = key
	steer = s; drift = held("drift") or _key(KEY_SHIFT, KEY_SHIFT) or (Pad.active and Pad.held("drift"))
	brake = held("brake") or _key(KEY_DOWN, KEY_S)
	gas = held("gas") or held("drift") or _key(KEY_UP, KEY_W)
	gas_v = 1.0 if gas else 0.0; brake_v = 1.0 if brake else 0.0
	if Pad.active:
		gas_v = maxf(gas_v, Pad.strength("gas")); brake_v = maxf(brake_v, Pad.strength("brake")); gas = gas_v > .1; brake = brake_v > .2; brake_v = brake_v if brake else 0.0   # gatilho com folga não freia sozinho
		if Pad.just("item"): item_pressed.emit(); _item_press = .2
		if Pad.just("jump"): jump_pressed.emit()
		if Pad.just("pause"): pause_pressed.emit(); return
		if Pad.just("cam"):
			var c := (int(Store.opt("cam")) + 1) % 4; Store.put("cam", c); toast(UI.L("Câmera") + ": " + UI.L(["Perto", "Normal", "Longe", "Capô"][c]), UI.CYAN)
	# o freio vale só enquanto o botão está apertado; comando preso não segura o carro
	if not brake: _brk = 0.0; _brk_lock = false
	else:
		if race.sim.time < 0.0: _brk_lock = true
		_brk += dt
		if _brk > BRK_MAX:
			_brk_lock = true
			for i in _touch.keys(): if _touch[i] == "brake": _touch.erase(i)
	if _brk_lock: brake = false; brake_v = 0.0
	if Store.opt("auto_pad" if Pad.active else "auto") and not brake and race.sim.time >= 0.0: gas = true; gas_v = 1.0

func banner(t: String, c := Color.WHITE, secs := 1.2, sz := 92) -> void:
	_banner.text = t; _banner.add_theme_font_size_override("font_size", sz); _banner.modulate = c; _banner.visible = true; _banner_t = secs; _banner.pivot_offset = _banner.size * .5; _banner.scale = Vector2.ONE * 1.6
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_banner, "scale", Vector2.ONE, .28)
func toast(t: String, c := UI.GOLD) -> void: _toast.append([t, c, 1.6]); if _toast.size() > 3: _toast.pop_front()
func flash(c: Color) -> void: if Store.opt("fx"): _flash = c

func _process(dt: float) -> void:
	_t += dt
	if _banner_t > 0.0: _banner_t -= dt; if _banner_t <= .2: _banner.modulate.a = maxf(0.0, _banner_t / .2); if _banner_t <= 0.0: _banner.visible = false
	for i in range(_toast.size() - 1, -1, -1): _toast[i][2] -= dt; if _toast[i][2] <= 0.0: _toast.remove_at(i)
	if k:
		if k.place != _last_place: _last_place = k.place; _pos_pop = 1.0
		if k.coins > _coins and _coins >= 0: _coin_pop = 1.0
		_coins = k.coins
	_pos_pop = maxf(0, _pos_pop - dt * 3.5); _coin_pop = maxf(0, _coin_pop - dt * 5.0); _item_press = maxf(0, _item_press - dt); _flash.a = maxf(0, _flash.a - dt * 2.2)
	queue_redraw()

func _txt(t: String, p: Vector2, sz: int, c := Color.WHITE, f: Font = null, al := HORIZONTAL_ALIGNMENT_LEFT, ol := 8) -> float:
	f = f if f else UI.font_h; var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	if al == HORIZONTAL_ALIGNMENT_CENTER: p.x -= w * .5
	elif al == HORIZONTAL_ALIGNMENT_RIGHT: p.x -= w
	if ol > 0: draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, ol, Color(UI.INK, .85 * c.a))
	draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c); return w
func _slab(r: Rect2, c: Color, sk := 12.0) -> void: draw_colored_polygon(PackedVector2Array([r.position + Vector2(sk, 0), Vector2(r.end.x + sk, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), c)
func _btn(n: String, ic: String, c: Color, on: bool, a := 1.0) -> void:
	var z: Array = _zones[n]; var p: Vector2 = z[0]; var r: float = z[1] * (.93 if on else 1.0)
	draw_circle(p + Vector2(0, 5), r, Color(0, 0, 0, .22 * a)); draw_circle(p, r, Color(c, (.80 if on else .42) * a)); draw_arc(p, r - 2, 0, TAU, 48, Color(1, 1, 1, (.95 if on else .55) * a), 3.5, true)
	if ic != "": var s := r * .92; draw_texture_rect(UI.icon(ic), Rect2(p - Vector2(s, s) * .5, Vector2(s, s)), false, Color(1, 1, 1, .95 * a))

func _draw() -> void:
	if _zones.is_empty(): return
	if _flash.a > 0.0: draw_rect(Rect2(Vector2.ZERO, size), _flash)
	if k: _info()
	# controles
	if preview or not (k and k.done):
		if Pad.active and not preview: _pad_hint()
		elif visible_zone("left"): _btn("left", "left", UI.INK, held("left")); _btn("right", "right", UI.INK, held("right"))
		var touch := preview or not Pad.active
		if touch and visible_zone("gas"): _btn("gas", "gas", UI.GREEN, held("gas"))
		if touch: _btn("drift", "drift", Color("#7a2cf0"), held("drift")); _btn("brake", "brake", UI.RED, held("brake")); _btn("jump", "jump", Color("#0a9fd8"), held("jump"))
		if touch and mode() == 1 and held("stick"):
			var sp: Vector2 = get_meta("sp"); draw_line(sp - Vector2(95, 0), sp + Vector2(95, 0), Color(1, 1, 1, .35), 10, true); draw_circle(Vector2(clampf(float(get_meta("cur")), sp.x - 95, sp.x + 95), sp.y), 40, Color(1, 1, 1, .55))
		elif mode() == 1 and preview: _txt(UI.L("Arraste deste lado para virar"), Vector2(_safe.x + 40, size.y - 90), 24)
		var z: Array = _zones.item; var p: Vector2 = z[0]; var r: float = z[1]; var it := k.item if k else "melao_verde"; var hot := it != ""
		draw_circle(p + Vector2(0, 5), r, Color(0, 0, 0, .25)); draw_circle(p, r, Color(UI.INK, .72 if hot or (k and k.roul_t > 0) else .35)); draw_arc(p, r - 2, 0, TAU, 48, Color(UI.GOLD if hot else Color.WHITE, .95 if hot else .4), 5.0 + (sin(_t * 8.0) * 1.5 if hot else 0.0), true)
		if k and k.roul_t > 0.0: it = Data.ITEMS.keys()[int(_t * 16.0) % Data.ITEMS.size()]
		if it != "":
			var s := r * (1.45 + (.12 * sin(_t * 6.0) if hot else 0.0) - _item_press); draw_texture_rect(_icons[it], Rect2(p - Vector2(s, s) * .5, Vector2(s, s)), false)
			if k and k.item_n > 1: _txt("×%d" % k.item_n, p + Vector2(r * .45, r * .85), 34, UI.GOLD, UI.font_b, HORIZONTAL_ALIGNMENT_CENTER)

## Com o controle em uso, os botões de toque somem e o item mostra qual botão usar.
func _pad_hint() -> void:
	var z: Array = _zones.item; _txt(Pad.label(Pad.binds().item), z[0] + Vector2(0, z[1] + 30), 24, Color.WHITE, UI.font_b, HORIZONTAL_ALIGNMENT_CENTER)
	z = _zones.jump; _txt("%s: %s" % [UI.L("Pular"), Pad.label(Pad.binds().jump)], z[0] + Vector2(0, 10), 22, Color(1, 1, 1, .85), UI.font_b, HORIZONTAL_ALIGNMENT_CENTER)
	if race.sim.time < 0.0: _txt("%s: %s     %s: %s" % [UI.L("Acelerar"), Pad.label(Pad.binds().gas), UI.L("Derrapar"), Pad.label(Pad.binds().drift)], Vector2(size.x * .5, size.y - _safe.w - 110), 26, Color.WHITE, UI.font_h, HORIZONTAL_ALIGNMENT_CENTER)

func _info() -> void:
	var sim: Sim = race.sim; var x := _safe.x; var y := _safe.y; var tot := sim.karts.size()
	# posição
	var c: Color = [UI.GOLD, Color("#dfe6f2"), Color("#e89a5a")][k.place - 1] if k.place <= 3 else Color.WHITE; var ps := int(92 + 26 * _pos_pop)
	var w := _txt(str(k.place), Vector2(x + 6, y + 76), ps, c, UI.slant(), HORIZONTAL_ALIGNMENT_LEFT, 16); _txt(UI.ord(k.place).substr(1 if k.place < 10 else 2), Vector2(x + 12 + w, y + 40), 38, c, UI.slant(), HORIZONTAL_ALIGNMENT_LEFT, 10); _txt("/%d" % tot, Vector2(x + 14 + w, y + 76), 30, Color(1, 1, 1, .85), UI.font_h)
	# volta e moedas
	_slab(Rect2(x + 4, y + 92, 150, 34), Color(UI.INK, .62)); _txt("%s %d/%d" % [UI.L("VOLTA"), clampi(k.lap + 1, 1, sim.laps), sim.laps], Vector2(x + 22, y + 117), 25, Color.WHITE, UI.font_b, HORIZONTAL_ALIGNMENT_LEFT, 0)
	_slab(Rect2(x + 4, y + 131, 112, 34), Color(UI.INK, .62)); var cs := 26 + 10 * _coin_pop; draw_texture_rect(UI.icon("item_moeda"), Rect2(Vector2(x + 34, y + 148) - Vector2(cs, cs) * .5, Vector2(cs, cs)), false); _txt(str(k.coins), Vector2(x + 58, y + 157), 26, UI.GOLD, UI.font_b, HORIZONTAL_ALIGNMENT_LEFT, 0)
	# tempo
	_slab(Rect2(size.x * .5 - 82, y, 158, 40), Color(UI.INK, .62)); _txt(UI.clock(maxf(.001, k.done_t if k.done else sim.time)), Vector2(size.x * .5, y + 31), 32, Color.WHITE, UI.font_b, HORIZONTAL_ALIGNMENT_CENTER, 0)
	# vizinhos na classificação
	var yy := y + 176.0
	for o in sim.karts:
		var dp := o.place - k.place
		if absi(dp) == 1 and sim.time > 2.0 and not k.done:
			var gap := absf(o.prog - k.prog) / maxf(12.0, minf(o.vel.length(), 60.0)); var ry := yy + (0.0 if dp < 0 else 34.0); _slab(Rect2(x + 4, ry, 226, 29), Color(UI.INK, .5), 10); draw_rect(Rect2(x + 16, ry + 5, 8, 19), UI.tag(o.look))
			_txt("%d  %s" % [o.place, o.name.left(15)], Vector2(x + 32, ry + 22), 19, Color.WHITE, UI.font_h, HORIZONTAL_ALIGNMENT_LEFT, 0); _txt(("+" if dp > 0 else "-") + "%.1f" % gap, Vector2(x + 228, ry + 22), 19, UI.CYAN if dp < 0 else UI.MUTED, UI.font_h, HORIZONTAL_ALIGNMENT_RIGHT, 0)
	# mini mapa
	draw_style_box(UI.box(Color(UI.INK, .5), 14), _map_r)
	for q in _map.cuts: draw_polyline(q, Color(UI.GOLD, .8), 3, true)
	draw_polyline(_map.main, Color(0, 0, 0, .5), 9, true); draw_polyline(_map.main, Color.WHITE, 5, true); draw_circle(_map.main[0], 5, UI.RED)
	for s in sim.shots: if s.kind == "caveira": draw_circle(Vector2(s.pos.x, s.pos.z) * _map.k + _map.off, 5, Color("#b07bff"))
	for s in sim.shots: if s.kind == "melao_azul": draw_circle(Vector2(s.pos.x, s.pos.z) * _map.k + _map.off, 5, Color("#3f8bff"))
	for o in sim.karts: if o != k: var p := Vector2(o.pos.x, o.pos.z) * _map.k + _map.off as Vector2; draw_circle(p, 6.5, UI.INK); draw_circle(p, 5, UI.tag(o.look))
	var me := Vector2(k.pos.x, k.pos.z) * _map.k + _map.off as Vector2; draw_circle(me, 9.5, UI.INK); draw_circle(me, 7.5, UI.GOLD); draw_circle(me, 3, UI.RED)
	# velocímetro
	var cx := size.x * .5; var by := size.y - _safe.w; var v := absf(k.speed()) * Sim.KMH; var fr := clampf(v / 290.0, 0, 1); var n := 26
	for i in n:
		var a := float(i) / n; var bx := cx - 130 + i * 10.0; var col := (UI.CYAN.lerp(UI.GOLD, a * 1.4) if a < .7 else UI.RED) if a < fr else Color(1, 1, 1, .16); var h := 8.0 + 14.0 * a
		draw_colored_polygon(PackedVector2Array([Vector2(bx + 5, by - 6 - h), Vector2(bx + 13, by - 6 - h), Vector2(bx + 8, by - 6), Vector2(bx, by - 6)]), col)
	_txt("%d" % v, Vector2(cx + 6, by - 32), 54, UI.CYAN if k.boost_t > 0 else Color.WHITE, UI.slant(), HORIZONTAL_ALIGNMENT_RIGHT, 12); _txt("km/h", Vector2(cx + 14, by - 34), 22, Color.WHITE, UI.font_h, HORIZONTAL_ALIGNMENT_LEFT, 8)
	# carga do miniturbo
	if k.drift != 0:
		var lv := Sim.mini_level(k.drift_t); var p := Vector2(cx, by - 98); var full := clampf(k.drift_t / 2.6, 0, 1); draw_rect(Rect2(p.x - 80, p.y, 160, 8), Color(0, 0, 0, .45)); draw_rect(Rect2(p.x - 80, p.y, 160 * full, 8), [Color.WHITE, Color("#ffd23f"), Color("#35d6ff"), Color("#ff4fd8")][lv])
	# avisos
	if k.wrong_t > 1.2 and fmod(_t, .7) < .45: _txt(UI.L("CONTRAMÃO"), Vector2(cx, size.y * .34), 66, UI.RED, UI.slant(), HORIZONTAL_ALIGNMENT_CENTER, 18)
	for s in sim.shots:
		if (s.kind in ["melao_amarelo", "caveira"] and s.tg == k.id) or (s.kind == "melao_azul" and k.place == 1):
			var ds: float = (s.pos - k.pos).length()
			if sim.eta(s, k) < .6 and not k.air:   # hora de pular
				_txt(UI.L("PULE!"), Vector2(cx, size.y * .42), 74, UI.CYAN, UI.slant(), HORIZONTAL_ALIGNMENT_CENTER, 18)
				if _zones.has("jump") and not Pad.active: draw_arc(_zones.jump[0], _zones.jump[1] + 10.0, 0, TAU, 48, UI.GOLD, 9.0, true)
			if ds < 90.0 and fmod(_t, maxf(.14, ds / 160.0)) < .1: draw_texture_rect(_icons[s.kind], Rect2(cx - 38, by - 176, 76, 76), false); _txt("!", Vector2(cx + 52, by - 118), 56, UI.RED, UI.font_b)
	var rem: float = sim.laps * sim.track.length - k.prog
	if rem < 260.0 and not k.done: _slab(Rect2(cx - 96, y + 48, 184, 32), UI.RED); _txt(UI.L("CHEGADA") + "  %d m" % rem, Vector2(cx, y + 73), 24, Color.WHITE, UI.font_b, HORIZONTAL_ALIGNMENT_CENTER, 0)
	for i in _toast.size(): var q: Array = _toast[i]; _txt(q[0], Vector2(cx, y + 118 + i * 36 - (1.6 - q[2]) * 6), 30, Color(q[1], clampf(q[2] * 3, 0, 1)), UI.slant(), HORIZONTAL_ALIGNMENT_CENTER, 10)
	if Store.opt("fpsview"): _txt("%d fps" % Engine.get_frames_per_second(), Vector2(x + 6, size.y * .60), 20, Color.WHITE)
