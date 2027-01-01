extends Node
## Progresso e configurações. Grava em dois arquivos com assinatura; se um corromper, usa o outro.
const MAIN := "user://progresso.json"
const BACK := "user://progresso.bak"
const RACE := ["user://corrida_a.sav", "user://corrida_b.sav"]
signal changed
var d := {}
var recovered := false
var _dirty := false
var _slot := 0

static func fresh() -> Dictionary:
	return {
		v = 1, cash = 1500, name = "Você", names = Data.RIVALS.map(func(r): return r.name), first = true,
		cars = {faisca = {parts = {}, tyre = "rua", tyres = ["rua"], look = CarView.default_look(), own = {}}}, cur = "faisca",
		tracks = range(10), res = {}, cups = {}, run = {}, goals = [], trophies = 0,
		stats = {races = 0, wins = 0, podiums = 0, coins = 0, overtakes = 0, hits = 0, minis = 0, cups = 0, km = 0.0, time = 0.0, cash = 0, top = 0},
		set = defaults(),
	}
static func defaults() -> Dictionary:
	return {gfx = 2, shadow = 2, fx = true, fps = 60, scale = 100, vol = 90, music = 65, sfx = 90, motor = 70, m_music = false, m_sfx = false, m_motor = false,
		pads = {}, dead = 15, auto_pad = true, pad15 = false, steer = 0, sens = 100, invert = false, auto = true, size = 100, pos = {}, diff = 1, grow = 0, assist = true, vib = true, cam = 1, shake = true, lang = "pt", fpsview = false}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	d = fresh(); var l = _read(MAIN)
	if l == null:
		l = _read(BACK)
		if l != null: recovered = true
	if l != null: _merge(d, l)
	if not d.set.pad15: d.set.pad15 = true; d.set.auto_pad = true   # 1.5.0: soltar o freio volta a acelerar também no controle
	apply()
func _merge(base: Dictionary, over: Dictionary) -> void:
	for k in over:
		if base.has(k) and base[k] is Dictionary and over[k] is Dictionary and k in ["stats", "set"]: _merge(base[k], over[k])
		else: base[k] = over[k]
	if base.get("tracks") is Array: base.tracks = base.tracks.map(func(x): return int(x))
	if base.get("goals") is Array: base.goals = Array(base.goals)

func _read(p: String):
	if not FileAccess.file_exists(p): return null
	var s := FileAccess.get_file_as_string(p); var cut := s.find("\n")
	if cut < 32 or s.substr(cut + 1).md5_text() != s.substr(0, cut): return null
	var j = JSON.parse_string(s.substr(cut + 1))
	return j if j is Dictionary and j.has("cash") else null
func save() -> void:
	var body := JSON.stringify(d); var tmp := MAIN + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null: push_warning("sem gravação"); return
	f.store_string(body.md5_text() + "\n" + body); f.close()
	if _read(tmp) == null: return
	var dir := DirAccess.open("user://")
	if _read(MAIN) != null: dir.rename(MAIN, BACK)
	dir.rename(tmp, MAIN); _dirty = false
func touch() -> void: _dirty = true; changed.emit()
func _process(_dt: float) -> void: if _dirty: save()
func _notification(w: int) -> void: if w in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST] and not d.is_empty(): save()

# ---- corrida interrompida: dois arquivos alternados, vale o mais novo que estiver íntegro
func save_race(r: Dictionary) -> void:
	r.stamp = Time.get_unix_time_from_system(); var b := var_to_bytes(r); var h := HashingContext.new(); h.start(HashingContext.HASH_MD5); h.update(b)
	var f := FileAccess.open(RACE[_slot], FileAccess.WRITE)
	if f: f.store_buffer(h.finish()); f.store_buffer(b); f.close(); _slot = 1 - _slot
func load_race() -> Dictionary:
	var best := {}
	for p in RACE:
		if not FileAccess.file_exists(p): continue
		var b := FileAccess.get_file_as_bytes(p)
		if b.size() < 20: continue
		var h := HashingContext.new(); h.start(HashingContext.HASH_MD5); h.update(b.slice(16))
		if h.finish() != b.slice(0, 16): continue
		var r = bytes_to_var(b.slice(16))
		if r is Dictionary and r.has("sim") and r.get("ver", 0) == 1 and r.stamp > best.get("stamp", 0.0): best = r
	return best
func clear_race() -> void:
	for p in RACE: if FileAccess.file_exists(p): DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

# ---- progresso
func opt(k: String): return d.set[k]
func put(k: String, v) -> void: d.set[k] = v; apply(); touch()
func earn(n: int) -> void: d.cash = int(d.cash) + n; d.stats.cash = int(d.stats.cash) + n; touch()
func spend(n: int) -> bool:
	if int(d.cash) < n: return false
	d.cash = int(d.cash) - n; touch(); return true
func car() -> Dictionary: return d.cars[d.cur]
func has_track(i: int) -> bool: return i in d.tracks
func res(i: int) -> Dictionary: return d.res.get(str(i), {})

## O que falta para abrir a pista (só da 11ª em diante).
func need(i: int) -> String:
	var src := i - 10; var c := Data.CUPS[src / 5][0] as String; var tn := Data.track(src).name as String
	return UI.L("Vença em %s no torneio ou termine a %s no pódio") % [tn, UI.L(c)] if i % 5 == 4 else UI.L("Pódio em %s no torneio ou top 5 na %s") % [tn, UI.L(c)]
func _open(i: int, out: Array) -> void:
	if i < 50 and not has_track(i): d.tracks.append(i); out.append(i)
## Aplica o resultado de uma corrida de torneio; devolve as pistas abertas.
func unlock_by_race(track: int, place: int) -> Array:
	var out := []; var i := track + 10
	if place <= (1 if i % 5 == 4 else 3): _open(i, out)
	return out
func unlock_by_cup(cup: int, place: int) -> Array:
	var out := []
	for k in 5:
		var i := (cup + 2) * 5 + k
		if place <= (3 if k == 4 else 5): _open(i, out)
	return out
func cup_open(c: int) -> bool:
	if c == 0: return true
	if int(d.cups.get(str(c - 1), 99)) > 3: return false
	for k in 5: if not has_track(c * 5 + k): return false
	return true
func check_goals() -> Array:
	var out := []; d.stats.cars = d.cars.size(); d.stats.tracks = d.tracks.size()
	for g in Data.GOALS:
		if not g.id in d.goals and int(d.stats.get(g.k, 0)) >= g.n: d.goals.append(g.id); earn(g.r); out.append(g)
	return out

## Aplica vídeo e áudio.
func apply() -> void:
	var s: Dictionary = d.set; Engine.max_fps = int(s.fps)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	var vp := get_viewport()
	if vp:
		vp.scaling_3d_scale = clampf(float(s.scale) / 100.0, .5, 1.0) * [.70, .85, 1.0, 1.0][int(s.gfx)]
		vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][int(s.gfx)]
		RenderingServer.directional_shadow_atlas_set_size([1024, 1024, 2048, 4096][int(s.gfx)], true)
	for b in ["Master", "Music", "Sfx", "Motor"]:
		var i := AudioServer.get_bus_index(b)
		if i < 0: AudioServer.add_bus(); i = AudioServer.bus_count - 1; AudioServer.set_bus_name(i, b); AudioServer.set_bus_send(i, "Master")
		var k: String = {Master = "vol", Music = "music", Sfx = "sfx", Motor = "motor"}[b]; var v := float(s[k]) / 100.0
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v * v, .0001)))
		if b != "Master": AudioServer.set_bus_mute(i, bool(s["m_" + k]) or v <= 0.0)
