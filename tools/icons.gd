extends SceneTree
## Desenha os ícones dos itens e a imagem do carro da capa a partir dos modelos do jogo.
## godot --path . -s tools/icons.gd
func _init() -> void: go()
func go() -> void:
	await process_frame
	var vp := SubViewport.new(); vp.size = Vector2i(384, 384); vp.transparent_bg = true; vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); var sky := Sky.new(); sky.sky_material = ProceduralSkyMaterial.new(); e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.ambient_light_energy = .9; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = .82
	var we := WorldEnvironment.new(); we.environment = e; vp.add_child(we)
	for a in [[Vector3(-40, 35, 0), 1.7, Color("#fff4e0")], [Vector3(-10, -140, 0), .9, Color("#8fb4ff")]]:
		var l := DirectionalLight3D.new(); l.rotation_degrees = a[0]; l.light_energy = a[1]; l.light_color = a[2]; vp.add_child(l)
	var cam := Camera3D.new(); vp.add_child(cam); cam.fov = 24; Models.material("vc").set_shader_parameter("glow", 1.1)
	for it in {melao_verde = [18, 25], melao_amarelo = [22, 25], melao_azul = [26, 25], caveira = [0, 20], oleo = [12, -20], bomba = [5, 25], raio = [0, 18], turbo = [0, 20], mega = [0, 25], escudo = [0, 22], ima = [0, 20], moeda = [0, 25]}.keys():
		var n := Models.node("lata" if it == "oleo" else it); vp.add_child(n); var bb: AABB = n.mesh.get_aabb(); var c := bb.get_center(); var r := bb.size.length() * .5
		var a := .55; var el: float = {melao_verde = .55, melao_amarelo = .5, melao_azul = .5, oleo = .35}.get(it, .18); if it in ["caveira", "raio", "escudo", "moeda", "ima", "mega", "turbo", "bomba"]: a = .35
		if it == "caveira": a = PI - .4; el = .1
		cam.position = c + Vector3(sin(a) * cos(el), sin(el), cos(a) * cos(el)) * r / tan(deg_to_rad(12)) * .86; cam.look_at(c)
		for q in 4: await process_frame
		var im := vp.get_texture().get_image(); im.resize(192, 192, Image.INTERPOLATE_LANCZOS); im.save_png("res://assets/ui/item_%s.png" % it); n.free()
	vp.size = Vector2i(1200, 900); cam.fov = 21
	var v := CarView.new(); vp.add_child(v); v.build("faisca", {c = "#ff2338", c2 = "#ffd21f", dec = 4, fin = 0, rim = 2, wing = 3, bump = 1, orn = 9, helm = "#ffffff"}); v.rotation.y = 2.62; v.animate(0, -.35, .06, 0, 0)
	cam.position = Vector3(0, 1.15, 8.3); cam.look_at(Vector3(0, .62, 0))
	for q in 5: await process_frame
	vp.get_texture().get_image().save_png("/root/shots/capa.png")
	print("ok"); quit()
