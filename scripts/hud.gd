class_name GameHud
extends CanvasLayer
## Игровой интерфейс: часы/погода/локация, мини-карта, подсказки, пульт эмоций, спидометр, радиальное меню, карта, пауза.

signal emotion_selected(emotion: String)
signal dance_selected(dance_id: String, with_beat: bool)
signal dance_stopped
signal settings_changed
signal resume_requested
signal exit_requested

const EMOTE_NAMES := ["Радость", "Грусть", "Злость", "Удивление", "Смех", "Привет", "Танец", "Поклон", "Тренд"]
const HINT_TEXT := "WASD — идти · Shift — бег · Space — прыжок · ЛКМ — удар · Q / ПКМ — эмоции · B — танцы · E — дверь · F — авто · C — камера · H — сигнал · L — фары · R — дождь · T — время · M — карта · Esc — пауза"

var root: Control
var clock_lbl: Label
var speed_lbl: Label
var weather_lbl: Label
var location_lbl: Label
var prompt_lbl: Label
var hint_lbl: Label
var emote_panel: PanelContainer
var emote_labels: Array = []
var vehicle_panel: PanelContainer
var speedo_lbl: Label
var gear_lbl: Label
var lights_lbl: Label
var car_lbl: Label
var minimap: UiMinimap
var big_map_overlay: Control
var big_map: UiMinimap
var radial: UiRadialMenu
var dance_menu: UiDanceMenu
var settings_panel: UiSettingsPanel
var fps_lbl: Label
var net_badge_lbl: Label
var quest_title_lbl: Label
var quest_desc_lbl: Label
var quest_meta_lbl: Label
var joystick: UiJoystick
var toast_lbl: Label
var pause_overlay: Control
var _toast_time: float = 0.0
var _map_timer: float = 0.0
var _driving: bool = false
var _input_block_frame: int = -10
var _mouse_restore_callback: Callable = Callable()


func block_input_this_frame() -> void:
	_input_block_frame = Engine.get_frames_drawn()


func is_input_blocked() -> bool:
	return Engine.get_frames_drawn() <= _input_block_frame + 1


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("hud")


func setup(bounds: Dictionary, markers: Array, capture_mouse_cb: Callable = Callable()) -> void:
	_mouse_restore_callback = capture_mouse_cb
	root = Control.new()
	root.name = "HudRoot"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# --- статус слева сверху ---
	var status := _panel(Color(0.06, 0.08, 0.09, 0.74))
	root.add_child(status)
	status.set_anchors_preset(Control.PRESET_TOP_LEFT)
	status.position = Vector2(16, 14)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 1)
	status.add_child(sv)
	var clock_row := HBoxContainer.new()
	clock_row.add_theme_constant_override("separation", 10)
	sv.add_child(clock_row)
	clock_lbl = _label("10:12", 26, Color(0.99, 0.95, 0.84))
	clock_row.add_child(clock_lbl)
	speed_lbl = _label("время: ×1", 12, Color(0.82, 0.82, 0.74))
	clock_row.add_child(speed_lbl)
	weather_lbl = _label("ясно · день", 12, Color(0.86, 0.90, 0.96))
	sv.add_child(weather_lbl)
	location_lbl = _label("Вы: парк", 13, Color(0.98, 0.86, 0.56))
	sv.add_child(location_lbl)
	net_badge_lbl = _label("", 11, Color(0.58, 0.90, 0.72))
	net_badge_lbl.visible = false
	sv.add_child(net_badge_lbl)
	fps_lbl = _label("FPS: --", 11, Color(0.84, 0.96, 0.74))
	fps_lbl.visible = bool(GameSettings.get_val("show_fps"))
	sv.add_child(fps_lbl)

	# --- компактная карточка цели / уважения станицы ---
	var q_panel := _panel(UiTheme.BG_HUD)
	q_panel.name = "QuestPanel"
	root.add_child(q_panel)
	q_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	q_panel.position = Vector2(16, 134)
	q_panel.custom_minimum_size = Vector2(268, 0)
	var qv := VBoxContainer.new()
	qv.add_theme_constant_override("separation", 2)
	q_panel.add_child(qv)
	quest_meta_lbl = _label("ЦЕЛЬ · 0/6 · Уважение: 0", 10, UiTheme.GOLD)
	qv.add_child(quest_meta_lbl)
	quest_title_lbl = _label("Танцы на площади", 13, UiTheme.TEXT_MAIN)
	qv.add_child(quest_title_lbl)
	quest_desc_lbl = _label("Дойди до Центральной площади и станцуй (B)", 11, UiTheme.TEXT_SOFT)
	quest_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	qv.add_child(quest_desc_lbl)

	# --- мини-карта справа сверху ---
	minimap = UiMinimap.new()
	minimap.name = "Minimap"
	root.add_child(minimap)
	minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	minimap.offset_left = -16.0 - 232.0
	minimap.offset_right = -16.0
	minimap.offset_top = 14.0
	minimap.offset_bottom = 14.0 + 268.0
	minimap.setup(bounds, 190.0, "res://assets/ui/map_otradnaya_mini.png")
	minimap.markers = markers

	# --- виртуальный джойстик слева снизу ---
	joystick = UiJoystick.new()
	joystick.name = "VirtualJoystick"
	root.add_child(joystick)
	joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.offset_left = 24.0
	joystick.offset_right = 24.0 + 164.0
	joystick.offset_top = -24.0 - 164.0
	joystick.offset_bottom = -24.0
	joystick.visible = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")

	# --- панель эмоций справа снизу ---
	emote_panel = _panel(Color(0.06, 0.08, 0.09, 0.72))
	root.add_child(emote_panel)
	emote_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	emote_panel.offset_left = -16.0 - 408.0
	emote_panel.offset_right = -16.0
	emote_panel.offset_top = -44.0 - 88.0
	emote_panel.offset_bottom = -44.0
	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 4)
	emote_panel.add_child(ev)
	ev.add_child(_label("ЭМОЦИИ · Q — меню · B — танцы · 1–9", 11, Color(0.86, 0.80, 0.62)))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 2)
	ev.add_child(grid)
	for i in EMOTE_NAMES.size():
		var l := _label("%d %s" % [i + 1, EMOTE_NAMES[i]], 12, Color(0.92, 0.90, 0.84))
		grid.add_child(l)
		emote_labels.append(l)

	# --- спидометр ---
	vehicle_panel = _panel(Color(0.06, 0.08, 0.09, 0.78))
	root.add_child(vehicle_panel)
	vehicle_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	vehicle_panel.offset_left = -16.0 - 286.0
	vehicle_panel.offset_right = -16.0
	vehicle_panel.offset_top = -44.0 - 142.0
	vehicle_panel.offset_bottom = -44.0
	vehicle_panel.visible = false
	var vv := VBoxContainer.new()
	vv.add_theme_constant_override("separation", 2)
	vehicle_panel.add_child(vv)
	car_lbl = _label("Автомобиль", 13, Color(0.86, 0.80, 0.62))
	vv.add_child(car_lbl)
	var sp_row := HBoxContainer.new()
	sp_row.add_theme_constant_override("separation", 8)
	vv.add_child(sp_row)
	speedo_lbl = _label("0", 46, Color(0.99, 0.95, 0.84))
	sp_row.add_child(speedo_lbl)
	var unit := _label("км/ч", 16, Color(0.82, 0.82, 0.74))
	sp_row.add_child(unit)
	gear_lbl = _label("P", 24, Color(1.0, 0.82, 0.38))
	sp_row.add_child(gear_lbl)
	lights_lbl = _label("фары: выкл", 13, Color(0.78, 0.80, 0.80))
	vv.add_child(lights_lbl)

	# --- подсказка взаимодействия ---
	prompt_lbl = _label("", 19, Color(0.99, 0.95, 0.82), 6)
	prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_lbl.name = "PromptLabel"
	root.add_child(prompt_lbl)
	prompt_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_lbl.offset_left = -370.0
	prompt_lbl.offset_right = 370.0
	prompt_lbl.offset_top = -208.0
	prompt_lbl.offset_bottom = -148.0

	# --- нижняя строка управления ---
	hint_lbl = _label(HINT_TEXT, 11, Color(0.93, 0.91, 0.84, 0.88), 4)
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(hint_lbl)
	hint_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint_lbl.offset_left = -620.0
	hint_lbl.offset_right = 620.0
	hint_lbl.offset_top = -44.0
	hint_lbl.offset_bottom = -14.0

	# --- всплывающие уведомления ---
	toast_lbl = _label("", 18, Color(1.0, 0.88, 0.50), 5)
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_lbl.modulate.a = 0.0
	root.add_child(toast_lbl)
	toast_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_lbl.offset_left = -360.0
	toast_lbl.offset_right = 360.0
	toast_lbl.offset_top = 82.0
	toast_lbl.offset_bottom = 122.0

	# --- большая карта ---
	_build_big_map(bounds, markers)
	# --- радиальное меню ---
	radial = UiRadialMenu.new()
	radial.name = "RadialMenu"
	root.add_child(radial)
	radial.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	radial.process_mode = Node.PROCESS_MODE_ALWAYS
	radial.emotion_chosen.connect(_on_radial_chosen)
	radial.menu_closed.connect(_on_radial_closed)
	# --- меню крутых танцев (B) ---
	dance_menu = UiDanceMenu.new()
	dance_menu.name = "DanceMenu"
	root.add_child(dance_menu)
	dance_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dance_menu.dance_chosen.connect(func(did: String, with_beat: bool):
		dance_selected.emit(did, with_beat)
		_restore_mouse()
	)
	dance_menu.dance_stopped.connect(func():
		dance_stopped.emit()
		_restore_mouse()
	)
	dance_menu.menu_closed.connect(_on_radial_closed)
	# --- пауза ---
	_build_pause()
	# --- настройки (из паузы) ---
	settings_panel = UiSettingsPanel.new()
	settings_panel.name = "PauseSettings"
	root.add_child(settings_panel)
	settings_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	settings_panel.settings_applied.connect(func():
		if fps_lbl != null:
			fps_lbl.visible = bool(GameSettings.get_val("show_fps"))
		settings_changed.emit()
	)


func _style(bg: Color) -> StyleBoxFlat:
	return UiTheme.box(bg, UiTheme.BORDER_SUBTLE, 1, 8, 12, 9)


func _panel(bg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _style(bg))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _label(text: String, fs: int, color: Color = Color(0.96, 0.93, 0.84), outline: int = 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.05, 0.95))
		l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _build_big_map(bounds: Dictionary, markers: Array) -> void:
	big_map_overlay = Control.new()
	big_map_overlay.name = "BigMapOverlay"
	big_map_overlay.visible = false
	big_map_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(big_map_overlay)
	big_map_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.015, 0.022, 0.03, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	big_map_overlay.add_child(dim)

	big_map = UiMinimap.new()
	big_map.name = "BigMap"
	big_map_overlay.add_child(big_map)
	var mw := 560.0
	var mh := mw * 980.0 / 850.0
	big_map.set_anchors_preset(Control.PRESET_CENTER)
	big_map.offset_left = -mw * 0.5 - 90.0
	big_map.offset_right = mw * 0.5 - 90.0
	big_map.offset_top = -mh * 0.5 + 10.0
	big_map.offset_bottom = mh * 0.5 + 10.0
	big_map.setup(bounds, 1200.0, "res://assets/ui/map_otradnaya.png", true)
	big_map.markers = markers

	# --- Карточка информации о выбранном месте (как в GTA 5) ---
	var info_card := PanelContainer.new()
	info_card.name = "MapInfoCard"
	info_card.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.BG_PANEL, UiTheme.BORDER_GOLD, 1, 10, 18, 16))
	big_map_overlay.add_child(info_card)
	info_card.set_anchors_preset(Control.PRESET_CENTER)
	info_card.offset_left = mw * 0.5 - 66.0
	info_card.offset_right = mw * 0.5 + 234.0
	info_card.offset_top = -180.0
	info_card.offset_bottom = 140.0
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 10)
	info_card.add_child(iv)
	var cat_lbl := _label("КАРТА ОТРАДНОЙ", 11, UiTheme.GOLD)
	iv.add_child(cat_lbl)
	var name_lbl := _label("Выберите место на карте", 20, UiTheme.TEXT_MAIN)
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	iv.add_child(name_lbl)
	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(0, 1)
	div.color = UiTheme.BORDER_SUBTLE
	iv.add_child(div)
	var desc_lbl := _label("Нажмите на любую иконку, чтобы посмотреть информацию.\n\nКлик по пустому месту ставит GPS-метку с маршрутом прямо на миникарту. Правый клик — снять метку.", 13, UiTheme.TEXT_SOFT)
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	iv.add_child(desc_lbl)
	var dist_lbl := _label("", 13, UiTheme.GOLD_BRIGHT)
	iv.add_child(dist_lbl)
	var set_wp_btn := Button.new()
	set_wp_btn.text = "ПОСТАВИТЬ МЕТКУ"
	set_wp_btn.custom_minimum_size = Vector2(0, 40)
	set_wp_btn.visible = false
	UiTheme.style_primary_btn(set_wp_btn, 14, 6)
	iv.add_child(set_wp_btn)
	var clear_wp_btn := Button.new()
	clear_wp_btn.text = "СНЯТЬ МЕТКУ"
	clear_wp_btn.custom_minimum_size = Vector2(0, 34)
	clear_wp_btn.visible = UiMinimap.waypoint_active
	UiTheme.style_secondary_btn(clear_wp_btn, 12, 6, 12, 6)
	iv.add_child(clear_wp_btn)
	var sel_state := {"pos": Vector2.ZERO, "label": ""}
	big_map.marker_selected.connect(func(m: Dictionary, dist_m: int):
		cat_lbl.text = String(m.get("category", "МЕСТО")).to_upper()
		name_lbl.text = String(m.get("label", ""))
		desc_lbl.text = String(m.get("desc", "Ключевое место станицы Отрадной."))
		dist_lbl.text = "Расстояние: %d м" % dist_m
		sel_state["pos"] = m["pos"]
		sel_state["label"] = String(m.get("label", "Метка"))
		set_wp_btn.visible = true
	)
	set_wp_btn.pressed.connect(func():
		big_map.set_waypoint(sel_state["pos"], String(sel_state["label"]))
		clear_wp_btn.visible = true
		toast("GPS-метка: %s" % String(sel_state["label"]))
	)
	clear_wp_btn.pressed.connect(func():
		big_map.clear_waypoint()
		clear_wp_btn.visible = false
		toast("Метка снята")
	)
	big_map.waypoint_updated.connect(func(active: bool, _wp: Vector2, lbl: String):
		clear_wp_btn.visible = active
		if active:
			cat_lbl.text = "GPS-МАРШРУТ"
			name_lbl.text = lbl
			dist_lbl.text = "Маршрут показан фиолетовой линией"
	)
	if minimap != null:
		minimap.waypoint_arrived.connect(func(lbl: String):
			toast("Вы прибыли: %s!" % lbl)
			Sfx.play_ui(self, "ui_confirm", -6.0, 1.1)
		)

	var title := _label("ОТРАДНАЯ · КАРТА ЦЕНТРА", 22, Color(0.99, 0.94, 0.80), 4)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big_map_overlay.add_child(title)
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.offset_left = -300.0
	title.offset_right = 300.0
	title.offset_top = 18.0
	title.offset_bottom = 52.0
	var sub := _label("ЛКМ по иконке — информация · ЛКМ по карте — поставить GPS-метку · ПКМ — снять · M — закрыть", 13, Color(0.88, 0.86, 0.78), 3)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big_map_overlay.add_child(sub)
	sub.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	sub.offset_left = -460.0
	sub.offset_right = 460.0
	sub.offset_top = -30.0
	sub.offset_bottom = -6.0


func _build_pause() -> void:
	pause_overlay = Control.new()
	pause_overlay.name = "PauseOverlay"
	pause_overlay.visible = false
	pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(pause_overlay)
	pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.015, 0.022, 0.03, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_overlay.add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.BG_PANEL, UiTheme.BORDER_GOLD, 1, 10, 24, 20))
	pause_overlay.add_child(panel)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -270.0
	panel.offset_right = 270.0
	panel.offset_top = -205.0
	panel.offset_bottom = 205.0
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var t := _label("ПАУЗА", 26, UiTheme.TEXT_MAIN)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var loc := _label("Отрадная, Краснодарский край · OpenStreetMap", 12, UiTheme.GOLD)
	loc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(loc)
	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(0, 1)
	div.color = UiTheme.BORDER_SUBTLE
	v.add_child(div)
	var body := _label("WASD — движение · Shift — бег · Space — прыжок\nЛКМ — удар кулаком (джеб, кросс, хук)\nQ / ПКМ — эмоции · B — меню танцев (9 шт.)\nE — двери и качели · F — авто (4 места) · C — камера\nH — сигнал · L — фары · R — дождь · T — время · M — карта", 12, UiTheme.TEXT_SOFT)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(body)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	v.add_child(spacer)
	var resume := Button.new()
	resume.text = "ПРОДОЛЖИТЬ"
	resume.custom_minimum_size = Vector2(260, 42)
	resume.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UiTheme.style_primary_btn(resume, 14, 6)
	resume.pressed.connect(func(): resume_requested.emit())
	v.add_child(resume)
	var settings_btn := Button.new()
	settings_btn.text = "НАСТРОЙКИ"
	settings_btn.custom_minimum_size = Vector2(260, 38)
	settings_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UiTheme.style_secondary_btn(settings_btn, 13, 6)
	settings_btn.pressed.connect(func():
		if settings_panel != null:
			settings_panel.open_panel()
	)
	v.add_child(settings_btn)
	var quit_btn := Button.new()
	quit_btn.text = "ВЫХОД ИЗ ИГРЫ"
	quit_btn.custom_minimum_size = Vector2(260, 38)
	quit_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UiTheme.style_danger_btn(quit_btn, 13, 6)
	quit_btn.pressed.connect(func(): exit_requested.emit())
	v.add_child(quit_btn)


func is_modal_open() -> bool:
	if is_input_blocked():
		return true
	if radial != null and radial.is_open:
		return true
	if dance_menu != null and dance_menu.is_open:
		return true
	if settings_panel != null and settings_panel.is_open:
		return true
	if big_map_overlay != null and big_map_overlay.visible:
		return true
	if pause_overlay != null and pause_overlay.visible:
		return true
	return false


func is_blocking_map_toggle() -> bool:
	if is_input_blocked():
		return true
	if radial != null and radial.is_open:
		return true
	if dance_menu != null and dance_menu.is_open:
		return true
	if settings_panel != null and settings_panel.is_open:
		return true
	if pause_overlay != null and pause_overlay.visible:
		return true
	return false


func open_radial() -> void:
	if is_modal_open() or _driving:
		return
	radial.open_menu()


func open_dance_menu() -> void:
	if is_modal_open() or _driving or dance_menu == null:
		return
	dance_menu.open_menu()


func update_net_badge(online: bool, players: int, is_host: bool, ping_ms: int) -> void:
	if net_badge_lbl == null:
		return
	net_badge_lbl.visible = online
	if online:
		if is_host:
			net_badge_lbl.text = "Сеть: ХОСТ · игроков: %d" % players
		else:
			net_badge_lbl.text = "Сеть: %d игр. · пинг %d мс" % [players, ping_ms]


func update_fps() -> void:
	if fps_lbl != null and fps_lbl.visible:
		fps_lbl.text = "FPS: %d" % Engine.get_frames_per_second()


func update_quest(done: int, total: int, respect: int, title: String, desc: String, dist_m: int) -> void:
	if quest_meta_lbl == null:
		return
	var dist_txt := (" · %d м" % dist_m) if dist_m >= 0 else ""
	quest_meta_lbl.text = "ЦЕЛЬ · %d/%d · УВАЖЕНИЕ: %d%s" % [done, total, respect, dist_txt]
	quest_title_lbl.text = title
	quest_desc_lbl.text = desc


func _on_radial_chosen(emotion: String) -> void:
	emotion_selected.emit(emotion)
	_restore_mouse()


func _on_radial_closed() -> void:
	_restore_mouse()


func _restore_mouse() -> void:
	if is_modal_open():
		return
	if _mouse_restore_callback.is_valid():
		_mouse_restore_callback.call()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func toggle_big_map() -> bool:
	big_map_overlay.visible = not big_map_overlay.visible
	if big_map_overlay.visible:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		_restore_mouse()
	return big_map_overlay.visible


func show_pause(v: bool) -> void:
	pause_overlay.visible = v
	if not v:
		_restore_mouse()


func set_touch_mode(v: bool) -> void:
	joystick.visible = v


func set_clock(clock_text: String, speed_text: String, rain: bool, night: bool) -> void:
	clock_lbl.text = clock_text
	speed_lbl.text = speed_text
	var hour := int(clock_text.substr(0, 2))
	var w := "ночь"
	if hour >= 22 or hour < 5:
		w = "ночь"
	elif hour < 11:
		w = "утро"
	elif hour < 17:
		w = "день"
	elif hour < 22:
		w = "вечер"
	weather_lbl.text = ("осадки: дождь · " if rain else "осадки: нет · ") + w


func set_location(text: String) -> void:
	location_lbl.text = "Вы: " + text


func set_prompt(text: String) -> void:
	if prompt_lbl.text != text:
		prompt_lbl.text = text


func set_emotion_active(emotion: String) -> void:
	for i in emote_labels.size():
		var l := emote_labels[i] as Label
		if l != null:
			if i < CharacterRig.EMOTION_ORDER.size() and CharacterRig.EMOTION_ORDER[i] == emotion:
				l.modulate = Color(1.0, 0.82, 0.38)
			else:
				l.modulate = Color(1, 1, 1)


func set_driving(v: bool, car_title: String = "") -> void:
	_driving = v
	emote_panel.visible = not v
	vehicle_panel.visible = v
	if v:
		car_lbl.text = car_title


func update_vehicle(speed_kmh: float, gear: String, lights_on: bool) -> void:
	speedo_lbl.text = "%d" % int(round(speed_kmh))
	gear_lbl.text = gear
	gear_lbl.add_theme_color_override("font_color", Color(1.0, 0.55, 0.35) if gear == "R" else Color(1.0, 0.82, 0.38))
	lights_lbl.text = "фары: вкл" if lights_on else "фары: выкл"
	lights_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42) if lights_on else Color(0.72, 0.74, 0.74))


func update_map(delta: float, pos: Vector3, yaw: float, vehicles: Array, area_name: String = "") -> void:
	_map_timer -= delta
	if _map_timer > 0.0:
		return
	_map_timer = 0.07
	minimap.update_view(pos, yaw, vehicles, area_name)
	if big_map_overlay.visible:
		big_map.update_view(pos, yaw, vehicles)


func toast(text: String) -> void:
	toast_lbl.text = text
	toast_lbl.modulate.a = 1.0
	_toast_time = 2.6


func _process(delta: float) -> void:
	if _toast_time > 0.0:
		_toast_time -= delta
		if _toast_time <= 0.0:
			toast_lbl.modulate.a = 0.0
		elif _toast_time < 0.6:
			toast_lbl.modulate.a = _toast_time / 0.6
