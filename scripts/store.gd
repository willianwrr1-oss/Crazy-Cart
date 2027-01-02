extends Node
## Progresso e configurações. Grava em dois arquivos com assinatura; se um corromper, usa o outro.
const V := preload("res://scripts/version.gd")
const MAIN := "user://progresso.json"
const BACK := "user://progresso.bak"
const RACE := ["user://corrida_a.sav", "user://corrida_b.sav"]
signal changed
var d := {}
var recovered := false
var _dirty := false
var _slot := 0
# Registro de falha: a etapa em andamento fica num arquivo; se o app reabrir e ela ainda estiver lá, ele fechou sozinho.
const STEP := "user://etapa.txt"
const FAIL := "user://falha.txt"
var crashed := ""
var _step := ""
var session := 0                 # corridas desde que o app abriu
func mark(t: String) -> void:
	_step = t; _write(STEP, "" if t == "" else "%s | v%s | %s | memória livre %d MB, vídeo %d MB | qualidade %d, sombra %d | corridas %d, nesta abertura %d, %d min | programas %d" % [Time.get_datetime_string_from_system(), V.NAME, t, int(OS.get_memory_info().get("available", 0) / 1e6), int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6), int(opt("gfx")), int(opt("shadow")), int(d.stats.races), session, Time.get_ticks_msec() / 60000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE) + RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION)])
func _write(p: String, t: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f: f.store_string(t); f.close()
func _check_crash() -> void:
	crashed = FileAccess.get_file_as_string(STEP) if FileAccess.file_exists(STEP) else ""
	if crashed == "": return
	var old := FileAccess.get_file_as_string(FAIL) if FileAccess.file_exists(FAIL) else ""
	_write(FAIL, (crashed + "\n" + old).left(3000)); _write(STEP, "")
## Menor qualidade em que esta versão já fechou sozinha; -1 se nunca.
func crash_gfx() -> int:
	var out := -1
	if FileAccess.file_exists(FAIL):
		for l in FileAccess.get_file_as_string(FAIL).split("\n"):
			if not ("| v%s |" % V.NAME) in l or not "qualidade " in l: continue
			var q := int(l.get_slice("qualidade ", 1)); out = q if out < 0 else mini(out, q)
	return out
## Texto que o jogador pode copiar e enviar.
func report() -> String:
	if not FileAccess.file_exists(FAIL): return ""
	return "Kart Racer %s (%d)\n%s, Android %s\n%s, %s\n%s\n\n%s" % [V.NAME, V.CODE, OS.get_model_name(), OS.get_version(), RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version(), str(DisplayServer.window_get_size()), FileAccess.get_file_as_string(FAIL)]

static func fresh() -> Dictionary:
	return {
		v = 1, cash = 1500, name = "Você", names = Data.RIVALS.map(func(r): return r.name), first = true,
		cars = {faisca = {parts = {}, tyre = "rua", tyres = ["rua"], look = CarView.default_look(), own = {}}}, cur = "faisca",
		v16 = true, tracks = [0, 1], res = {}, cups = {}, run = {}, goals = [], trophies = 0,
		stats = {races = 0, wins = 0, podiums = 0, coins = 0, overtakes = 0, hits = 0, minis = 0, cups = 0, tracks = 2, worlds = 0, km = 0.0, time = 0.0, cash = 0, top = 0},
		set = defaults(),
	}
static func defaults() -> Dictionary:
	return {gfx = 2, shadow = 2, fx = true, fps = 60, scale = 100, vol = 90, music = 65, sfx = 90, motor = 70, m_music = false, m_sfx = false, m_motor = false,
		pads = {}, dead = 15, auto_pad = true, pad15 = false, steer = 0, sens = 100, invert = false, auto = true, size = 100, pos = {}, diff = 1, grow = 0, assist = true, auto_tyre = true, vib = true, cam = 1, shake = true, lang = "pt", fpsview = false}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	d = fresh(); var l = _read(MAIN)
	if l == null:
		l = _read(BACK)
		if l != null: recovered = true
	if l != null:
		_merge(d, l)
		if not l.has("v16"): _to_16()
	if not d.set.pad15: d.set.pad15 = true; d.set.auto_pad = true   # 1.5.0: soltar o freio volta a acelerar também no controle
	if not d.has("v181"):     # colocação do jogo rápido passa a ser guardada à parte; o que já estava visível fica
		for k in d.res: if d.res[k].has("place") and not d.res[k].has("quick"): d.res[k].quick = d.res[k].place
		d.v181 = true; _dirty = true
	apply(); _check_crash(); get_tree().root.size_changed.connect(apply)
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
func _notification(w: int) -> void:
	if w in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST] and not d.is_empty():
		save()
		if _step != "": _write(STEP, "")      # saiu pelo sistema: não é falha
	elif w == NOTIFICATION_APPLICATION_RESUMED and _step != "": mark(_step)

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
		if r is Dictionary and r.has("sim") and r.get("ver", 0) == 2 and r.stamp > best.get("stamp", 0.0): best = r
	return best
func clear_race() -> void:
	for p in RACE: if FileAccess.file_exists(p): DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

# ---- progresso
var trial := {}                  # valores do teste do aparelho: valem, mas nunca são gravados
func opt(k: String): return trial.get(k, d.set[k])
func put(k: String, v) -> void: d.set[k] = v; apply(); touch()
func earn(n: int) -> void: d.cash = int(d.cash) + n; d.stats.cash = int(d.stats.cash) + n; touch()
func spend(n: int) -> bool:
	if int(d.cash) < n: return false
	d.cash = int(d.cash) - n; touch(); return true
func car() -> Dictionary: return d.cars[d.cur]
## Pneu que o carro usa numa pista: no automático, o de maior aderência entre os comprados para ele; no manual, o escolhido.
func tyre_for(track: int, sk: Dictionary) -> String:
	var c := car(); var best: String = c.tyre
	if not opt("auto_tyre"): return best
	var su := Data.surf(track, sk); var rn: bool = sk.get("rain", false); var g := Data.grip(best, su, rn)
	for id in c.tyres:
		var v := Data.grip(id, su, rn)
		if v > g + .001: g = v; best = id
	return best
func has_track(i: int) -> bool: return i in d.tracks if i < Data.BASE else champion(Data.cup_of(i))
## Pistas especiais: só o título (1º lugar) da copa abre as duas dela. Vale para os dois modos e para títulos já conquistados.
func champion(c: int) -> bool: return int(d.cups.get(str(c), 99)) == 1
func open_count() -> int:
	var n: int = d.tracks.size()
	for c in Data.CUPS.size(): if champion(c): n += 2
	return n
func res(i: int) -> Dictionary: return d.res.get(str(i), {})

## Da 1.5.0 para a 1.6.0: a ordem das pistas mudou. Recordes e títulos vão junto pelo nome; só fica aberto o que foi conquistado com pódio.
func _to_16() -> void:
	var names := Data.TRACKS.map(func(t): return t[0]); var cn := Data.CUPS.map(func(c): return c[0]); var r := {}; var c := {}
	for k in d.res: if int(k) < 50: r[str(names.find(Data.OLD_TRACKS[int(k)]))] = d.res[k]
	for k in d.cups: if int(k) < 10: c[str(cn.find(Data.OLD_CUPS[int(k)]))] = d.cups[k]
	d.res = r; d.cups = c; d.tracks = [0, 1]; d.v16 = true
	if d.run.has("cup"): d.run.cup = cn.find(Data.OLD_CUPS[int(d.run.cup)])
	var seq := r.keys().map(func(x): return int(x)); seq.sort()
	for i in seq: open_by(i, int(r[str(i)].get("place", 99)))
	_dirty = true
## O que falta para abrir a pista.
func need(i: int) -> String:
	if i >= Data.BASE: return UI.L("Seja campeão da %s (1º lugar) para abrir") % UI.L(Data.CUPS[Data.cup_of(i)][0])
	return UI.L("Termine a %s entre os três primeiros, no jogo rápido") % UI.L(Data.track(i - 1).name)
## Pódio no jogo rápido abre a pista seguinte (o torneio não chama isto desde a 1.8.1). Devolve as que abriram.
func open_by(track: int, place: int) -> Array:
	var out := []
	if place <= 3 and track < Data.BASE:
		for i in [track, track + 1]: if i < Data.BASE and not has_track(i): d.tracks.append(i); out.append(i)
	return out
func cup_open(c: int) -> bool: return c == 0 or int(d.cups.get(str(c - 1), 99)) <= 3 or d.cups.has(str(c))
## Clima sorteado para a próxima corrida: muda a cada corrida disputada e aparece antes da largada.
func sky(track: int) -> Dictionary: return Data.sky(track, int(d.stats.races))
func cup_sky(c: int, k: int) -> Dictionary:
	var run: Dictionary = d.run; var on: bool = run.has("cup") and int(run.cup) == c
	return Data.sky(Data.cup_track(c, k), 0 if int(d.stats.races) == 0 and c == 0 and k == 0 else 1000 * (c + 1) + k * 31 + (int(run.get("seed", 0)) if on else 0))
func check_goals() -> Array:
	var out := []; d.stats.cars = d.cars.size(); d.stats.tracks = open_count(); d.stats.worlds = open_count() - d.tracks.size()
	for g in Data.GOALS:
		if not g.id in d.goals and int(d.stats.get(g.k, 0)) >= g.n: d.goals.append(g.id); earn(g.r); out.append(g)
	return out

## Aplica vídeo e áudio.
func apply() -> void:
	var s: Dictionary = d.set.duplicate(); s.merge(trial, true); Engine.max_fps = int(s.fps)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	var vp := get_viewport()
	if vp:
		# tablet: a cena 3D não passa de Full HD (menos na Ultra). Os menus e botões continuam na resolução da tela
		var px := float(vp.size.x) * float(vp.size.y); var cap := minf(1.0, sqrt(2.1e6 / maxf(px, 1.0))) if int(s.gfx) < 3 else 1.0
		vp.scaling_3d_scale = clampf(float(s.scale) / 100.0, .5, 1.0) * minf(cap, [.70, .85, 1.0, 1.0][int(s.gfx)])
		vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][int(s.gfx)]
		RenderingServer.directional_shadow_atlas_set_size([1024, 1024, 2048, 4096][int(s.gfx)], true)
	for b in ["Master", "Music", "Sfx", "Motor"]:
		var i := AudioServer.get_bus_index(b)
		if i < 0: AudioServer.add_bus(); i = AudioServer.bus_count - 1; AudioServer.set_bus_name(i, b); AudioServer.set_bus_send(i, "Master")
		var k: String = {Master = "vol", Music = "music", Sfx = "sfx", Motor = "motor"}[b]; var v := float(s[k]) / 100.0
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v * v, .0001)))
		if b != "Master": AudioServer.set_bus_mute(i, bool(s["m_" + k]) or v <= 0.0)
