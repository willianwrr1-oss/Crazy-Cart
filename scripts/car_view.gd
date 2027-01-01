extends Node3D
class_name CarView
## Carro montado: carroceria, rodas, piloto, aerofólio, para-choque e efeitos de visual.
var info := {}
var wheels: Array[Node3D] = []
var steer_nodes: Array[Node3D] = []
var body: Node3D      # criados em build(); criar aqui deixava dois nós soltos na memória por carro
var driver: Node3D
var paint: ShaderMaterial
var spin := 0.0
var under: MeshInstance3D
var flame_color := Color("#ff9a2a")
var look := {}

static func default_look() -> Dictionary:
	return {c="#e8202e", c2="#f4f6fa", dec=0, fin=0, rim=0, wing=0, bump=0, fx=0, orn=0, helm="#ffc21a"}

func build(car_id: String, lk: Dictionary, tyre_model := "liso") -> CarView:
	for n in get_children(): n.queue_free()
	wheels.clear(); steer_nodes.clear()
	look = default_look(); look.merge(lk, true)
	info = Models.info(car_id)
	body = Node3D.new(); add_child(body)
	var c1 := Color(str(look.c)); var c2 := Color(str(look.c2))
	paint = Models.material("paint").duplicate()
	paint.set_shader_parameter("base", c1); paint.set_shader_parameter("second", c2)
	paint.set_shader_parameter("decal", int(look.dec)); paint.set_shader_parameter("finish", int(look.fin))
	var accent := Models.tinted("accent", c2)
	var fx: Array = Data.FX[int(look.fx)]; var fxc := Color(str(fx[2]))
	flame_color = fxc if int(look.fx) > 0 else Color("#ff9a2a")
	var over := {paint = paint, accent = accent}
	if int(look.fx) >= 4: over.glow = Models.tinted("glow", fxc)
	body.add_child(Models.node("car_" + car_id, over))
	if int(look.wing) > 0:
		var w := Models.node("wing_" + Data.WINGS[int(look.wing)][0], over); w.position = _p(info.wing); body.add_child(w)
	if int(look.bump) > 0:
		var b := Models.node("bump_" + Data.BUMPS[int(look.bump)][0], over); b.position = _p(info.nose); body.add_child(b)
	driver = Node3D.new(); driver.position = _p(info.seat); body.add_child(driver)
	var helm := Models.tinted("helm", Color(str(look.helm)))
	var dov := {suit = Models.tinted("suit", c1.lerp(Color("#20263a"), .35)), accent = accent, helm = helm}
	driver.add_child(Models.node("driver", dov))
	var head := Node3D.new(); head.name = "head"; head.position = Vector3(0, .42, 0); driver.add_child(head)
	head.add_child(Models.node("helmet", dov))
	head.add_child(Models.node("orn_" + Data.ORNS[int(look.orn) % Data.ORNS.size()], dov))
	var rk: String = Data.RIMS[int(look.rim)][0]
	for i in 2:
		var w: Array = info.wheels[i]
		for sx in [1.0, -1.0]:
			var st := Node3D.new(); st.position = Vector3(w[0] * sx, w[2], -w[1]); add_child(st)
			var ax := Node3D.new(); st.add_child(ax); ax.scale = Vector3(w[3] * sx, w[2], w[2])
			if sx < 0: ax.scale = Vector3(w[3], w[2], w[2]); ax.rotation.y = PI
			var sp := Node3D.new(); ax.add_child(sp)
			sp.add_child(Models.node("tyre_" + tyre_model)); sp.add_child(Models.node("rim_" + rk, over))
			sp.set_meta("dir", sx); sp.set_meta("r", w[2]); wheels.append(sp)
			if i == 0: steer_nodes.append(st)
	if int(look.fx) >= 4:
		under = MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(3.4, 4.8); under.mesh = q; under.position.y = .06
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = fxc * 1.6; m.albedo_texture = Fx.soft(); under.material_override = m; under.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(under)
	return self

func _p(a: Array) -> Vector3: return Vector3(a[0], a[2], -a[1])
func exhausts() -> Array: return info.ex.map(func(e): return _p(e))

## dist: metros andados no quadro; st: volante de -1 a 1
func animate(dist: float, st: float, roll: float, pitch: float, bob: float) -> void:
	spin = fmod(spin + dist, 1000.0)
	for w in wheels: w.rotation.x = -spin / float(w.get_meta("r")) * float(w.get_meta("dir"))
	for s in steer_nodes: s.rotation.y = -st * .42
	body.rotation = Vector3(pitch, 0, roll); body.position.y = bob
	var h := driver.get_node_or_null("head")
	if h: h.rotation = Vector3(0, -st * .5, -st * .16)
	driver.rotation.z = st * .10
