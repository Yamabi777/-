class_name UiSettingsPanel
extends Control
## Панель настроек (Графика / Звук / Игра и сеть) для главного меню и меню паузы.
## Изменения применяются сразу и сохраняются в user://settings.cfg.

signal settings_applied
signal closed

const PRESETS := ["low", "medium", "high", "ultra"]
const PRESET_NAMES := ["Низкое", "Среднее", "Высокое", "Ультра"]
const WINDOW_MODES := ["Окно", "Полный экран", "Без рамки"]
const MSAA_NAMES := ["Выкл", "2×", "4×"]
const SHADOW_SIZES := [0, 1024, 2048, 4096]
const SHADOW_NAMES := ["Выкл", "1024", "2048", "4096"]

var is_open: bool = false
var _panel: PanelContainer
var _tab_container: TabContainer
var _preset_opt: OptionButton
var _window_opt: OptionButton
var _vsync_chk: CheckBox
var _scale_slider: HSlider
var _scale_lbl: Label
var _msaa_opt: OptionButton
var _shadow_opt: OptionButton
var _sdist_slider: HSlider
var _sdist_lbl: Label
var _ssao_chk: CheckBox
var _ssr_chk: CheckBox
var _glow_chk: CheckBox
var _stream_slider: HSlider
var _stream_lbl: Label
var _fps_chk: CheckBox

var _master_slider: HSlider
var _master_lbl: Label
var _sfx_slider: HSlider
var _sfx_lbl: Label
var _amb_slider: HSlider
var _amb_lbl: Label
var _rain_slider: HSlider
var _rain_lbl: Label
var _music_slider: HSlider
var _music_lbl: Label
var _music_chk: CheckBox
var _mute_chk: CheckBox

var _sens_slider: HSlider
var _sens_lbl: Label
var _fov_slider: HSlider
var _fov_lbl: Label
var _invert_y_chk: CheckBox
var _nick_edit: LineEdit
var _syncing: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()


func _style(bg: Color, border: Color, bw: int = 1, radius: int = 10, pad: int = 14) -> StyleBoxFlat:
	return UiTheme.box(bg, border, bw, radius, pad, pad)


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.015, 0.022, 0.032, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(720, 580)
	_panel.theme = UiTheme.build_tabs_theme()
	_panel.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.BG_PANEL, UiTheme.BORDER_GOLD, 1, 10, 22, 18))
	center.add_child(_panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	_panel.add_child(root)

	# --- Заголовок ---
	var head := HBoxContainer.new()
	root.add_child(head)
	var title := Label.new()
	title.text = "НАСТРОЙКИ"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", UiTheme.TEXT_MAIN)
	head.add_child(title)
	var close_x := Button.new()
	close_x.text = "✕"
	close_x.custom_minimum_size = Vector2(36, 34)
	UiTheme.style_secondary_btn(close_x, 14, 6, 8, 4)
	close_x.pressed.connect(close_panel)
	head.add_child(close_x)

	# --- Вкладки ---
	_tab_container = TabContainer.new()
	_tab_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_tab_container)

	_build_graphics_tab()
	_build_audio_tab()
	_build_gameplay_tab()

	# --- Кнопки снизу ---
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	root.add_child(foot)

	var reset_btn := Button.new()
	reset_btn.text = "Сбросить"
	reset_btn.custom_minimum_size = Vector2(140, 38)
	UiTheme.style_secondary_btn(reset_btn, 13, 6, 14, 8)
	reset_btn.pressed.connect(_on_reset)
	foot.add_child(reset_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(spacer)

	var done_btn := Button.new()
	done_btn.text = "СОХРАНИТЬ"
	done_btn.custom_minimum_size = Vector2(170, 38)
	UiTheme.style_primary_btn(done_btn, 13, 6)
	done_btn.pressed.connect(close_panel)
	foot.add_child(done_btn)


func _make_tab(tab_name: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = tab_name
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tab_container.add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 10)
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_bottom", 10)
	scroll.add_child(pad)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	pad.add_child(v)
	return v


func _row(parent: VBoxContainer, label_text: String) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 12)
	parent.add_child(r)
	var l := Label.new()
	l.text = label_text
	l.custom_minimum_size = Vector2(240, 0)
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", Color(0.92, 0.91, 0.86))
	r.add_child(l)
	return r


func _slider_row(parent: VBoxContainer, label_text: String, mn: float, mx: float, step: float) -> Array:
	var r := _row(parent, label_text)
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = step
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(s)
	var val_lbl := Label.new()
	val_lbl.custom_minimum_size = Vector2(72, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.add_theme_font_size_override("font_size", 13)
	val_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.46))
	r.add_child(val_lbl)
	return [s, val_lbl]


func _build_graphics_tab() -> void:
	var v := _make_tab("Графика")

	var rp := _row(v, "Пресет качества")
	_preset_opt = OptionButton.new()
	_preset_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for nm in PRESET_NAMES:
		_preset_opt.add_item(nm)
	_preset_opt.item_selected.connect(_on_preset_selected)
	rp.add_child(_preset_opt)

	var rw := _row(v, "Режим экрана")
	_window_opt = OptionButton.new()
	_window_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for nm in WINDOW_MODES:
		_window_opt.add_item(nm)
	_window_opt.item_selected.connect(func(idx: int):
		if _syncing: return
		GameSettings.set_val("window_mode", idx)
		_apply_live()
	)
	rw.add_child(_window_opt)

	var sc := _slider_row(v, "Масштаб 3D-рендера (FSR)", 0.60, 1.0, 0.05)
	_scale_slider = sc[0]; _scale_lbl = sc[1]
	_scale_slider.value_changed.connect(func(val: float):
		if _syncing: return
		GameSettings.set_val("render_scale", val)
		GameSettings.set_val("preset", "custom")
		_scale_lbl.text = "%d%%" % int(round(val * 100.0))
		_apply_live()
	)

	var rm := _row(v, "Сглаживание (MSAA)")
	_msaa_opt = OptionButton.new()
	_msaa_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for nm in MSAA_NAMES:
		_msaa_opt.add_item(nm)
	_msaa_opt.item_selected.connect(func(idx: int):
		if _syncing: return
		GameSettings.set_val("msaa", idx)
		GameSettings.set_val("preset", "custom")
		_apply_live()
	)
	rm.add_child(_msaa_opt)

	var rs := _row(v, "Разрешение теней")
	_shadow_opt = OptionButton.new()
	_shadow_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for nm in SHADOW_NAMES:
		_shadow_opt.add_item(nm)
	_shadow_opt.item_selected.connect(func(idx: int):
		if _syncing: return
		GameSettings.set_val("shadow_size", SHADOW_SIZES[idx])
		GameSettings.set_val("preset", "custom")
		_apply_live()
	)
	rs.add_child(_shadow_opt)

	var sd := _slider_row(v, "Дальность теней", 80.0, 350.0, 10.0)
	_sdist_slider = sd[0]; _sdist_lbl = sd[1]
	_sdist_slider.value_changed.connect(func(val: float):
		if _syncing: return
		GameSettings.set_val("shadow_dist", val)
		GameSettings.set_val("preset", "custom")
		_sdist_lbl.text = "%d м" % int(round(val))
		_apply_live()
	)

	var sr := _slider_row(v, "Дальность прорисовки", 350.0, 900.0, 20.0)
	_stream_slider = sr[0]; _stream_lbl = sr[1]
	_stream_slider.value_changed.connect(func(val: float):
		if _syncing: return
		GameSettings.set_val("stream_radius", val)
		GameSettings.set_val("preset", "custom")
		_stream_lbl.text = "%d м" % int(round(val))
		_apply_live()
	)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 6)
	v.add_child(grid)

	_vsync_chk = CheckBox.new(); _vsync_chk.text = "Вертикальная синхронизация (VSync)"
	_vsync_chk.toggled.connect(func(on: bool):
		if _syncing: return
		GameSettings.set_val("vsync", on)
		_apply_live()
	)
	grid.add_child(_vsync_chk)

	_ssao_chk = CheckBox.new(); _ssao_chk.text = "Объёмное затенение (SSAO)"
	_ssao_chk.toggled.connect(func(on: bool):
		if _syncing: return
		GameSettings.set_val("ssao", on)
		GameSettings.set_val("preset", "custom")
		_apply_live()
	)
	grid.add_child(_ssao_chk)

	_ssr_chk = CheckBox.new(); _ssr_chk.text = "Отражения (SSR)"
	_ssr_chk.toggled.connect(func(on: bool):
		if _syncing: return
		GameSettings.set_val("ssr", on)
		GameSettings.set_val("preset", "custom")
		_apply_live()
	)
	grid.add_child(_ssr_chk)

	_glow_chk = CheckBox.new(); _glow_chk.text = "Свечение (Glow / Bloom)"
	_glow_chk.toggled.connect(func(on: bool):
		if _syncing: return
		GameSettings.set_val("glow", on)
		GameSettings.set_val("preset", "custom")
		_apply_live()
	)
	grid.add_child(_glow_chk)

	_fps_chk = CheckBox.new(); _fps_chk.text = "Показывать счётчик FPS"
	_fps_chk.toggled.connect(func(on: bool):
		if _syncing: return
		GameSettings.set_val("show_fps", on)
		_apply_live()
	)
	grid.add_child(_fps_chk)


func _build_audio_tab() -> void:
	var v := _make_tab("Звук")

	var m := _slider_row(v, "Общая громкость", 0.0, 1.0, 0.02)
	_master_slider = m[0]; _master_lbl = m[1]
	_master_slider.value_changed.connect(func(val: float):
		if _syncing: return
		GameSettings.set_val("vol_master", val)
		_master_lbl.text = "%d%%" % int(round(val * 100.0))
		GameSettings.apply_audio()
	)

	var sf := _slider_row(v, "Эффекты (шаги, авто, удары)", 0.0, 1.0, 0.02)
	_sfx_slider = sf[0]; _sfx_lbl = sf[1]
	_sfx_slider.value_changed.connect(func(val: float):
		if _syncing: return
		GameSettings.set_val("vol_sfx", val)
		_sfx_lbl.text = "%d%%" % int(round(val * 100.0))
		GameSettings.apply_audio()
	)

	var am := _slider_row(v, "Природа (птицы, ветер, река)", 0.0, 1.0, 0.02)
	_amb_slider = am[0]; _amb_lbl = am[1]
	_amb_slider.value_changed.connect(func(val: float):
		if _syncing: return
		GameSettings.set_val("vol_ambience", val)
		_amb_lbl.text = "%d%%" % int(round(val * 100.0))
		GameSettings.apply_audio()
	)

	var rn := _slider_row(v, "Дождь (мягкий, отдельно от птиц)", 0.0, 1.0, 0.02)
	_rain_slider = rn[0]; _rain_lbl = rn[1]
	_rain_slider.value_changed.connect(func(val: float):
		if _syncing: return
		GameSettings.set_val("vol_rain", val)
		_rain_lbl.text = "%d%%" % int(round(val * 100.0))
		GameSettings.apply_audio()
	)

	var mu := _slider_row(v, "Музыка / Бит танцев", 0.0, 1.0, 0.02)
	_music_slider = mu[0]; _music_lbl = mu[1]
	_music_slider.value_changed.connect(func(val: float):
		if _syncing: return
		GameSettings.set_val("vol_music", val)
		_music_lbl.text = "%d%%" % int(round(val * 100.0))
		GameSettings.apply_audio()
	)

	_music_chk = CheckBox.new()
	_music_chk.text = "Фоновая музыка (спокойная гитара)"
	_music_chk.toggled.connect(func(on: bool):
		if _syncing: return
		GameSettings.set_val("music_enabled", on)
		GameSettings.apply_audio()
	)
	v.add_child(_music_chk)

	_mute_chk = CheckBox.new()
	_mute_chk.text = "Полностью отключить звук"
	_mute_chk.toggled.connect(func(on: bool):
		if _syncing: return
		GameSettings.set_val("muted", on)
		GameSettings.apply_audio()
	)
	v.add_child(_mute_chk)

	var test_btn := Button.new()
	test_btn.text = "Проверить звук"
	test_btn.custom_minimum_size = Vector2(180, 34)
	test_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	test_btn.pressed.connect(func(): Sfx.play_ui(self, "ui_confirm", -4.0, 1.0))
	v.add_child(test_btn)


func _build_gameplay_tab() -> void:
	var v := _make_tab("Игра и сеть")

	var se := _slider_row(v, "Чувствительность мыши", 0.2, 2.5, 0.05)
	_sens_slider = se[0]; _sens_lbl = se[1]
	_sens_slider.value_changed.connect(func(val: float):
		if _syncing: return
		GameSettings.set_val("mouse_sens", val)
		_sens_lbl.text = "%.2f×" % val
		_apply_live()
	)

	var fv := _slider_row(v, "Поле зрения камеры (FOV)", 55.0, 90.0, 1.0)
	_fov_slider = fv[0]; _fov_lbl = fv[1]
	_fov_slider.value_changed.connect(func(val: float):
		if _syncing: return
		GameSettings.set_val("fov", val)
		_fov_lbl.text = "%d°" % int(round(val))
		_apply_live()
	)

	_invert_y_chk = CheckBox.new()
	_invert_y_chk.text = "Инвертировать мышь по вертикали (Y)"
	_invert_y_chk.toggled.connect(func(on: bool):
		if _syncing: return
		GameSettings.set_val("invert_y", on)
		_apply_live()
	)
	v.add_child(_invert_y_chk)

	var sep := HSeparator.new()
	v.add_child(sep)

	var rn := _row(v, "Никнейм в сети (для друзей)")
	_nick_edit = LineEdit.new()
	_nick_edit.placeholder_text = "Оставьте пустым для имени героя"
	_nick_edit.max_length = 20
	_nick_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nick_edit.text_changed.connect(func(t: String):
		if _syncing: return
		GameSettings.set_val("nickname", t.strip_edges())
	)
	rn.add_child(_nick_edit)

	var tip := Label.new()
	tip.text = "Совет для игры с другом:\n1. Оба установите Radmin VPN и зайдите в одну сеть.\n2. Хост жмёт «Создать игру», копирует IP (26.x.x.x) и кидает другу.\n3. Друг вставляет IP и жмёт «Подключиться», затем хост жмёт «НАЧАТЬ ИГРУ».\nКлавиша B — открыть меню танцев (все танцы видны друзьям!)."
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_font_size_override("font_size", 12)
	tip.add_theme_color_override("font_color", Color(0.76, 0.82, 0.84))
	v.add_child(tip)


func _on_preset_selected(idx: int) -> void:
	if _syncing or idx < 0 or idx >= PRESETS.size():
		return
	GameSettings.apply_preset(PRESETS[idx])
	_sync_from_settings()
	_apply_live()


func _sync_from_settings() -> void:
	_syncing = true
	var p := String(GameSettings.get_val("preset"))
	var pi := PRESETS.find(p)
	if pi >= 0:
		_preset_opt.select(pi)
	_window_opt.select(clampi(int(GameSettings.get_val("window_mode")), 0, 2))
	_vsync_chk.button_pressed = bool(GameSettings.get_val("vsync"))
	var sc := float(GameSettings.get_val("render_scale"))
	_scale_slider.value = sc
	_scale_lbl.text = "%d%%" % int(round(sc * 100.0))
	_msaa_opt.select(clampi(int(GameSettings.get_val("msaa")), 0, 2))
	var ssz := int(GameSettings.get_val("shadow_size"))
	var si := SHADOW_SIZES.find(ssz)
	_shadow_opt.select(si if si >= 0 else 2)
	var sd := float(GameSettings.get_val("shadow_dist"))
	_sdist_slider.value = sd
	_sdist_lbl.text = "%d м" % int(round(sd))
	var sr := float(GameSettings.get_val("stream_radius"))
	_stream_slider.value = sr
	_stream_lbl.text = "%d м" % int(round(sr))
	_ssao_chk.button_pressed = bool(GameSettings.get_val("ssao"))
	_ssr_chk.button_pressed = bool(GameSettings.get_val("ssr"))
	_glow_chk.button_pressed = bool(GameSettings.get_val("glow"))
	_fps_chk.button_pressed = bool(GameSettings.get_val("show_fps"))

	var vm := float(GameSettings.get_val("vol_master"))
	_master_slider.value = vm; _master_lbl.text = "%d%%" % int(round(vm * 100.0))
	var vs := float(GameSettings.get_val("vol_sfx"))
	_sfx_slider.value = vs; _sfx_lbl.text = "%d%%" % int(round(vs * 100.0))
	var va := float(GameSettings.get_val("vol_ambience"))
	_amb_slider.value = va; _amb_lbl.text = "%d%%" % int(round(va * 100.0))
	var vr := float(GameSettings.get_val("vol_rain"))
	_rain_slider.value = vr; _rain_lbl.text = "%d%%" % int(round(vr * 100.0))
	var vu := float(GameSettings.get_val("vol_music"))
	_music_slider.value = vu; _music_lbl.text = "%d%%" % int(round(vu * 100.0))
	_music_chk.button_pressed = bool(GameSettings.get_val("music_enabled"))
	_mute_chk.button_pressed = bool(GameSettings.get_val("muted"))

	var ms := float(GameSettings.get_val("mouse_sens"))
	_sens_slider.value = ms; _sens_lbl.text = "%.2f×" % ms
	var fv := float(GameSettings.get_val("fov"))
	_fov_slider.value = fv; _fov_lbl.text = "%d°" % int(round(fv))
	_invert_y_chk.button_pressed = bool(GameSettings.get_val("invert_y"))
	_nick_edit.text = String(GameSettings.get_val("nickname"))
	_syncing = false


func _apply_live() -> void:
	GameSettings.apply_display(get_tree())
	GameSettings.apply_audio()
	settings_applied.emit()


func _on_reset() -> void:
	Sfx.play_ui(self, "ui_click", -10.0, 0.95)
	GameSettings.reset_defaults()
	_sync_from_settings()
	_apply_live()


func open_panel() -> void:
	_sync_from_settings()
	is_open = true
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close_panel() -> void:
	if not is_open:
		return
	GameSettings.save()
	is_open = false
	visible = false
	settings_applied.emit()
	closed.emit()


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_ESCAPE:
		var h := get_tree().get_first_node_in_group("hud")
		if h != null and h.has_method("block_input_this_frame"):
			h.call("block_input_this_frame")
		close_panel()
		get_viewport().set_input_as_handled()
