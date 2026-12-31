extends Node3D
class_name Stage
## Palco 3D dos menus, da garagem e do pódio.
var cam := Camera3D.new()
var turn := Node3D.new()
var car: CarView
var yaw := 2.5
var auto := true
var side := 0.0             # desloca o carro para o lado livre da tela
var dist := 6.6
var high := 1.5
var t := 0.0
var props: Array = []
var confetti: Array = []

func _ready() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/stage_sky.gdshader"); var sky := Sky.new(); sky.sky_material = sm; sky.radiance_size = Sky.RADIANCE_SIZE_128; e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("#9a8cff"); e.ambient_light_energy = .55; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = .95; e.glow_enabled = int(Store.opt("gfx")) > 0; e.glow_intensity = .7; e.glow_hdr_threshold = 1.0; e.adjustment_enabled = true; e.adjustment_saturation = 1.15
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-52, 35, 0); l.light_energy = 1.35; l.light_color = Color("#fff1dc"); l.shadow_enabled = true; l.directional_shadow_max_distance = 30.0; l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; add_child(l)
	for a in [[Vector3(-5, 2.5, -4), "#ff2d8a"], [Vector3(5, 2.5, -4), "#19c8ff"]]:
		var o := OmniLight3D.new(); o.position = a[0]; o.light_color = Color(a[1]); o.light_energy = 5.0; o.omni_range = 11.0; add_child(o)
	var f := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(160, 160); f.mesh = pm; var fm := ShaderMaterial.new(); fm.shader = load("res://shaders/stage_floor.gdshader"); f.material_override = fm; add_child(f)
	add_child(turn); var d := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 2.75; cm.bottom_radius = 2.95; cm.height = .16; cm.radial_segments = 64; d.mesh = cm; d.position.y = .08; d.material_override = Models.tinted("dark", Color("#2a2270")); d.name = "disc"; add_child(d)
	var r := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 2.72; tm.outer_radius = 2.82; r.mesh = tm; r.position.y = .16; r.name = "ring"; r.material_override = Models.tinted("glow", UI.GOLD); add_child(r)
	cam.fov = 34; add_child(cam); cam.current = true; _place(1.0)
func show_car(id: String, look: Dictionary, tyre := "liso") -> void:
	if car: car.queue_free()
	car = CarView.new(); turn.add_child(car); car.position.y = .16; car.build(id, look, tyre)
func _place(k: float) -> void:
	var c := Vector3(0, .72, 0); var p := Vector3(sin(0.0), 0, 1) * dist; p.y = high; var off := Vector3(side, 0, 0); cam.position = cam.position.lerp(p + off, k); cam.rotation = Vector3(atan2(c.y - high, dist), 0, 0)
func _process(dt: float) -> void:
	t += dt; if auto: yaw += dt * .45
	turn.rotation.y = yaw; _place(1.0 - exp(-6.0 * dt))
	if car: car.animate(dt * 1.5 if auto else 0.0, sin(t * .7) * .5, 0, 0, sin(t * 3.0) * .004)
	for p in props: p.car.animate(0, sin(t * 2.0 + p.i) * .4, sin(t * 5.0 + p.i) * .02, 0, absf(sin(t * 4.0 + p.i * .8)) * (.10 if p.i == 0 else .05))
func podium(order: Array) -> void:
	if car: car.queue_free(); car = null
	auto = false; yaw = 0.0; get_node("disc").visible = false; get_node("ring").visible = false; var m := Models.node("podium"); turn.add_child(m)
	var at := [[0.0, 2.4], [-3.6, 1.6], [3.6, 1.0]]
	for i in 3:
		var q: Dictionary = order[i]; var v := CarView.new(); turn.add_child(v); v.build(q.car, q.look, Data.tyre(q.tyre).model); v.position = Vector3(at[i][0], at[i][1], 0); v.rotation.y = PI + [-.35, -.5, .5][i]; v.scale = Vector3.ONE * .86; props.append({car = v, i = i})
		var l := Label3D.new(); l.text = str(i + 1); l.font = UI.font_b; l.font_size = 190; l.pixel_size = .006; l.outline_size = 0; l.modulate = UI.INK; l.position = Vector3(at[i][0], at[i][1] * .5 + .1, 1.72); turn.add_child(l)
	for x in [-6.0, 6.0]:
		for c in [UI.GOLD, UI.RED, UI.CYAN]: var e := Fx.emitter({n = 40, life = 3.2, size = .17, c = c, c2 = Color(c, .6), v = 11.0, spread = 32.0, g = -5.0, dir = Vector3(-signf(x) * .35, 1, .15)}); turn.add_child(e); e.position = Vector3(x, .2, -1); e.emitting = true
	dist = 16.5; high = 3.4; cam.position = Vector3(0, 7, 24)
