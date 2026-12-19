class_name CharacterSelect
extends CanvasLayer
## Экран выбора героя с живым 3D-превью (SubViewport) и кнопкой старта.

signal start_requested(character_id: String)
signal net_host_requested(character_id: String)
signal net_join_requested(ip: String, character_id: String)
signal net_leave_requested
signal net_hero_changed(character_id: String)
signal settings_changed
signal copy_ip_requested

const HEROES := ["igor", "eldar", "pgf", "dima", "spartak", "narych", "nikita"]
const DESCRIPTIONS := {
	"igor": "Игорь — короткие каштановые волосы, терракотово-коричневый лонгслив, джинсы с серым камуфляжным рисунком. Серьёзный. Приём: точный прямой удар.",
	"eldar": "Эльдар — тёмные кудри, чёрный бомбер с нашивками, под ним чёрная футболка, чёрные штаны и картонная коробка в руке. Весёлый заводила. Приём: удар коробкой.",
	"pgf": "ПГФ — пышные взъерошенные каштановые волосы, чёлка закрывает глаза; тёмно-синее зип-худи с белым принтом, бежевая футболка, свободные синие джинсы, коричневые ботинки. Дерзкий. Приём: рывок вперёд.",
	"dima": "Дима — тёмно-каштановые волосы из-под чёрной кепки с белой надписью, лёгкая щетина, тёмно-бордовый оверсайз-лонгслив, тёмные джинсы, кроссовки. Спокойный лидер. Приём: мощный удар бейсболкой.",
	"spartak": "Спартак — худощавый, прямые русые волосы до плеч с пробором, серая оверсайз-футболка, серые клетчатые шорты до колен, босиком. Расслабленный. Приём: подкат-скольжение.",
	"narych": "Нарыч — худой, чёрная зип-толстовка с капюшоном на голове, лицо в тени, чёрные джинсы и кроссовки. Молчаливый одиночка. Приём: скрытность и удар из тени.",
	"nikita": "Никита — длинные тёмно-каштановые волнистые волосы до плеч, чёрная оверсайз-футболка со спущенными плечами, тёмно-синие шорты, босиком. Флегматичный силач. Приём: захват и бросок.",
}

var selected_id: String = "igor"
var hero_buttons: Dictionary = {}
var description_lbl: Label
var start_btn: Button
var preview_container: SubViewportContainer
var preview_viewport: SubViewport
var preview_stage: Node3D
var preview_rig: CharacterRig
var preview_time: float = 0.0
var _built: bool = false
# сетевой UI (Radmin VPN / LAN)
var net_host_btn: Button
var net_join_btn: Button
var net_leave_btn: Button
var net_copy_btn: Button
var net_ip_edit: LineEdit
var net_status_lbl: Label
var net_lobby_lbl: Label
var net_mode: String = "offline"
var settings_panel: UiSettingsPanel = null


func _ready() -> void:
	layer = 20
	_build_ui()
	_select("igor")


func _style(bg: Color, border: Color, bw: int = 1, radius: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(10)
	return sb


func _build_ui() -> void:
	if _built:
		return
	_built = true
	var root := Control.new()
	root.name = "SelectRoot"
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = Color(0.045, 0.062, 0.07, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)

	# декоративные полосы фона
	var stripe := ColorRect.new()
	stripe.color = Color(0.10, 0.14, 0.15, 1.0)
	stripe.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	stripe.offset_bottom = 5.0
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(stripe)
	var stripe2 := ColorRect.new()
	stripe2.color = Color(0.72, 0.58, 0.30, 0.9)
	stripe2.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	stripe2.offset_top = -4.0
	stripe2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(stripe2)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 16)
	root.add_child(margin)
	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 8)
	margin.add_child(main)

	# --- заголовок ---
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	main.add_child(head)
	var title := Label.new()
	title.text = "ОТРАДНАЯ — ЦЕНТР"
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(0.99, 0.94, 0.80))
	head.add_child(title)
	var sub := Label.new()
	sub.text = "3D-прогулка по станице · Краснодарский край · река Уруп и предгорья Кавказа"
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", Color(0.72, 0.78, 0.80))
	sub.size_flags_vertical = Control.SIZE_SHRINK_END
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sub)

	var settings_btn := _net_btn("⚙ Настройки")
	settings_btn.custom_minimum_size = Vector2(142, 38)
	settings_btn.add_theme_font_size_override("font_size", 14)
	settings_btn.pressed.connect(func():
		Sfx.play_ui(self, "ui_click", -10.0, 1.0)
		if settings_panel != null:
			settings_panel.open_panel()
	)
	head.add_child(settings_btn)

	# --- тело ---
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 26)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_child(body)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 7)
	left.custom_minimum_size = Vector2(540, 0)
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(left)
	var pick := Label.new()
	pick.text = "ВЫБЕРИТЕ ГЕРОЯ"
	pick.add_theme_font_size_override("font_size", 15)
	pick.add_theme_color_override("font_color", Color(0.88, 0.80, 0.58))
	left.add_child(pick)
	for hid in HEROES:
		var path := "res://resources/characters/%s.tres" % hid
		var d: CharacterData = load(path)
		if d == null:
			continue
		var b := Button.new()
		b.text = d.display_name
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 34)
		b.add_theme_font_size_override("font_size", 18)
		b.add_theme_color_override("font_color", Color(0.95, 0.92, 0.84))
		b.add_theme_color_override("font_hover_color", Color(1.0, 0.94, 0.78))
		b.add_theme_color_override("font_pressed_color", Color(1.0, 0.90, 0.60))
		b.pressed.connect(_on_hero_pressed.bind(hid))
		left.add_child(b)
		hero_buttons[hid] = b

	var desc_panel := PanelContainer.new()
	desc_panel.add_theme_stylebox_override("panel", _style(Color(0.065, 0.085, 0.095, 0.92), Color(0.55, 0.50, 0.38, 0.6), 1, 10))
	desc_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(desc_panel)
	description_lbl = Label.new()
	description_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description_lbl.add_theme_font_size_override("font_size", 15)
	description_lbl.add_theme_color_override("font_color", Color(0.90, 0.89, 0.84))
	desc_panel.add_child(description_lbl)

	start_btn = Button.new()
	start_btn.text = "НАЧАТЬ ПРОГУЛКУ"
	start_btn.custom_minimum_size = Vector2(0, 54)
	start_btn.add_theme_font_size_override("font_size", 22)
	start_btn.add_theme_color_override("font_color", Color(0.10, 0.08, 0.04))
	start_btn.add_theme_color_override("font_hover_color", Color(0.06, 0.05, 0.02))
	start_btn.add_theme_color_override("font_pressed_color", Color(0.10, 0.08, 0.04))
	start_btn.add_theme_stylebox_override("normal", _style(Color(0.88, 0.74, 0.42), Color(1.0, 0.90, 0.62), 1, 10))
	start_btn.add_theme_stylebox_override("hover", _style(Color(0.96, 0.83, 0.50), Color(1.0, 0.95, 0.74), 2, 10))
	start_btn.add_theme_stylebox_override("pressed", _style(Color(0.78, 0.64, 0.34), Color(1.0, 0.90, 0.62), 2, 10))
	start_btn.add_theme_stylebox_override("focus", _style(Color(0.88, 0.74, 0.42), Color(1.0, 0.95, 0.74), 2, 10))
	start_btn.pressed.connect(_on_start_pressed)
	left.add_child(start_btn)

	var foot := Label.new()
	foot.text = "Пешком и на авто · 7 героев · Q — эмоции · B — крутые танцы (9 шт.) · 12 зданий с интерьерами · сеть Radmin VPN до 8 игроков"
	foot.add_theme_font_size_override("font_size", 12)
	foot.add_theme_color_override("font_color", Color(0.68, 0.72, 0.72))
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(foot)

	# --- превью справа ---
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 4)
	body.add_child(right)
	var pframe := PanelContainer.new()
	pframe.add_theme_stylebox_override("panel", _style(Color(0.06, 0.08, 0.09, 1.0), Color(0.62, 0.55, 0.40, 0.85), 2, 12))
	pframe.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(pframe)
	preview_container = SubViewportContainer.new()
	preview_container.stretch = true
	preview_container.custom_minimum_size = Vector2(390, 300)
	preview_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pframe.add_child(preview_container)
	preview_viewport = SubViewport.new()
	preview_viewport.name = "HeroPreview"
	preview_viewport.own_world_3d = true
	preview_viewport.size = Vector2i(390, 452)
	preview_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	preview_viewport.transparent_bg = false
	preview_container.add_child(preview_viewport)
	_build_preview_stage()
	var cap := Label.new()
	cap.text = "Превью героя · нажмите танец ниже, чтобы заценить анимацию"
	cap.add_theme_font_size_override("font_size", 11)
	cap.add_theme_color_override("font_color", Color(0.62, 0.66, 0.67))
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(cap)
	var dance_bar := HBoxContainer.new()
	dance_bar.add_theme_constant_override("separation", 5)
	dance_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_child(dance_bar)
	for entry in [["greet", "Привет"], ["dance_lezginka", "Лезгинка"], ["dance_gopak", "Присядка"], ["dance_shuffle", "Шаффл"], ["vibe", "Тренд"]]:
		var db := _net_btn(entry[1])
		db.custom_minimum_size = Vector2(0, 26)
		db.add_theme_font_size_override("font_size", 11)
		db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var em_id: String = entry[0]
		db.pressed.connect(func():
			Sfx.play_ui(self, "ui_click", -10.0, 1.05)
			if preview_rig != null and is_instance_valid(preview_rig):
				preview_rig.play_preview_emotion(em_id)
		)
		dance_bar.add_child(db)
	_build_net_panel(right)
	settings_panel = UiSettingsPanel.new()
	settings_panel.name = "SettingsPanel"
	root.add_child(settings_panel)
	settings_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	settings_panel.settings_applied.connect(func(): settings_changed.emit())


func _net_btn(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 30)
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", Color(0.95, 0.92, 0.84))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.94, 0.78))
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.90, 0.60))
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.56, 0.55))
	b.add_theme_stylebox_override("normal", _style(Color(0.10, 0.13, 0.15, 0.96), Color(0.50, 0.46, 0.36, 0.75), 1, 7))
	b.add_theme_stylebox_override("hover", _style(Color(0.15, 0.18, 0.20, 0.98), Color(1.0, 0.84, 0.46), 1, 7))
	b.add_theme_stylebox_override("pressed", _style(Color(0.09, 0.11, 0.13, 0.98), Color(1.0, 0.84, 0.46), 1, 7))
	b.add_theme_stylebox_override("disabled", _style(Color(0.08, 0.09, 0.10, 0.9), Color(0.32, 0.32, 0.30, 0.6), 1, 7))
	b.add_theme_stylebox_override("focus", _style(Color(0.10, 0.13, 0.15, 0.96), Color(1.0, 0.84, 0.46), 1, 7))
	return b


func _build_net_panel(parent: VBoxContainer) -> void:
	var panel := PanelContainer.new()
	panel.name = "NetPanel"
	panel.add_theme_stylebox_override("panel", _style(Color(0.055, 0.075, 0.085, 0.94), Color(0.42, 0.52, 0.64, 0.7), 1, 10))
	parent.add_child(panel)
	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 5)
	panel.add_child(nv)
	var head := Label.new()
	head.text = "СЕТЬ · Radmin VPN / LAN (до 8 игроков, в машине — 4 места)"
	head.add_theme_font_size_override("font_size", 12)
	head.add_theme_color_override("font_color", Color(0.88, 0.80, 0.58))
	nv.add_child(head)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	nv.add_child(row)
	net_host_btn = _net_btn("Создать игру")
	net_host_btn.tooltip_text = "Вы становитесь хостом: друзья в Radmin VPN подключаются к вашему IP"
	net_host_btn.pressed.connect(_on_net_host_pressed)
	row.add_child(net_host_btn)
	net_ip_edit = LineEdit.new()
	net_ip_edit.placeholder_text = "IP хоста 26.x.x.x"
	net_ip_edit.text = String(GameSettings.get_val("last_ip"))
	net_ip_edit.custom_minimum_size = Vector2(140, 30)
	net_ip_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	net_ip_edit.add_theme_font_size_override("font_size", 12)
	row.add_child(net_ip_edit)
	net_join_btn = _net_btn("Подключиться")
	net_join_btn.pressed.connect(_on_net_join_pressed)
	row.add_child(net_join_btn)
	net_copy_btn = _net_btn("Копировать IP")
	net_copy_btn.visible = false
	net_copy_btn.tooltip_text = "Скопировать ваш IP в буфер обмена для отправки другу"
	net_copy_btn.pressed.connect(func():
		Sfx.play_ui(self, "ui_click", -10.0, 1.1)
		copy_ip_requested.emit()
	)
	row.add_child(net_copy_btn)
	net_leave_btn = _net_btn("Выйти")
	net_leave_btn.visible = false
	net_leave_btn.pressed.connect(_on_net_leave_pressed)
	row.add_child(net_leave_btn)
	net_status_lbl = Label.new()
	net_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	net_status_lbl.add_theme_font_size_override("font_size", 11)
	net_status_lbl.add_theme_color_override("font_color", Color(0.78, 0.84, 0.86))
	net_status_lbl.text = "Сетевая игра выключена. Хост нажимает «Создать игру» и сообщает свой IP Radmin VPN (26.x.x.x), остальные вводят его и жмут «Подключиться»."
	nv.add_child(net_status_lbl)
	net_lobby_lbl = Label.new()
	net_lobby_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	net_lobby_lbl.add_theme_font_size_override("font_size", 11)
	net_lobby_lbl.add_theme_color_override("font_color", Color(0.95, 0.88, 0.66))
	net_lobby_lbl.visible = false
	nv.add_child(net_lobby_lbl)


func set_net_status(text: String) -> void:
	if net_status_lbl != null:
		net_status_lbl.text = text


func set_net_lobby(lines: Array, mode: String) -> void:
	net_mode = mode
	if net_lobby_lbl != null:
		if lines.is_empty():
			net_lobby_lbl.visible = false
			net_lobby_lbl.text = ""
		else:
			net_lobby_lbl.visible = true
			net_lobby_lbl.text = "Лобби:\n" + "\n".join(lines)
	if net_leave_btn != null:
		net_leave_btn.visible = mode != "offline"
	if net_copy_btn != null:
		net_copy_btn.visible = mode == "host"
	if net_host_btn != null:
		net_host_btn.disabled = mode != "offline"
	if net_join_btn != null:
		net_join_btn.disabled = mode != "offline"
	if net_ip_edit != null:
		net_ip_edit.editable = mode == "offline"
	if start_btn != null:
		if mode == "host":
			start_btn.disabled = false
			start_btn.text = "НАЧАТЬ ИГРУ (ХОСТ)"
		elif mode == "client":
			start_btn.disabled = true
			start_btn.text = "ЖДЁМ СТАРТА ОТ ХОСТА…"
		else:
			start_btn.disabled = false
			start_btn.text = "НАЧАТЬ ПРОГУЛКУ"


func _on_net_host_pressed() -> void:
	Sfx.play_ui(self, "ui_click", -10.0, 1.0)
	net_host_requested.emit(selected_id)


func _on_net_join_pressed() -> void:
	Sfx.play_ui(self, "ui_click", -10.0, 1.0)
	var ip := net_ip_edit.text.strip_edges() if net_ip_edit != null else ""
	if ip == "":
		set_net_status("Введите IP хоста из Radmin VPN (например 26.x.x.x)")
		return
	net_join_requested.emit(ip, selected_id)


func _on_net_leave_pressed() -> void:
	Sfx.play_ui(self, "ui_click", -10.0, 1.0)
	net_leave_requested.emit()


func _build_preview_stage() -> void:
	preview_stage = Node3D.new()
	preview_stage.name = "Stage"
	preview_viewport.add_child(preview_stage)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.085, 0.115, 0.125)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.68, 0.74)
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	preview_stage.add_child(we)
	var cam := Camera3D.new()
	cam.fov = 34.0
	cam.near = 0.1
	cam.far = 60.0
	preview_stage.add_child(cam)
	cam.position = Vector3(0.0, 1.13, 3.55)
	cam.look_at(Vector3(0.0, 0.98, 0.0), Vector3.UP)
	cam.current = true
	var light := DirectionalLight3D.new()
	light.light_color = Color(1.0, 0.94, 0.84)
	light.light_energy = 1.35
	light.shadow_enabled = true
	preview_stage.add_child(light)
	light.look_at_from_position(Vector3(2.4, 3.6, 3.0), Vector3(0.0, 1.0, 0.0), Vector3.UP)
	var rim := OmniLight3D.new()
	rim.light_color = Color(0.55, 0.72, 1.0)
	rim.light_energy = 1.4
	rim.omni_range = 7.0
	rim.position = Vector3(-1.8, 2.0, -1.6)
	preview_stage.add_child(rim)
	# подиум
	var ped := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.72
	cyl.bottom_radius = 0.78
	cyl.height = 0.14
	cyl.radial_segments = 40
	ped.mesh = cyl
	ped.material_override = MatLib.flat_material(Color(0.16, 0.18, 0.17), 0.75)
	ped.position = Vector3(0.0, -0.07, 0.0)
	preview_stage.add_child(ped)
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.74
	tor.outer_radius = 0.80
	tor.rings = 48
	tor.ring_segments = 8
	ring.mesh = tor
	ring.material_override = MatLib.flat_material(Color(0.86, 0.72, 0.40), 0.35, 0.7)
	ring.position = Vector3(0.0, -0.005, 0.0)
	preview_stage.add_child(ring)
	# фон-ширма
	var back := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(5.0, 4.0)
	back.mesh = q
	back.material_override = MatLib.flat_material(Color(0.11, 0.15, 0.16), 0.95)
	back.position = Vector3(0.0, 1.3, -1.6)
	preview_stage.add_child(back)


func _select(id: String) -> void:
	if not HEROES.has(id):
		return
	selected_id = id
	for hid in hero_buttons.keys():
		var b: Button = hero_buttons[hid]
		if b == null:
			continue
		var sel := String(hid) == id
		b.add_theme_stylebox_override("normal", _style(Color(0.21, 0.19, 0.13, 0.96) if sel else Color(0.075, 0.095, 0.105, 0.92), Color(1.0, 0.82, 0.38) if sel else Color(0.48, 0.45, 0.36, 0.7), 2 if sel else 1, 8))
		b.add_theme_stylebox_override("hover", _style(Color(0.24, 0.22, 0.15, 0.98), Color(1.0, 0.86, 0.46), 2, 8))
		b.add_theme_stylebox_override("pressed", _style(Color(0.18, 0.16, 0.11, 0.98), Color(1.0, 0.86, 0.46), 2, 8))
		b.add_theme_stylebox_override("focus", _style(Color(0.21, 0.19, 0.13, 0.96) if sel else Color(0.075, 0.095, 0.105, 0.92), Color(1.0, 0.82, 0.38) if sel else Color(0.48, 0.45, 0.36, 0.7), 2 if sel else 1, 8))
		b.text = ("›  " if sel else "    ") + b.text.trim_prefix("›  ")
	if description_lbl != null:
		description_lbl.text = str(DESCRIPTIONS.get(id, ""))
	_rebuild_preview()


func _rebuild_preview() -> void:
	if preview_rig != null and is_instance_valid(preview_rig):
		preview_rig.queue_free()
		preview_rig = null
	var d: CharacterData = load("res://resources/characters/%s.tres" % selected_id)
	if d == null:
		return
	preview_rig = CharacterRig.new()
	preview_stage.add_child(preview_rig)
	preview_rig.setup(d, true)
	preview_rig.position = Vector3(0.0, 0.0, 0.0)
	# новые персонажи смотрят вперёд по -Z, камера превью стоит на +Z — разворачиваем лицом к зрителю
	preview_rig.rotation.y = PI + 0.22
	preview_time = 0.0
	preview_rig.play_emotion("greet")


func _on_hero_pressed(id: String) -> void:
	if id == selected_id:
		return
	Sfx.play_ui(self, "ui_click", -10.0, 1.0)
	_select(id)
	net_hero_changed.emit(id)


func _on_start_pressed() -> void:
	Sfx.play_ui(self, "ui_confirm", -6.0, 1.0)
	start_requested.emit(selected_id)


func _process(delta: float) -> void:
	if preview_rig == null or not is_instance_valid(preview_rig):
		return
	preview_time += delta
	# медленное вращение персонажа и повтор приветствия
	preview_rig.rotation.y += delta * 0.45
