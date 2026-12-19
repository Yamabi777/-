class_name UiDanceMenu
extends Control
## Стильное меню крутых танцев «Отрадная Дэнс» (клавиша B):
## 9 танцев (Лезгинка, Казачья присядка, Тренд, Шаффл, Хип-хоп кач, Диско-рейв, Робот, Волна, Фристайл),
## BPM, теги, описание, переключатель бита и быстрый выбор 1–9 / кликом.

signal dance_chosen(dance_id: String, with_beat: bool)
signal dance_stopped
signal menu_closed

const EXTRA_FREESTYLE := {
	"id": "dance",
	"title": "Фристайл",
	"tag": "КЛАССИКА",
	"bpm": 122,
	"accent": Color(0.95, 0.72, 0.36),
	"desc": "Энергичная импровизация для центральной площади и парка.",
}

const KEYCODES := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9]

var is_open: bool = false
var beat_enabled: bool = true
var active_dance: String = ""
var _cards: Dictionary = {}
var _items: Array = []
var _panel: PanelContainer
var _beat_btn: Button
var _status_lbl: Label
var _anim: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()


func is_modal_open() -> bool:
	return is_open


func _style(bg: Color, border: Color, bw: int = 1, radius: int = 8, pad: int = 12) -> StyleBoxFlat:
	return UiTheme.box(bg, border, bw, radius, pad, pad)


func _build_ui() -> void:
	_items.clear()
	for did in EmoteOverlay.DANCE_ORDER:
		var m: Dictionary = EmoteOverlay.DANCE_META[did]
		_items.append({
			"id": did,
			"title": String(m["title"]),
			"tag": String(m["tag"]),
			"bpm": int(m["bpm"]),
			"accent": m["accent"] as Color,
			"desc": String(m["desc"]),
		})
	_items.append(EXTRA_FREESTYLE)

	var dim := ColorRect.new()
	dim.color = Color(0.015, 0.022, 0.032, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			close_menu(false)
	)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(780, 0)
	_panel.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.BG_PANEL, UiTheme.BORDER_GOLD, 1, 10, 22, 18))
	center.add_child(_panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	_panel.add_child(root)

	# --- Шапка ---
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	root.add_child(head)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	head.add_child(title_box)

	var title := Label.new()
	title.text = "ТАНЦЫ · СТАНИЦА ОТРАДНАЯ"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68))
	title_box.add_child(title)

	_status_lbl = Label.new()
	_status_lbl.text = "Клавиши 1–9 или клик · Все танцы видны друзьям по сети · Движение останавливает танец"
	_status_lbl.add_theme_font_size_override("font_size", 12)
	_status_lbl.add_theme_color_override("font_color", Color(0.72, 0.78, 0.82))
	title_box.add_child(_status_lbl)

	_beat_btn = Button.new()
	_beat_btn.custom_minimum_size = Vector2(138, 36)
	_beat_btn.add_theme_font_size_override("font_size", 13)
	_beat_btn.pressed.connect(_toggle_beat)
	head.add_child(_beat_btn)
	_refresh_beat_btn()

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(36, 36)
	close_btn.add_theme_font_size_override("font_size", 15)
	close_btn.add_theme_stylebox_override("normal", _style(Color(0.14, 0.16, 0.19), Color(0.45, 0.45, 0.42), 1, 8, 4))
	close_btn.add_theme_stylebox_override("hover", _style(Color(0.32, 0.16, 0.16), Color(1.0, 0.48, 0.42), 1, 8, 4))
	close_btn.pressed.connect(func(): close_menu(false))
	head.add_child(close_btn)

	# --- Сетка танцев 3×3 ---
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	root.add_child(grid)

	for i in _items.size():
		var item: Dictionary = _items[i]
		var did: String = String(item["id"])
		var accent: Color = item["accent"]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(240, 124)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(_choose.bind(did))
		grid.add_child(btn)

		var pad := MarginContainer.new()
		pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pad.add_theme_constant_override("margin_left", 12)
		pad.add_theme_constant_override("margin_right", 10)
		pad.add_theme_constant_override("margin_top", 9)
		pad.add_theme_constant_override("margin_bottom", 8)
		btn.add_child(pad)

		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 3)
		pad.add_child(v)

		var top_row := HBoxContainer.new()
		top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_row.add_theme_constant_override("separation", 6)
		v.add_child(top_row)

		var key_lbl := Label.new()
		key_lbl.text = "%d" % (i + 1)
		key_lbl.add_theme_font_size_override("font_size", 12)
		key_lbl.add_theme_color_override("font_color", Color(0.08, 0.08, 0.10))
		key_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var key_bg := PanelContainer.new()
		key_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		key_bg.custom_minimum_size = Vector2(22, 20)
		key_bg.add_theme_stylebox_override("panel", _style(accent, accent.lightened(0.25), 0, 5, 1))
		key_bg.add_child(key_lbl)
		top_row.add_child(key_bg)

		var tag_lbl := Label.new()
		tag_lbl.text = String(item["tag"])
		tag_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tag_lbl.add_theme_font_size_override("font_size", 10)
		tag_lbl.add_theme_color_override("font_color", accent.lightened(0.18))
		top_row.add_child(tag_lbl)

		var bpm_lbl := Label.new()
		bpm_lbl.text = "%d BPM" % int(item["bpm"])
		bpm_lbl.add_theme_font_size_override("font_size", 10)
		bpm_lbl.add_theme_color_override("font_color", Color(0.72, 0.76, 0.78))
		top_row.add_child(bpm_lbl)

		var name_lbl := Label.new()
		name_lbl.text = String(item["title"])
		name_lbl.add_theme_font_size_override("font_size", 18)
		name_lbl.add_theme_color_override("font_color", Color(0.98, 0.96, 0.90))
		v.add_child(name_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = String(item["desc"])
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 11)
		desc_lbl.add_theme_color_override("font_color", Color(0.74, 0.79, 0.82))
		desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(desc_lbl)

		_cards[did] = {"btn": btn, "accent": accent}
	_refresh_cards()

	# --- Подвал ---
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	root.add_child(foot)

	var stop_btn := Button.new()
	stop_btn.text = "■ Остановить танец (0)"
	stop_btn.custom_minimum_size = Vector2(210, 36)
	stop_btn.add_theme_font_size_override("font_size", 13)
	stop_btn.add_theme_color_override("font_color", Color(1.0, 0.86, 0.82))
	stop_btn.add_theme_stylebox_override("normal", _style(Color(0.20, 0.10, 0.10, 0.94), Color(0.78, 0.34, 0.30, 0.8), 1, 8, 6))
	stop_btn.add_theme_stylebox_override("hover", _style(Color(0.32, 0.12, 0.12, 0.98), Color(1.0, 0.46, 0.40), 1, 8, 6))
	stop_btn.pressed.connect(func():
		Sfx.play_ui(self, "ui_click", -10.0, 0.9)
		active_dance = ""
		_refresh_cards()
		close_menu(true)
		dance_stopped.emit()
	)
	foot.add_child(stop_btn)

	var hint := Label.new()
	hint.text = "B / Esc — закрыть · Q — эмоции"
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.68, 0.74, 0.76))
	foot.add_child(hint)


func _refresh_beat_btn() -> void:
	if _beat_btn == null:
		return
	if beat_enabled:
		_beat_btn.text = "♪ Бит: ВКЛ"
		_beat_btn.add_theme_color_override("font_color", Color(0.10, 0.08, 0.04))
		_beat_btn.add_theme_stylebox_override("normal", _style(Color(0.92, 0.76, 0.38), Color(1.0, 0.92, 0.64), 1, 8, 6))
		_beat_btn.add_theme_stylebox_override("hover", _style(Color(0.98, 0.84, 0.48), Color(1.0, 0.96, 0.76), 1, 8, 6))
	else:
		_beat_btn.text = "♪ Бит: ВЫКЛ"
		_beat_btn.add_theme_color_override("font_color", Color(0.84, 0.84, 0.82))
		_beat_btn.add_theme_stylebox_override("normal", _style(Color(0.12, 0.14, 0.16), Color(0.42, 0.44, 0.46), 1, 8, 6))
		_beat_btn.add_theme_stylebox_override("hover", _style(Color(0.18, 0.21, 0.24), Color(0.65, 0.68, 0.70), 1, 8, 6))


func _toggle_beat() -> void:
	beat_enabled = not beat_enabled
	Sfx.play_ui(self, "ui_click", -10.0, 1.1 if beat_enabled else 0.9)
	_refresh_beat_btn()


func _refresh_cards() -> void:
	for did in _cards.keys():
		var info: Dictionary = _cards[did]
		var btn: Button = info["btn"]
		var accent: Color = info["accent"]
		var sel := String(did) == active_dance
		var normal_bg := Color(0.13, 0.16, 0.19, 0.98) if sel else Color(0.08, 0.105, 0.125, 0.94)
		var border := accent if sel else accent.darkened(0.45)
		btn.add_theme_stylebox_override("normal", _style(normal_bg, border, 2 if sel else 1, 10, 4))
		btn.add_theme_stylebox_override("hover", _style(Color(0.15, 0.19, 0.22, 0.99), accent.lightened(0.15), 2, 10, 4))
		btn.add_theme_stylebox_override("pressed", _style(Color(0.10, 0.13, 0.15, 0.99), accent, 2, 10, 4))


func set_active_dance(did: String) -> void:
	active_dance = did
	_refresh_cards()


func open_menu() -> void:
	if is_open:
		return
	is_open = true
	visible = true
	_anim = 0.0
	_refresh_cards()
	_refresh_beat_btn()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close_menu(silent: bool = true) -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	if not silent:
		menu_closed.emit()


func _choose(did: String) -> void:
	Sfx.play_ui(self, "ui_confirm", -8.0, 1.05)
	active_dance = did
	_refresh_cards()
	close_menu(true)
	dance_chosen.emit(did, beat_enabled)


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		for i in mini(_items.size(), KEYCODES.size()):
			if kc == KEYCODES[i]:
				_block_hud_input()
				_choose(String(_items[i]["id"]))
				get_viewport().set_input_as_handled()
				return
		if kc == KEY_0 or kc == KEY_SPACE:
			_block_hud_input()
			active_dance = ""
			_refresh_cards()
			close_menu(true)
			dance_stopped.emit()
			get_viewport().set_input_as_handled()
			return
		if kc == KEY_ESCAPE or kc == KEY_B or event.is_action_pressed("dance_menu"):
			_block_hud_input()
			close_menu(false)
			get_viewport().set_input_as_handled()
			return


func _block_hud_input() -> void:
	var h := get_tree().get_first_node_in_group("hud")
	if h != null and h.has_method("block_input_this_frame"):
		h.call("block_input_this_frame")


func _process(delta: float) -> void:
	if not is_open or _panel == null:
		return
	_anim = minf(_anim + delta * 6.5, 1.0)
	var ease_v := 1.0 - pow(1.0 - _anim, 3.0)
	modulate.a = ease_v
	_panel.scale = Vector2.ONE * lerpf(0.94, 1.0, ease_v)
	_panel.pivot_offset = _panel.size * 0.5
