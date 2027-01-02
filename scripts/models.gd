extends RefCounted
class_name Models
## Lê assets/models.bin (gerado por tools/make_models.py) e guarda materiais compartilhados.
static var _head := {}
static var _blob := PackedByteArray()
static var _mesh := {}
static var _mat := {}

# Programas da placa de vídeo que nunca são descartados. Sem isto, sair da corrida apagava os materiais e a corrida
# seguinte compilava tudo de novo, num momento em que o aparelho já está carregado (queda no Mali-G68, 01/01/2027).
static var _shaders := ["bubble", "flat", "ground", "menu_bg", "paint", "road", "sky", "speed", "stage_floor", "stage_sky", "vc", "wall", "water", "life", "life_a", "queda", "aurora", "folhas", "casca"].map(func(n): return load("res://shaders/%s.gdshader" % n))
static var _kept := {}
static var _flags: Array = []
static func keep(top: Node) -> void:
	for n in top.find_children("*", "GeometryInstance3D", true, false):
		var l: Array = [n.material_override, n.material_overlay]; var me: Mesh = null
		if n is MeshInstance3D:
			me = n.mesh
			for i in n.get_surface_override_material_count(): l.append(n.get_surface_override_material(i))
		elif n is MultiMeshInstance3D: me = n.multimesh.mesh if n.multimesh else null
		elif n is CPUParticles3D: me = n.mesh
		if me: for i in me.get_surface_count(): l.append(me.surface_get_material(i))
		for m in l: if m is StandardMaterial3D: _keep_mat(m)
static func _keep_mat(m: StandardMaterial3D) -> void:
	if _flags.is_empty(): for p in m.get_property_list(): if p.type in [TYPE_BOOL, TYPE_INT] and p.usage & PROPERTY_USAGE_STORAGE: _flags.append(p.name)
	var k := ""
	for f in _flags: k += str(int(m.get(f))) + ","
	if not _kept.has(k): _kept[k] = m

static func load_all() -> void:
	if not _head.is_empty(): return
	var f := FileAccess.open("res://assets/models.bin", FileAccess.READ)
	f.get_buffer(4)
	var hl := f.get_32(); var bl := f.get_32(); var zl := f.get_32()
	_head = JSON.parse_string(f.get_buffer(hl).get_string_from_utf8())
	_blob = f.get_buffer(zl).decompress(bl, FileAccess.COMPRESSION_DEFLATE)

static func info(key: String) -> Dictionary:
	load_all(); return _head.extra.cars[key]
static func has(name: String) -> bool:
	load_all(); return _head.models.has(name) or name.begins_with("f_")

## Vetores prontos a partir dos bytes (cabeçalho do Variant: tipo e quantidade).
static func _arr(type: int, n: int, off: int, size: int) -> Variant:
	var b := PackedByteArray(); b.resize(8); b.encode_u32(0, type); b.encode_u32(4, n)
	b.append_array(_blob.slice(off, off + size))
	return bytes_to_var(b)

## Malha com um material por superfície; materiais "vc" já saem aplicados.
static func mesh(name: String) -> ArrayMesh:
	if name.begins_with("f_"): return Forest.mesh(name)
	if _mesh.has(name): return _mesh[name]
	load_all()
	var am := ArrayMesh.new()
	for s in _head.models[name]:
		var off := int(s[1]); var n := int(s[2]); var ni := int(s[3])
		var a := []; a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _arr(36, n, off, n * 12)
		a[Mesh.ARRAY_NORMAL] = _arr(36, n, off + n * 12, n * 12)
		a[Mesh.ARRAY_COLOR] = _arr(37, n, off + n * 24, n * 16)
		a[Mesh.ARRAY_INDEX] = _blob.slice(off + n * 40, off + n * 40 + ni * 4).to_int32_array()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var i := am.get_surface_count() - 1
		am.surface_set_name(i, s[0]); am.surface_set_material(i, material(s[0]))
	_mesh[name] = am
	return am

static func surf(name: String) -> Array:
	if name.begins_with("f_"): return []
	load_all(); return _head.models[name].map(func(s): return s[0])

## Material de criatura: um por combinação de movimento, com o mesmo shader.
static func alive(mv: Array, alpha := false) -> ShaderMaterial:
	var k := "vivo%s%s" % [mv, alpha]
	if not _mat.has(k):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/life_a.gdshader" if alpha else "res://shaders/life.gdshader"); m.set_shader_parameter("mode", int(mv[0])); m.set_shader_parameter("amp", mv[1]); m.set_shader_parameter("speed", mv[2]); m.set_shader_parameter("hip", mv[3]); _mat[k] = m
	return _mat[k]
static func material(key: String) -> Material:
	if _mat.has(key): return _mat[key]
	var m: Material
	if key == "vc" or key == "vc_sway":
		m = ShaderMaterial.new(); m.shader = load("res://shaders/vc.gdshader")
		if key == "vc_sway": m.set_shader_parameter("sway", 0.022)
	elif key == "oil":
		m = StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.roughness = .28; m.metallic_specular = .35
	elif key == "queda": m = ShaderMaterial.new(); m.shader = load("res://shaders/queda.gdshader"); m.set_shader_parameter("noise", TrackView.noise_tex())
	elif key == "aurora": m = ShaderMaterial.new(); m.shader = load("res://shaders/aurora.gdshader")
	elif key == "feixe": m = ShaderMaterial.new(); m.shader = load("res://shaders/aurora.gdshader"); m.set_shader_parameter("k", 0.0); m.set_shader_parameter("h", 46.0); m.set_shader_parameter("c1", Color("#8fe8ff")); m.set_shader_parameter("c2", Color("#d8fbff"))
	elif key == "paint":
		m = ShaderMaterial.new(); m.shader = load("res://shaders/paint.gdshader")
	else:
		var s := StandardMaterial3D.new(); s.vertex_color_use_as_albedo = true
		match key:
			"dark": s.albedo_color = Color("#1a1d26"); s.roughness = 0.55
			"tyre": s.albedo_color = Color("#17181c"); s.roughness = 0.9
			"chrome": s.albedo_color = Color("#dfe6ee"); s.metallic = 0.75; s.roughness = 0.22
			"rim": s.albedo_color = Color("#cfd6df"); s.metallic = 0.45; s.roughness = 0.3
			"accent": s.albedo_color = Color("#ffc21a"); s.roughness = 0.35
			"suit": s.albedo_color = Color("#2b59ff"); s.roughness = 0.7
			"helm": s.albedo_color = Color.WHITE; s.roughness = 0.15; s.clearcoat_enabled = true
			"glass": s.albedo_color = Color("#10202e"); s.metallic = 0.6; s.roughness = 0.05
			"light_f": s.albedo_color = Color("#fff8e0"); s.emission_enabled = true; s.emission = Color("#fff0c0"); s.emission_energy_multiplier = 1.4
			"light_r": s.albedo_color = Color("#ff2020"); s.emission_enabled = true; s.emission = Color("#ff1a1a"); s.emission_energy_multiplier = 1.0
			"glow": s.albedo_color = Color("#30e8ff"); s.emission_enabled = true; s.emission = Color("#30e8ff"); s.emission_energy_multiplier = 2.4
		m = s
	_mat[key] = m
	return m

static func node(name: String, over := {}) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = mesh(name)
	var names := surf(name)
	for i in names.size():
		if over.has(names[i]): mi.set_surface_override_material(i, over[names[i]])
	return mi

static func tinted(key: String, c: Color, em := 0.0) -> StandardMaterial3D:
	var m: StandardMaterial3D = material(key).duplicate(); m.albedo_color = c
	if m.emission_enabled: m.emission = c
	if em > 0.0: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = em
	return m
