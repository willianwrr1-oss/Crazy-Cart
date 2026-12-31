extends Node
## Músicas, efeitos e motores. Tudo sintetizado por tools/make_audio.py.
var _c := {}
var _mus := [AudioStreamPlayer.new(), AudioStreamPlayer.new()]
var _cur := 0
var _name := ""
var _pool: Array[AudioStreamPlayer] = []
var _loops := {}
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for m in _mus: add_child(m); m.bus = "Music"
	for i in 14: var p := AudioStreamPlayer.new(); add_child(p); p.bus = "Sfx"; _pool.append(p)
func stream(n: String, loop := false) -> AudioStream:
	if not _c.has(n):
		var s: AudioStream = load("res://assets/audio/%s.ogg" % n)
		if s is AudioStreamOggVorbis: s.loop = loop
		_c[n] = s
	return _c[n]
func play(n: String, vol := 1.0, pitch := 1.0) -> void:
	for p in _pool:
		if not p.playing: p.stream = stream(n); p.volume_db = linear_to_db(maxf(.001, vol)); p.pitch_scale = pitch; p.play(); return
func music(n: String, speed := 1.0) -> void:
	if n == _name: _mus[_cur].pitch_scale = speed; return
	_name = n; var old: AudioStreamPlayer = _mus[_cur]; _cur = 1 - _cur; var nw: AudioStreamPlayer = _mus[_cur]
	var t := create_tween().set_parallel(); t.tween_property(old, "volume_db", -50.0, .5); t.chain().tween_callback(old.stop)
	if n == "": return
	nw.stream = stream("mus_" + n, true); nw.volume_db = -30.0; nw.pitch_scale = speed; nw.play(); t = create_tween(); t.tween_property(nw, "volume_db", 0.0, .5)
## Laços com volume contínuo (derrapagem, vento, terra...)
func loop(n: String, vol: float, pitch := 1.0) -> void:
	if not _loops.has(n):
		if vol <= .01: return
		var p := AudioStreamPlayer.new(); p.stream = stream(n, true); p.bus = "Sfx"; add_child(p); _loops[n] = p
	var p: AudioStreamPlayer = _loops[n]
	if vol <= .01:
		if p.playing: p.stop()
		return
	p.volume_db = linear_to_db(vol); p.pitch_scale = pitch
	if not p.playing: p.play()
func stop_loops() -> void: for n in _loops: _loops[n].stop()
func pause_all(on: bool) -> void:
	for n in _loops: _loops[n].stream_paused = on
