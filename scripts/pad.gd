extends Node
## Controle externo (USB ou Bluetooth): leitura, botões configuráveis por modelo e navegação nos menus.
## Um comando é guardado como "b:<botão>" ou "a:<eixo>:<+|->".
signal changed                         # conectou, desconectou ou passou a ser usado
signal captured(bind: String)          # resposta da tela que troca um botão
signal lost                            # o controle em uso caiu
const ACTIONS := [["left", "Virar à esquerda"], ["right", "Virar à direita"], ["gas", "Acelerar"], ["brake", "Frear e dar ré"], ["drift", "Derrapar"], ["jump", "Pular"], ["item", "Usar item"], ["cam", "Trocar câmera"], ["pause", "Pausar"]]
const DEFAULT := {left = "a:0:-", right = "a:0:+", gas = "a:5:+", brake = "a:4:+", drift = "b:10", item = "b:0", jump = "b:1", cam = "b:3", pause = "b:6"}
var active := false                    # último comando veio do controle (e não do toque)
var device := -1
var main: Node                         # tela principal, para a navegação
var _b := {}                           # botões apertados
var _a := {}                           # eixos
var _was := {}                         # ações apertadas no quadro anterior
var _hit := {}                         # ações que acabaram de ser apertadas
var _cap := false
var _cap_t := 0.0
var _rest := {}
var _dir := ""
var _rep := 0.0
var _last_pos := Vector2.INF
var _last_cur := ""
var _names := {}                       # nome e id guardados: somem quando o controle cai

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; Input.joy_connection_changed.connect(_conn)
	# a navegação por analógico e direcional é feita aqui, com repetição controlada
	for n in ["ui_left", "ui_right", "ui_up", "ui_down", "ui_accept", "ui_cancel"]:
		for e in InputMap.action_get_events(n):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion: InputMap.action_erase_event(n, e)
	for d in Input.get_connected_joypads(): _remember(d); device = d
func _remember(d: int) -> void: _names[d] = [Input.get_joy_name(d), Input.get_joy_guid(d)]
func _conn(d: int, on: bool) -> void:
	if on: _remember(d); device = d; changed.emit(); return
	if d != device: return
	var was := active; clear(); var l := Input.get_connected_joypads(); device = l[0] if l.size() else -1; active = false; changed.emit()
	if was: lost.emit()
func connected() -> bool: return device >= 0
func pad_name() -> String:
	if not connected(): return ""
	var n: String = _names.get(device, ["", ""])[0]; return n if n != "" else UI.L("Controle")
func pad_id() -> String:
	var q: Array = _names.get(device, ["", ""]); return q[1] if q[1] != "" else (q[0] if q[0] != "" else "padrao")
func clear() -> void: _b.clear(); _a.clear(); _was.clear(); _hit.clear(); _dir = ""
func _notification(w: int) -> void: if w in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]: clear()

# ---------------------------------------------------------------- botões configurados
func binds() -> Dictionary:
	var m := DEFAULT.duplicate(); var s: Dictionary = Store.opt("pads"); if s.has(pad_id()):
		var own: Dictionary = s[pad_id()]; m.merge(own, true)
		# configuração feita antes de existir o pulo: usa um botão que esteja livre
		if not own.has("jump"): for b in ["b:1", "b:2", "b:9", "b:7", "b:8"]: if not b in own.values(): m.jump = b; break
	return m
## Grava o comando; se já era de outra ação, as duas trocam.
func bind(action: String, v: String) -> String:
	var m := binds(); var old: String = m[action]; var other := ""
	for k in m: if k != action and m[k] == v: m[k] = old; other = k
	m[action] = v; var s: Dictionary = Store.opt("pads"); s[pad_id()] = m; Store.touch(); _was.clear(); return other
func reset_binds() -> void: var s: Dictionary = Store.opt("pads"); s.erase(pad_id()); Store.touch()
func _raw(v: String) -> float:
	var p := v.split(":")
	if p[0] == "b": return 1.0 if _b.get(int(p[1]), false) else 0.0
	return maxf(0.0, float(_a.get(int(p[1]), 0.0)) * (1.0 if p[2] == "+" else -1.0))
## Intensidade de 0 a 1, já sem a folga do analógico.
func strength(action: String) -> float:
	var v := binds()[action] as String; var x := _raw(v)
	if v.begins_with("b"): return x
	var dz: float = float(Store.opt("dead")) / 100.0; return clampf((x - dz) / (.96 - dz), 0, 1)
func held(action: String) -> bool: return strength(action) > .45
func just(action: String) -> bool: return _hit.get(action, false)
## Direção de -1 a 1. O direcional também vira, se não tiver outra função.
func steer() -> float:
	var s := strength("right") - strength("left"); s = signf(s) * pow(absf(s), 1.25)
	var used := binds().values()
	if s == 0.0:
		if _b.get(JOY_BUTTON_DPAD_LEFT, false) and not "b:%d" % JOY_BUTTON_DPAD_LEFT in used: s -= 1.0
		if _b.get(JOY_BUTTON_DPAD_RIGHT, false) and not "b:%d" % JOY_BUTTON_DPAD_RIGHT in used: s += 1.0
	return clampf(s, -1, 1)
func vibrate(ms: int) -> void: if connected(): Input.start_joy_vibration(device, clampf(ms / 90.0, .15, 1), clampf(ms / 130.0, .1, 1), clampf(ms / 1000.0, .05, .35))

static func is_ps(n: String) -> bool:
	n = n.to_lower()
	for k in ["playstation", "dualshock", "dualsense", "sony", "ps3", "ps4", "ps5"]: if k in n: return true
	return n == "wireless controller"
func label(v: String) -> String:
	var ps := is_ps(pad_name()); var p := v.split(":"); var i := int(p[1])
	if p[0] == "a":
		match i:
			0: return UI.L("Analógico esquerdo") + (" →" if p[2] == "+" else " ←")
			1: return UI.L("Analógico esquerdo") + (" ↓" if p[2] == "+" else " ↑")
			2: return UI.L("Analógico direito") + (" →" if p[2] == "+" else " ←")
			3: return UI.L("Analógico direito") + (" ↓" if p[2] == "+" else " ↑")
			4: return "L2" if ps else "LT"
			5: return "R2" if ps else "RT"
		return "%s %d%s" % [UI.L("Eixo"), i, p[2]]
	var x := ["A", "B", "X", "Y", "Select", "Guide", "Start", "L3", "R3", "LB", "RB"]
	if ps: x = [UI.L("Cruz"), UI.L("Círculo"), UI.L("Quadrado"), UI.L("Triângulo"), "Share", "PS", "Options", "L3", "R3", "L1", "R1"]
	if i < x.size(): return x[i]
	return {11: UI.L("Direcional") + " ↑", 12: UI.L("Direcional") + " ↓", 13: UI.L("Direcional") + " ←", 14: UI.L("Direcional") + " →"}.get(i, "%s %d" % [UI.L("Botão"), i + 1])

# ---------------------------------------------------------------- captura de um novo botão
func capture() -> void: _cap = true; _cap_t = 0.0; _rest = _a.duplicate()
func stop_capture() -> void: _cap = false
func capturing() -> bool: return _cap
func _got(v: String) -> void: _cap = false; get_viewport().set_input_as_handled(); captured.emit(v)

func _use(d: int) -> void:
	if d != device: device = d; clear(); if not _names.has(d): _remember(d)
	if not active: active = true; changed.emit()
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed and e.device != InputEvent.DEVICE_ID_EMULATION:
		if active: active = false; changed.emit(); var f := get_viewport().gui_get_focus_owner(); if f and not f is LineEdit: f.release_focus()
		return
	if e is InputEventJoypadButton:
		if e.pressed and (not active or e.device != device): _use(e.device)
		if e.device != device: return
		_b[e.button_index] = e.pressed
		if _cap:
			get_viewport().set_input_as_handled()
			if e.pressed and _cap_t > .3: _got("b:%d" % e.button_index)
			return
		if e.pressed and in_menu():
			if e.button_index == JOY_BUTTON_A: _nav("ui_accept")
			elif e.button_index == JOY_BUTTON_B: main.go_back()
	elif e is InputEventJoypadMotion:
		if absf(e.axis_value) > .5 and (not active or e.device != device): _use(e.device)
		if e.device != device: return
		_a[e.axis] = e.axis_value
		if _cap and _cap_t > .3 and absf(e.axis_value - float(_rest.get(e.axis, 0.0))) > .6 and absf(e.axis_value) > .5: _got("a:%d:%s" % [e.axis, "+" if e.axis_value > 0 else "-"])

# ---------------------------------------------------------------- menus
func in_menu() -> bool: return main != null and main.focus_scope() != null
func _nav(a: String) -> void:
	for on in [true, false]: var e := InputEventAction.new(); e.action = a; e.pressed = on; Input.parse_input_event(e)
func _process(dt: float) -> void:
	_cap_t += dt; _hit.clear()
	if connected():
		for q in ACTIONS: var h := held(q[0]); _hit[q[0]] = h and not _was.get(q[0], false); _was[q[0]] = h
	UI.focus_look(active)
	if just("pause") and main and main.race and main.race.paused: _hit.pause = false; main.race.resume()
	if not active or _cap or not in_menu(): _dir = ""; return
	var x := float(_a.get(0, 0.0)); var y := float(_a.get(1, 0.0)); var d := ""
	if _b.get(JOY_BUTTON_DPAD_LEFT, false) or (x < -.55 and absf(x) > absf(y)): d = "ui_left"
	elif _b.get(JOY_BUTTON_DPAD_RIGHT, false) or (x > .55 and absf(x) > absf(y)): d = "ui_right"
	elif _b.get(JOY_BUTTON_DPAD_UP, false) or y < -.55: d = "ui_up"
	elif _b.get(JOY_BUTTON_DPAD_DOWN, false) or y > .55: d = "ui_down"
	if d != _dir:
		_dir = d; _rep = .38
		if d != "": _nav(d)
	elif d != "":
		_rep -= dt
		if _rep <= 0.0: _rep = .11; _nav(d)
	if main.stage and main.cur == "garage" and absf(float(_a.get(2, 0.0))) > .25: main.stage.auto = false; main.stage.yaw += float(_a[2]) * dt * 3.0
	_keep_focus()
## Mantém um item selecionado na tela da frente, perto de onde estava antes de ela ser redesenhada.
func _keep_focus() -> void:
	var sc: Control = main.focus_scope(); var o := get_viewport().gui_get_focus_owner()
	if o and (sc == o or sc.is_ancestor_of(o)): _last_pos = o.global_position + o.size * .5; _last_cur = main.cur; return
	var l := _list(sc, []); if l.is_empty(): return
	var best: Control = null; var bd := INF; var same: bool = _last_cur == main.cur and _last_pos != Vector2.INF and sc == main.page
	for c in l:
		var p: Vector2 = c.global_position + c.size * .5
		var v := p.distance_to(_last_pos) if same else (p.y + p.x * .2 + (9000.0 if c.has_meta("back") else 0.0) - (5000.0 if c.has_meta("main") else 0.0))
		if v < bd: bd = v; best = c
	best.grab_focus()
func _list(n: Node, out: Array) -> Array:
	for c in n.get_children():
		if c is Control:
			if not c.visible or c.is_queued_for_deletion(): continue
			if c.focus_mode == Control.FOCUS_ALL and (not c is BaseButton or not c.disabled) and c.size.x > 1.0: out.append(c)
		_list(c, out)
	return out
