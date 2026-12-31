extends Node3D
class_name KartNode
## Representação de um competidor: carro, partículas, som do motor, escudo e marcas de pneu.
var k: Kart
var view: CarView
var tilt := Node3D.new()
var motor := AudioStreamPlayer3D.new()
var smoke: Array = []
var spark: Array = []
var flame: Array = []
var dust: Array = []
var bubble: MeshInstance3D
var shadow: MeshInstance3D
var tag: Label3D
var rpm := .3
var squash := 0.0
var t := 0.0
var up := Vector3.UP
var skid := 0.0
var local := false
var fx := true
var _lvl := -1

func setup(kart: Kart, use_fx: bool, dust_c: Color) -> void:
	k = kart; fx = use_fx; local = k.human
	add_child(tilt); view = CarView.new(); tilt.add_child(view); view.build(k.car, k.look, Data.tyre(k.tyre).model)
	motor.stream = Audio.stream("motor_%d" % Data.car(k.car).sound, true); motor.bus = "Motor"; motor.unit_size = 9.0 if not local else 60.0; motor.max_distance = 75.0; motor.volume_db = -3.0 if local else -5.0; add_child(motor)
	if motor.is_inside_tree(): motor.play(randf())
	bubble = MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 1.75; s.height = 3.1; s.radial_segments = 24; s.rings = 12; bubble.mesh = s; bubble.position.y = .75; bubble.scale = Vector3(1, 1, 1.35)
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/bubble.gdshader"); bubble.material_override = m; bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; bubble.visible = false; tilt.add_child(bubble)
	shadow = MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(3.0, 4.6); shadow.mesh = q; var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.albedo_color = Color(0, 0, 0, .5); sm.albedo_texture = Fx.soft(); shadow.material_override = sm; shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(shadow)
	var w: Array = view.info.wheels[1]
	if fx:
		for sx in [-1.0, 1.0]:
			var at := Vector3(w[0] * sx, .15, -float(w[1]) + .3)
			var e := Fx.emitter({n = 14 if local else 8, life = .7, size = .75, c = Color(1, 1, 1, .55), v = 1.8, spread = 40.0, g = 1.2, grow = 3.0, tex = Fx.puff(), dir = Vector3(0, 1, .6)}); e.position = at; tilt.add_child(e); smoke.append(e)
			e = Fx.emitter({n = 14 if local else 8, life = .65, size = .8, c = Color(dust_c, .8), v = 3.0, spread = 35.0, g = -1.0, grow = 2.6, tex = Fx.puff(), dir = Vector3(0, 1, 1)}); e.position = at; tilt.add_child(e); dust.append(e)
			if local:
				e = Fx.emitter({n = 22, life = .28, size = .17, c = Color(1, .8, .2), v = 7.5, spread = 28.0, g = -14.0, add = true, dir = Vector3(sx * .5, .8, 1)}); e.position = at; tilt.add_child(e); spark.append(e)
	for p in view.exhausts():
		var e := Fx.emitter({n = 12 if local else 7, life = .20, size = .40, c = Color(view.flame_color.lightened(.4), 1), c2 = Color(view.flame_color, 0), v = 5.0, spread = 8.0, add = true, grow = .2, dir = Vector3(0, 0, 1), local = true}); e.position = p; view.body.add_child(e); flame.append(e)
	if not local:
		tag = Label3D.new(); tag.text = k.name; tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED; tag.font = UI.font_b; tag.font_size = 44; tag.outline_size = 14; tag.pixel_size = .0085; tag.position.y = 2.35; tag.modulate = UI.tag(k.look).lightened(.35); tag.outline_modulate = Color(0, 0, 0, .8); tag.no_depth_test = false; add_child(tag)

func _emit(a: Array, on: bool) -> void: for e in a: if e.emitting != on: e.emitting = on

func update(f: float, dt: float, sim: Sim, cam: Vector3) -> void:
	t += dt; var p := k.ppos.lerp(k.pos, f)
	if k.ppos.distance_squared_to(k.pos) > 25.0: p = k.pos
	var yaw := lerp_angle(k.pyaw, k.yaw, f); var P := sim.track.path(k.pid); var i := k.idx
	var n := (Vector3.UP - P.right[i] * P.bank[i] - P.tan[i] * P.slope[i]).normalized() if not k.air else Vector3.UP
	for r in sim.track.ramps:
		if k.pid == 0 and not k.air and i - int(r.i) >= 0 and i - int(r.i) <= 3 and absf(P.lat(k.pos, i) - float(r.l)) < 2.9: n = (n - P.tan[i] * .184).normalized()
	up = up.lerp(n, 1.0 - exp(-(5.0 if k.air else 14.0) * dt)).normalized()
	global_position = p; var fw := Vector3(-sin(yaw), 0, -cos(yaw)); var right := fw.cross(up).normalized(); fw = up.cross(right).normalized(); basis = Basis(right, up, -fw)
	var v := k.speed(); var spin := k.spin_a if k.spin_t > 0.0 else 0.0
	if k.spin_t > 0.0: spin = lerpf(spin, roundf(spin / TAU) * TAU, clampf(1.0 - k.spin_t * 3.0, 0, 1))
	tilt.rotation.y = -k.slide + spin
	if k.air: tilt.rotation.x = lerpf(tilt.rotation.x, clampf(k.vy * .012, -.16, .20), 1.0 - exp(-5.0 * dt))
	else: tilt.rotation.x = lerpf(tilt.rotation.x, 0.0, 1.0 - exp(-14.0 * dt))
	squash = lerpf(squash, 0.0, 1.0 - exp(-9.0 * dt)); var sc := .56 if k.shrink_t > .25 else 1.0; tilt.scale = tilt.scale.lerp(Vector3(sc * (1 + squash * .5), sc * (1 - squash), sc), 1.0 - exp(-8.0 * dt))
	var off_b := sin(t * 47.0) * .022 * clampf(absf(v) / 20.0, 0, 1) if k.off else sin(t * 31.0) * .006
	view.animate(v * dt, k.steer if k.drift == 0 else -k.drift * .55, k.steer * clampf(v / 40.0, 0, 1) * .075 + float(k.drift) * .05, (-.03 if k.boost_t > 0 else 0.0) + (.035 if k.braking else 0.0), off_b)
	shadow.visible = k.air; if k.air: shadow.global_position = Vector3(p.x, sim.track.ground(k.pos, k.pid, i) + .06, p.z)
	bubble.visible = k.shield_t > 0.0 and (k.shield_t > 1.6 or fmod(t, .2) < .12)
	visible = not (k.inv_t > 0.0 and k.spin_t <= 0.0 and k.inv_t < 2.0 and fmod(t, .16) < .05 and k.taken > 0)
	if not local and p.distance_squared_to(cam) < 14.0: visible = false   # não tapa a visão quando cola na câmera
	var near := p.distance_squared_to(cam) < 3600.0
	if fx:
		_emit(smoke, near and k.drift != 0 and not k.air and not k.off); _emit(dust, near and not k.air and v > 9.0 and (k.off or (sim.surf_i in [2, 3, 4] and v > 16.0)))
		var lv := Sim.mini_level(k.drift_t) if k.drift != 0 else 0; _emit(spark, lv > 0 and not k.air)
		if lv != _lvl and lv > 0:
			for e in spark: e.color = [Color.WHITE, Color("#ffd23f"), Color("#35d6ff"), Color("#ff4fd8")][lv]
		_lvl = lv
	_emit(flame, near and k.boost_t > 0.0)
	# motor
	var top: float = float(k.st.vmax) / Sim.KMH; var g := absf(v) / top; var gears := 5 + int(k.parts.get("cambio", 0) > 0); var gf := clampf(g, 0, .999) * gears; var fr := gf - floorf(gf)
	var tgt := .55 + .38 * g + .55 * fr * (1.0 if g < .98 else 1.2) + (.22 if k.boost_t > 0 else 0.0)
	if sim.time < 0.0: tgt = .55 + (.55 if k.in_gas > .5 else .0) + sin(t * 23.0) * .02
	rpm = lerpf(rpm, tgt, 1.0 - exp(-10.0 * dt)); motor.pitch_scale = clampf(rpm, .3, 2.4)
	if not motor.playing: motor.play(randf())
	if tag: var ds := p.distance_to(cam); tag.visible = ds < 42.0 and ds > 9.5; tag.modulate.a = clampf((42.0 - ds) / 10.0, 0, 1); tag.outline_modulate.a = tag.modulate.a * .8
