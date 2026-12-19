class_name DanceBeat
extends Node
## Лёгкий процедурный бит-генератор для танцев (AudioStreamGenerator, шина Music).
## Не требует внешних аудиофайлов и мгновенно подстраивается под BPM выбранного танца.

const MIX_RATE := 22050.0

var player: AudioStreamPlayer
var playback: AudioStreamGeneratorPlayback
var playing: bool = false
var bpm: float = 120.0
var style: String = "vibe"
var _phase_samples: int = 0
var _step_samples: int = 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	name = "DanceBeat"
	_rng.seed = 2026
	player = AudioStreamPlayer.new()
	player.name = "BeatPlayer"
	GameSettings.ensure_audio_buses()
	if AudioServer.get_bus_index("Music") >= 0:
		player.bus = "Music"
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = MIX_RATE
	gen.buffer_length = 0.25
	player.stream = gen
	player.volume_db = -9.0
	add_child(player)


func start_beat(dance_id: String) -> void:
	if not EmoteOverlay.DANCE_META.has(dance_id):
		stop_beat()
		return
	var meta: Dictionary = EmoteOverlay.DANCE_META[dance_id]
	bpm = float(meta.get("bpm", 120))
	style = dance_id
	_phase_samples = 0
	# 16th-note resolution
	_step_samples = maxi(1, int(round(MIX_RATE * 60.0 / (bpm * 4.0))))
	if not playing:
		playing = true
		player.play()
		playback = player.get_stream_playback() as AudioStreamGeneratorPlayback


func stop_beat() -> void:
	if not playing:
		return
	playing = false
	if player != null:
		player.stop()
	playback = null


func _process(_delta: float) -> void:
	if not playing or playback == null:
		return
	var to_fill := playback.get_frames_available()
	if to_fill <= 0:
		return
	for _i in to_fill:
		var step := (_phase_samples / _step_samples) % 16
		var in_step := float(_phase_samples % _step_samples) / float(_step_samples)
		var t_sec := float(_phase_samples % _step_samples) / MIX_RATE
		var sample := 0.0

		# --- Кик ---
		var is_kick := false
		match style:
			"dance_lezginka":
				is_kick = step in [0, 3, 6, 8, 11, 14]
			"dance_gopak":
				is_kick = step in [0, 4, 8, 12]
			"dance_hiphop":
				is_kick = step in [0, 6, 8, 10]
			_:
				is_kick = step in [0, 4, 8, 12]
		if is_kick and t_sec < 0.14:
			var env := exp(-t_sec * 24.0)
			var freq := 52.0 + 115.0 * exp(-t_sec * 38.0)
			sample += sin(TAU * freq * t_sec) * env * 0.52

		# --- Хлопок / Снейр ---
		var is_clap := false
		match style:
			"dance_lezginka":
				is_clap = step in [2, 5, 10, 13]
			"dance_robot":
				is_clap = step in [4, 12]
			_:
				is_clap = step in [4, 12]
		if is_clap and t_sec < 0.09:
			var env2 := exp(-t_sec * 42.0)
			sample += _rng.randf_range(-1.0, 1.0) * env2 * 0.24

		# --- Хэт ---
		var is_hat := (step % 2 == 0) if style != "dance_shuffle" else true
		if is_hat and t_sec < 0.032:
			var env3 := exp(-t_sec * 120.0)
			sample += _rng.randf_range(-1.0, 1.0) * env3 * 0.065

		# --- Мягкий бас-пульс ---
		if style in ["dance_shuffle", "dance_disco", "dance_hiphop", "vibe", "dance_wave"]:
			var note := 55.0
			match step / 4:
				0: note = 55.0
				1: note = 65.41
				2: note = 73.42
				3: note = 61.74
			var benv := (1.0 - in_step) * 0.14
			sample += sin(TAU * note * (float(_phase_samples) / MIX_RATE)) * benv

		sample = clampf(sample, -0.85, 0.85)
		playback.push_frame(Vector2(sample, sample))
		_phase_samples += 1
