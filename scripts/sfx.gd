class_name Sfx
extends RefCounted
## Проигрывание синтезированных WAV-звуков (позиционно и в интерфейсе).

static var _cache: Dictionary = {}


static func stream(sname: String, looped: bool = false) -> AudioStream:
	var key := sname + ("|loop" if looped else "")
	if _cache.has(key):
		return _cache[key]
	var path := "res://assets/audio/%s.wav" % sname
	if not ResourceLoader.exists(path):
		return null
	var s: AudioStream = load(path)
	if looped and s is AudioStreamWAV:
		var w := s.duplicate() as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * float(w.mix_rate))
		s = w
	_cache[key] = s
	return s


static func play_3d(parent: Node, sname: String, pos: Vector3, volume_db: float = -4.0, pitch: float = 1.0, max_dist: float = 30.0, looped: bool = false) -> AudioStreamPlayer3D:
	var st := stream(sname, looped)
	if st == null:
		return null
	var p := AudioStreamPlayer3D.new()
	p.stream = st
	p.position = pos
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.max_distance = max_dist
	p.unit_size = 5.0
	p.attenuation_filter_cutoff_hz = 9000.0
	if AudioServer.get_bus_index("SFX") >= 0:
		p.bus = "SFX"
	if parent != null:
		parent.add_child(p)
	p.play()
	if not looped:
		p.finished.connect(p.queue_free)
	return p


static func play_ui(parent: Node, sname: String, volume_db: float = -8.0, pitch: float = 1.0) -> AudioStreamPlayer:
	var st := stream(sname, false)
	if st == null:
		return null
	var p := AudioStreamPlayer.new()
	p.stream = st
	p.volume_db = volume_db
	p.pitch_scale = pitch
	if AudioServer.get_bus_index("SFX") >= 0:
		p.bus = "SFX"
	parent.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	return p
