extends Node
class_name Bench
## Avaliação do aparelho: roda uma corrida de demonstração em níveis crescentes, mede e recomenda o maior que ficou estável.
## Nada é gravado durante o teste: os valores ficam em Store.trial e somem no fim, no cancelamento ou se o app sair.
const LEVELS := [
	{name = "Muito leve", set = {gfx = 0, shadow = 0, scale = 75, fx = false}},
	{name = "Leve", set = {gfx = 0, shadow = 0, scale = 100, fx = true}},
	{name = "Média", set = {gfx = 1, shadow = 1, scale = 100, fx = true}},
	{name = "Alta, sombras simples", set = {gfx = 2, shadow = 1, scale = 100, fx = true}},
	{name = "Alta, sombras completas", set = {gfx = 2, shadow = 2, scale = 100, fx = true}},
	{name = "Ultra", set = {gfx = 3, shadow = 2, scale = 100, fx = true}},
]
const WARM := 1.5
const SECS := 4.0
signal done(r: Dictionary)
var race: Race
var box: Control
var txt: Label
var bar: ProgressBar
var stop := false
var fake := Callable()           # testes: nível -> tempos de quadro
var res := {}                    # nível -> {fps, low, ok}

## Trabalho puro: dos tempos de quadro (segundos) para média, pior trecho e aprovação a 60 quadros.
static func score(dt: Array) -> Dictionary:
	if dt.size() < 10: return {fps = 0.0, low = 0.0, ok = false}
	var s := dt.duplicate(); s.sort(); var sum := 0.0
	for x in s: sum += x
	var n := maxi(1, int(s.size() * .05)); var w := 0.0
	for i in n: w += s[s.size() - 1 - i]
	var fps: float = s.size() / sum; var low := n / w
	return {fps = fps, low = low, ok = fps >= 57.0 and low >= 40.0}
## Teto pelo que se sabe do aparelho, antes de medir.
static func ceiling(ram_gb: float, crash_gfx: int) -> Array:
	var c := LEVELS.size() - 1; var why := ""
	if ram_gb > 0.0 and ram_gb < 3.5: c = 2; why = "O aparelho tem pouca memória."
	elif ram_gb > 0.0 and ram_gb < 5.5: c = 4; why = "A memória do aparelho não recomenda a Ultra."
	if crash_gfx >= 0:
		var k := 0
		for i in LEVELS.size(): if LEVELS[i].set.gfx < crash_gfx: k = i
		if k < c: c = k; why = "O jogo já fechou sozinho nesta versão com qualidade maior."
	return [c, why]
static func pick(r: Dictionary, hz: float) -> Dictionary:
	var best := -1
	for i in r: if r[i].ok: best = maxi(best, int(i))
	if best < 0: var s: Dictionary = LEVELS[0].set.duplicate(); s.fps = 30; return {level = 0, set = s, weak = true}
	var o: Dictionary = LEVELS[best].set.duplicate(); o.fps = 60
	for f in [90, 120]: if hz >= f - 2 and r[best].fps >= f * .96 and r[best].low >= f * .75: o.fps = f
	return {level = best, set = o, weak = false}
static func ram() -> float: return float(OS.get_memory_info().get("physical", 0)) / 1.0e9

func begin(m) -> void:
	m.cur = "bench"; m.back = cancel; m.ui.visible = false; Audio.music("")
	box = Control.new(); box.set_anchors_preset(Control.PRESET_FULL_RECT); box.mouse_filter = Control.MOUSE_FILTER_STOP; m.top.add_child(box)
	var v := UI.vb(10); v.custom_minimum_size.x = 620; txt = UI.label("", 21, Color.WHITE, null, 1); bar = ProgressBar.new(); bar.show_percentage = false; bar.custom_minimum_size.y = 12; bar.add_theme_stylebox_override("background", UI.box(Color(1, 1, 1, .15), 6)); bar.add_theme_stylebox_override("fill", UI.box(UI.CYAN, 6))
	for q in [UI.title(UI.L("Avaliando o aparelho"), 30, UI.GOLD), txt, bar, UI.label(UI.L("Leva cerca de um minuto. Deixe o jogo aberto na tela."), 17, UI.MUTED, null, 1), UI.button(UI.L("Cancelar"), cancel, "dark", "", 20, 50)]: v.add_child(q)
	var pn := UI.panel(v, Color(UI.PANEL, .94), 22, 14, UI.LINE); pn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); pn.grow_horizontal = Control.GROW_DIRECTION_BOTH; pn.grow_vertical = Control.GROW_DIRECTION_BEGIN; pn.offset_bottom = -24; box.add_child(pn)
	var crash := Store.crash_gfx(); var ce := ceiling(ram(), crash); var i: int = mini(2, ce[0]); var step := 1
	while not stop:
		txt.text = UI.L("Testando: %s") % UI.L(LEVELS[i].name); bar.value = 100.0 * res.size() / 4.0
		var dt: Array = fake.call(i) if fake.is_valid() else await _measure(i)
		if stop: break
		res[i] = score(dt)
		if res.size() == 1 and not res[i].ok: step = -1       # não passou no primeiro: desce em vez de subir
		if (step > 0 and not res[i].ok) or (step < 0 and res[i].ok): break
		i += step
		if i < 0 or i > int(ce[0]): break
	_clean(); m.ui.visible = true
	var r := {} if stop else pick(res, DisplayServer.screen_get_refresh_rate())
	if not stop: r.res = res; r.why = ce[1] if r.level == ce[0] else ""
	done.emit(r); queue_free()
func cancel() -> void: stop = true
func _notification(w: int) -> void: if w == NOTIFICATION_APPLICATION_PAUSED: stop = true
func _clean() -> void:
	if race: race.queue_free(); race = null
	if is_instance_valid(box): box.queue_free()
	Audio.stop_loops(); Store.trial = {}; Store.apply(); Store.mark("")
func _measure(i: int) -> Array:
	if race: race.queue_free(); race = null; await get_tree().process_frame
	Store.trial = LEVELS[i].set.duplicate(); Store.trial.fps = 0; Store.apply()
	# noite e chuva numa rua da cidade: a cena mais pesada do jogo
	race = Race.new(); race.demo = true; race.setup({mode = "quick", track = 2, laps = 9, diff = 1, tier = 5.0, sky = {night = true, rain = true}}); race.sim.autopilot = true
	add_child(race); race.set_process(false); race.layer.visible = false
	await race.prewarm(func(t): Store.mark("avaliação %s, %s" % [LEVELS[i].name, t]))
	if stop or race == null: return []
	while race.sim.time < 2.0: race.sim.step(); race.sim.events.clear()
	race.set_process(true); Store.mark("avaliação " + LEVELS[i].name); var t0 := Time.get_ticks_usec(); var last := t0; var out := []
	while not stop:
		await get_tree().process_frame
		var now := Time.get_ticks_usec(); var t := (now - t0) / 1.0e6
		if t > WARM: out.append((now - last) / 1.0e6)
		last = now; bar.value = 100.0 * (res.size() + minf(1.0, t / (WARM + SECS))) / 4.0
		if t > WARM + SECS: break
	return out
