extends RefCounted
class_name Fx
## Texturas e emissores de partículas usados em toda parte.
static var _t := {}
static func soft() -> Texture2D:
	if not _t.has("soft"):
		var g := Gradient.new(); g.offsets = [0.0, .45, 1.0]; g.colors = [Color(1, 1, 1, 1), Color(1, 1, 1, .45), Color(1, 1, 1, 0)]
		var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(.5, .5); t.fill_to = Vector2(1, .5); t.width = 64; t.height = 64
		_t.soft = t
	return _t.soft
static func puff() -> Texture2D:
	if not _t.has("puff"):
		var im := Image.create(64, 64, false, Image.FORMAT_RGBA8); var n := FastNoiseLite.new(); n.frequency = .06; n.seed = 4
		for y in 64: for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length() / 31.5; var a := clampf((1.0 - d) * 2.2 + n.get_noise_2d(x, y) * .9 - .25, 0, 1) * clampf((1.0 - d) * 4.0, 0, 1)
			var l := clampf(.86 + (31.5 - y) / 200.0 + n.get_noise_2d(x + 80, y) * .15, 0, 1)
			im.set_pixel(x, y, Color(l, l, l, a))
		_t.puff = ImageTexture.create_from_image(im)
	return _t.puff
static func mat(add: bool, tex: Texture2D) -> StandardMaterial3D:
	var k := "m%s%s" % [add, tex.get_instance_id()]
	if not _t.has(k):
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale = true
		m.albedo_texture = tex; m.disable_receive_shadows = true
		if add: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_t[k] = m
	return _t[k]
## o: n, life, size, c (Color), c2, v (velocidade), dir, spread, g (gravidade), add, tex, grow, once
static func emitter(o: Dictionary) -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.amount = o.get("n", 16); p.lifetime = o.get("life", .6); p.local_coords = o.get("local", false)
	var q := QuadMesh.new(); q.size = Vector2.ONE * float(o.get("size", .5)); q.material = mat(o.get("add", false), o.get("tex", soft())); p.mesh = q
	p.direction = o.get("dir", Vector3.UP); p.spread = o.get("spread", 30.0); p.initial_velocity_min = o.get("v", 2.0) * .6; p.initial_velocity_max = o.get("v", 2.0)
	p.gravity = Vector3(0, o.get("g", 0.0), 0); p.scale_amount_min = .7; p.scale_amount_max = 1.2; p.angle_max = 360.0
	if o.has("box"): p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = o.box
	if o.has("ball"): p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = o.ball
	var cu := Curve.new(); var gr: float = o.get("grow", 1.0); cu.max_value = maxf(1.0, gr); cu.add_point(Vector2(0, 1.0 if gr < 1.0 else 1.0)); cu.add_point(Vector2(1, gr)); p.scale_amount_curve = cu
	var g := Gradient.new(); var c: Color = o.get("c", Color.WHITE); var c2: Color = o.get("c2", Color(c.r, c.g, c.b, 0)); g.offsets = [0.0, 1.0]; g.colors = [c, c2]; p.color_ramp = g
	p.emitting = false
	if o.get("once", false): p.one_shot = true; p.explosiveness = .92
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p
