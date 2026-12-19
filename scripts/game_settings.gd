class_name GameSettings
extends RefCounted
## Глобальные настройки графики, звука, управления и сети с сохранением в user://settings.cfg.

const SAVE_PATH := "user://settings.cfg"

const DEFAULTS := {
	# Графика
	"preset": "high", # low | medium | high | ultra | custom
	"window_mode": 0, # 0 = окно, 1 = полный экран, 2 = без рамки
	"vsync": true,
	"render_scale": 1.0,
	"msaa": 1, # 0=off, 1=2x, 2=4x
	"shadow_size": 2048, # 0=off, 1024, 2048, 4096
	"shadow_dist": 230.0,
	"ssao": true,
	"ssr": true,
	"glow": true,
	"stream_radius": 610.0,
	"show_fps": false,
	# Звук
	"vol_master": 0.9,
	"vol_sfx": 0.9,
	"vol_ambience": 0.85,
	"vol_rain": 0.65,
	"vol_music": 0.65,
	"music_enabled": true,
	"muted": false,
	# Прогресс / секреты
	"unlocked_denis": false,
	# Управление и игра
	"mouse_sens": 1.0,
	"invert_y": false,
	"fov": 68.0,
	# Сеть
	"nickname": "",
	"last_ip": "",
}

static var _data: Dictionary = {}
static var _loaded: bool = false
static var _buses_ready: bool = false
static var _last_window_mode: int = -1
static var _last_vsync: int = -1
static var _last_scale: float = -1.0
static var _last_msaa: int = -1


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_data = DEFAULTS.duplicate(true)
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		for key in DEFAULTS.keys():
			if cfg.has_section_key("settings", key):
				_data[key] = cfg.get_value("settings", key, DEFAULTS[key])
	ensure_audio_buses()


static func ensure_audio_buses() -> void:
	if _buses_ready:
		return
	_buses_ready = true
	for bus_name in ["SFX", "Ambience", "Rain", "Music"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx := AudioServer.get_bus_count()
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")


static func get_val(key: String) -> Variant:
	ensure_loaded()
	return _data.get(key, DEFAULTS.get(key))


static func set_val(key: String, val: Variant, autosave: bool = false) -> void:
	ensure_loaded()
	_data[key] = val
	if autosave:
		save()


static func save() -> void:
	ensure_loaded()
	var cfg := ConfigFile.new()
	for key in _data.keys():
		cfg.set_value("settings", key, _data[key])
	cfg.save(SAVE_PATH)


static func reset_defaults() -> void:
	_data = DEFAULTS.duplicate(true)
	_loaded = true
	save()


static func apply_preset(preset: String) -> void:
	ensure_loaded()
	_data["preset"] = preset
	match preset:
		"low":
			_data["render_scale"] = 0.75
			_data["msaa"] = 0
			_data["shadow_size"] = 0
			_data["shadow_dist"] = 100.0
			_data["ssao"] = false
			_data["ssr"] = false
			_data["glow"] = false
			_data["stream_radius"] = 380.0
		"medium":
			_data["render_scale"] = 0.90
			_data["msaa"] = 0
			_data["shadow_size"] = 1024
			_data["shadow_dist"] = 160.0
			_data["ssao"] = false
			_data["ssr"] = false
			_data["glow"] = true
			_data["stream_radius"] = 490.0
		"high":
			_data["render_scale"] = 1.0
			_data["msaa"] = 1
			_data["shadow_size"] = 2048
			_data["shadow_dist"] = 230.0
			_data["ssao"] = true
			_data["ssr"] = true
			_data["glow"] = true
			_data["stream_radius"] = 610.0
		"ultra":
			_data["render_scale"] = 1.0
			_data["msaa"] = 2
			_data["shadow_size"] = 4096
			_data["shadow_dist"] = 320.0
			_data["ssao"] = true
			_data["ssr"] = true
			_data["glow"] = true
			_data["stream_radius"] = 850.0


static func apply_audio() -> void:
	ensure_loaded()
	ensure_audio_buses()
	var muted := bool(_data.get("muted", false))
	_set_bus_vol("Master", float(_data.get("vol_master", 0.9)), muted)
	_set_bus_vol("SFX", float(_data.get("vol_sfx", 0.9)), muted)
	_set_bus_vol("Ambience", float(_data.get("vol_ambience", 0.85)), muted)
	_set_bus_vol("Rain", float(_data.get("vol_rain", 0.65)), muted)
	var music_on := bool(_data.get("music_enabled", true))
	_set_bus_vol("Music", float(_data.get("vol_music", 0.65)) if music_on else 0.0, muted)


static func _set_bus_vol(bus_name: String, lin: float, muted: bool) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var clamped := clampf(lin, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, muted or clamped <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(clamped, 0.001)))


static func apply_display(tree: SceneTree) -> void:
	ensure_loaded()
	if tree == null or tree.root == null:
		return
	var wm := int(_data.get("window_mode", 0))
	if wm != _last_window_mode:
		_last_window_mode = wm
		match wm:
			1:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
			2:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
			_:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var vsync := 1 if bool(_data.get("vsync", true)) else 0
	if vsync != _last_vsync:
		_last_vsync = vsync
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync == 1 else DisplayServer.VSYNC_DISABLED)
	var vp := tree.root
	var scale := clampf(float(_data.get("render_scale", 1.0)), 0.5, 1.0)
	if absf(scale - _last_scale) > 0.005:
		_last_scale = scale
		vp.scaling_3d_scale = scale
		if scale < 0.99:
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
		else:
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	var msaa_idx := clampi(int(_data.get("msaa", 1)), 0, 3)
	if msaa_idx != _last_msaa:
		_last_msaa = msaa_idx
		vp.msaa_3d = msaa_idx as Viewport.MSAA


static func apply_all(tree: SceneTree, env_ctrl: Node = null, world: Node = null, player: Node = null) -> void:
	ensure_loaded()
	apply_audio()
	apply_display(tree)
	if env_ctrl != null and env_ctrl.has_method("apply_graphics_settings"):
		env_ctrl.call("apply_graphics_settings")
	if world != null and world.get("stream_radius") != null:
		world.set("stream_radius", float(_data.get("stream_radius", 610.0)))
	if player != null and player.has_method("apply_control_settings"):
		player.call("apply_control_settings")


static func get_preset_label(preset: String) -> String:
	match preset:
		"low": return "Низкое"
		"medium": return "Среднее"
		"high": return "Высокое"
		"ultra": return "Ультра"
		_: return "Своё"
