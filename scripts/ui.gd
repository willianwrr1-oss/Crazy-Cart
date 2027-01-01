extends RefCounted
class_name UI
## Identidade visual, textos traduzidos e peças de interface.
const INK := Color("#0e0b2e")
const PANEL := Color("#1a1550")
const LINE := Color("#3b2f94")
const RED := Color("#ff2d55")
const GOLD := Color("#ffc21a")
const CYAN := Color("#19e3ff")
const GREEN := Color("#2fd86b")
const MUTED := Color("#b7b1e6")
static var font_b: FontFile = load("res://assets/fonts/BarlowCondensed-ExtraBold.ttf")
static var font_h: FontFile = load("res://assets/fonts/BarlowCondensed-Bold.ttf")
static var font_t: FontFile = load("res://assets/fonts/Barlow-Medium.ttf")
static var font_s: FontFile = load("res://assets/fonts/Barlow-SemiBold.ttf")
static var _lang := {}
static var _slant: FontVariation

static func slant() -> Font:
	if _slant == null: _slant = FontVariation.new(); _slant.base_font = font_b; _slant.variation_transform = Transform2D(Vector2(1, 0), Vector2(.18, 1), Vector2.ZERO)
	return _slant
## Tradução: a chave é o texto em português.
static func L(s: String) -> String:
	var l: String = Engine.get_main_loop().root.get_node("Store").d.set.lang if Engine.get_main_loop().root.has_node("Store") and not Engine.get_main_loop().root.get_node("Store").d.is_empty() else "pt"
	if l == "pt": return s
	if _lang.is_empty(): _lang = JSON.parse_string(FileAccess.get_file_as_string("res://assets/lang.json"))
	var e = _lang.get(s); return s if e == null else e[0 if l == "en" else 1]
static var _ic := {}
static func icon(n: String) -> Texture2D:
	if not _ic.has(n): _ic[n] = load("res://assets/ui/%s.%s" % [n, "png" if n.begins_with("item_") or n in ["logo", "icon", "cifrao"] else "svg"])
	return _ic[n]
static func money(n: int) -> String:
	var s := str(absi(n)); var o := ""
	while s.length() > 3: o = "." + s.right(3) + o; s = s.left(-3)
	return ("-" if n < 0 else "") + s + o
static func clock(t: float) -> String:
	if t <= 0.0: return "--:--.--"
	return "%d:%02d.%02d" % [int(t) / 60, int(t) % 60, int(fmod(t, 1.0) * 100)]
static func ord(n: int) -> String:
	if L("º") == "º": return "%dº" % n
	return str(n) + (["th", "st", "nd", "rd"][n] if n < 4 else "th")

## Deixa o item selecionável pelo controle; a moldura só aparece quando ele está em uso.
static var _fs: StyleBoxFlat
static func foc(c: Control) -> void:
	if _fs == null: _fs = StyleBoxFlat.new(); _fs.draw_center = false; _fs.set_corner_radius_all(12); _fs.set_border_width_all(4); _fs.border_color = Color.TRANSPARENT; _fs.set_expand_margin_all(0)
	c.focus_mode = Control.FOCUS_ALL
	if c is Button: c.add_theme_stylebox_override("focus", _fs)
	else: c.focus_entered.connect(func(): c.modulate = Color(1.5, 1.5, .7) if _look else Color.WHITE); c.focus_exited.connect(func(): c.modulate = Color.WHITE)
static var _look := false
static func focus_look(on: bool) -> void:
	if _fs == null or on == _look and not on: return
	if on != _look: (Engine.get_main_loop() as SceneTree).set_group("rolagem", "follow_focus", on)   # seguir o item só com o controle; no toque, brigaria com o dedo
	_look = on; _fs.border_color = Color(1, 1, 1, .72 + .28 * sin(Time.get_ticks_msec() * .008)) if on else Color.TRANSPARENT
static func box(c: Color, rad := 10, border := Color.TRANSPARENT, bw := 0, skew := 0.0, pad := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(rad); s.skew = Vector2(skew, 0); s.corner_detail = 6; s.anti_aliasing_size = .7
	if bw > 0: s.border_color = border; s.set_border_width_all(bw)
	s.content_margin_left = pad; s.content_margin_right = pad; s.content_margin_top = pad * .55; s.content_margin_bottom = pad * .55; return s
static func label(t: String, size := 20, c := Color.WHITE, f: Font = null, al := 0) -> Label:
	var l := Label.new(); l.text = t; size = maxi(size, 17); l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", c); l.add_theme_font_override("font", f if f else font_t)
	l.horizontal_alignment = al as HorizontalAlignment; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l
static func title(t: String, size := 34, c := Color.WHITE) -> Label: return label(t.to_upper(), size, c, slant())
static func wrap(l: Label) -> Label: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; return l
static func grow(c: Control, r := 1.0) -> Control: c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; c.size_flags_stretch_ratio = r; return c
static func hb(sep := 10, kids := []) -> HBoxContainer:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", sep)
	for k in kids: h.add_child(k)
	return h
static func vb(sep := 10, kids := []) -> VBoxContainer:
	var h := VBoxContainer.new(); h.add_theme_constant_override("separation", sep)
	for k in kids: h.add_child(k)
	return h
static func panel(kid: Control, c := PANEL, pad := 16, rad := 14, border := Color.TRANSPARENT) -> PanelContainer:
	var p := PanelContainer.new(); var s := box(c, rad, border, 2 if border.a > 0 else 0, 0, pad); s.content_margin_top = pad; s.content_margin_bottom = pad; p.add_theme_stylebox_override("panel", s); p.add_child(kid); return p
static func space(w := 0, h := 0) -> Control: var c := Control.new(); c.custom_minimum_size = Vector2(w, h); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; return c
static func pic(n: String, size := 28, c := Color.WHITE) -> TextureRect:
	var t := TextureRect.new(); t.texture = icon(n); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.custom_minimum_size = Vector2(size, size); t.modulate = c; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; return t

## kind: main (vermelho), gold, dark, ghost
static func button(t: String, fn: Callable, kind := "dark", ic := "", size := 24, h := 58) -> Button:
	var b := Button.new(); b.text = t.to_upper() if kind != "ghost" else t; b.custom_minimum_size.y = h; foc(b)
	b.add_theme_font_override("font", slant() if kind in ["main", "gold"] else font_h); b.add_theme_font_size_override("font_size", size)
	var c: Color = {main = RED, gold = GOLD, dark = Color("#2a2275"), ghost = Color(1, 1, 1, .07)}[kind]; var tx := INK if kind == "gold" else Color.WHITE; var sk := .16 if kind in ["main", "gold"] else 0.0
	for st in [["normal", c], ["hover", c.lightened(.06)], ["pressed", c.darkened(.22)], ["disabled", Color("#2b2858")]]:
		var s := box(st[1], 10, Color.WHITE, 0, sk, 20); s.shadow_color = Color(0, 0, 0, .28); s.shadow_size = 3; s.shadow_offset = Vector2(0, 3)
		if kind in ["main", "gold"] and st[0] != "disabled": s.border_width_bottom = 5; s.border_color = c.darkened(.28)
		if st[0] == "pressed": s.shadow_size = 0
		b.add_theme_stylebox_override(st[0], s)
	for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: b.add_theme_color_override(n, tx)
	b.add_theme_color_override("font_disabled_color", Color("#8d88bd"))
	if ic != "":
		b.icon = icon(ic); b.expand_icon = false; b.add_theme_constant_override("icon_max_width", int(size * 1.25)); b.add_theme_constant_override("h_separation", 12)
		for n in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color"]: b.add_theme_color_override(n, tx if not ic.begins_with("item_") else Color.WHITE)
	if kind in ["main", "gold"]: b.set_meta("main", true)
	b.pressed.connect(func(): Engine.get_main_loop().root.get_node("Audio").play("toque", .7)); b.pressed.connect(fn); return b
static func icon_btn(ic: String, fn: Callable, size := 58, c := Color("#2a2275")) -> Button:
	var b := button("", fn, "dark", "", 22, size); b.custom_minimum_size = Vector2(size, size); var t := pic(ic, int(size * .46)); t.set_anchors_preset(Control.PRESET_FULL_RECT); t.offset_left = size * .26; t.offset_right = -size * .26; t.offset_top = size * .26; t.offset_bottom = -size * .26; b.add_child(t)
	b.add_theme_stylebox_override("normal", box(c, 12)); return b
## key: a lista guarda a posição quando a tela é redesenhada depois de uma escolha.
static var _at := {}
static func scroll(kid: Control, key := "") -> ScrollContainer:
	var s := ScrollContainer.new(); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.size_flags_vertical = Control.SIZE_EXPAND_FILL; s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.scroll_deadzone = 14; s.follow_focus = _look; s.add_to_group("rolagem"); kid.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.add_child(kid)
	var bar := s.get_v_scroll_bar(); bar.custom_minimum_size.x = 6; _drag_through(kid)
	if key != "": s.ready.connect(_keep.bind(s, key), CONNECT_ONE_SHOT)
	return s
static func _keep(s: ScrollContainer, key: String) -> void:
	for i in 2:
		await (Engine.get_main_loop() as SceneTree).process_frame
		if not is_instance_valid(s) or not s.is_inside_tree(): return
	if _at.has(key): s.scroll_vertical = _at[key]
	s.get_v_scroll_bar().value_changed.connect(func(v): _at[key] = int(v))
## Cartões e botões dentro da lista deixam o toque seguir até ela: arrastar o dedo rola, tocar escolhe.
## Barras de ajuste e campos de texto continuam com o toque só para eles.
static func _drag_through(n: Node) -> void:
	if n is Slider or n is LineEdit or n is ScrollContainer: return
	if n is Control and n.mouse_filter == Control.MOUSE_FILTER_STOP: n.mouse_filter = Control.MOUSE_FILTER_PASS
	if not n.child_entered_tree.is_connected(_drag_through): n.child_entered_tree.connect(_drag_through)
	for c in n.get_children(): _drag_through(c)
## Barra de atributo com ganho em destaque.
static func bar(v: float, mx: float, add := 0.0, c := CYAN, h := 12) -> Control:
	var w := Control.new(); w.custom_minimum_size = Vector2(60, h); w.size_flags_horizontal = Control.SIZE_EXPAND_FILL; w.size_flags_vertical = Control.SIZE_SHRINK_CENTER; w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.draw.connect(func():
		var n := 20; var g := 3.0; var bw := (w.size.x - g * (n - 1)) / n; var a := v / mx * n; var b := (v + add) / mx * n
		for i in n:
			var x := i * (bw + g); var col := Color(1, 1, 1, .12)
			if i < roundf(minf(a, b)): col = c
			elif i < roundf(b): col = GREEN
			elif i < roundf(a): col = RED
			w.draw_colored_polygon(PackedVector2Array([Vector2(x + 3, 0), Vector2(x + bw + 3, 0), Vector2(x + bw, h), Vector2(x, h)]), col))
	return w
static func chip(t: String, c: Color, tx := Color.WHITE, size := 17) -> PanelContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", box(c, 6, Color.WHITE, 0, .14, 12)); p.add_child(label(t, size, tx, font_h, 1)); p.size_flags_vertical = Control.SIZE_SHRINK_CENTER; return p
static func swatch(c: Color, on: bool, fn: Callable, size := 46) -> Button:
	var b := Button.new(); b.custom_minimum_size = Vector2(size, size); foc(b)
	for st in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(st, box(c, 10, Color.WHITE if on else Color(1, 1, 1, .18), 4 if on else 2))
	b.pressed.connect(func(): Engine.get_main_loop().root.get_node("Audio").play("toque", .6)); b.pressed.connect(fn); return b
## Desenho do traçado de uma pista num retângulo.
static func outline(t, sz: Vector2, c := Color.WHITE, w := 5.0) -> Control:
	var o := Control.new(); o.custom_minimum_size = sz; o.mouse_filter = Control.MOUSE_FILTER_IGNORE
	o.draw.connect(func():
		var mp := map_points(t, Rect2(Vector2(8, 8), o.size - Vector2(16, 16)))
		for q in mp.cuts: o.draw_polyline(q, GOLD, w * .6, true)
		o.draw_polyline(mp.main, c, w, true); o.draw_circle(mp.main[0], w * 1.3, RED))
	return o
## Contorno cru da pista; as telas usam o que já vem pronto em assets/mapas.json (tools/maps.gd).
static func raw_map(t: Track) -> Dictionary:
	var m := PackedVector2Array(); var cs := []
	for i in range(0, t.main.n, 5): m.append(Vector2(t.main.pos[i].x, t.main.pos[i].z))
	for c in t.cuts:
		var q := PackedVector2Array()
		for i in range(0, c.path.n, 4): q.append(Vector2(c.path.pos[i].x, c.path.pos[i].z))
		cs.append(q)
	return {pts = m, cuts = cs, len = t.length}
static func map_points(t, r: Rect2) -> Dictionary:
	if t is Track: t = raw_map(t)
	var b := Rect2(t.pts[0], Vector2.ZERO)
	for p in t.pts: b = b.expand(p)
	var k := minf(r.size.x / b.size.x, r.size.y / b.size.y); var off := r.get_center() - b.get_center() * k; var x := Transform2D(0.0, Vector2(k, k), 0.0, off); var m: PackedVector2Array = x * (t.pts as PackedVector2Array); m.append(m[0])
	return {main = m, cuts = t.cuts.map(func(q): return x * (q as PackedVector2Array)), k = k, off = off}
## Cor de identificação: a principal, ou a segunda quando a principal é quase preta.
static func tag(l: Dictionary) -> Color:
	var c := Color(str(l.c)); return c if c.get_luminance() > .06 else Color(str(l.c2))
