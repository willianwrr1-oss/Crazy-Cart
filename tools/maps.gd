extends SceneTree
## Gera assets/mapas.json (contorno de cada pista para os menus). Rodar sempre que mudar pista ou gerador:
## godot --headless --path . -s res://tools/maps.gd
func _init() -> void:
	var o := []; var fl := func(a: PackedVector2Array) -> Array:
		var l := []
		for p in a: l.append(roundi(p.x)); l.append(roundi(p.y))
		return l
	var tr := []
	for i in Data.count(): var tk := Track.make(i); tr.append(tk.attempts); var r := UI.raw_map(tk); o.append({p = fl.call(r.pts), c = r.cuts.map(func(q): return fl.call(q)), l = snappedf(r.len, .1)})
	var f := FileAccess.open("res://assets/mapas.json", FileAccess.WRITE); f.store_string(JSON.stringify(o)); f.close(); print("mapas: ", o.size(), " tentativas: ", tr.slice(70)); quit()
