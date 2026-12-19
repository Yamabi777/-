extends Node3D
## Точка входа: выбор героя, сборка мира Отрадной, окружение, игрок, NPC, животные, автомобили, HUD и звук.

const START_POS := Vector3(-72.0, 0.06, 355.0)
const START_YAW_DEG := 0.0

var world: WorldBuilder
var env: EnvironmentController
var player: Player
var hud: GameHud
var select_ui: CharacterSelect
var loading_overlay: CanvasLayer
var loading_title: Label
var loading_label: Label
var loading_bar: ProgressBar
var nav_spots: Array = []
var nav_region: NavigationRegion3D
var vehicles: Array = []
var accessible_vehicles: Array = []
var npcs: Array = []
var animals: Array = []
var crowd: WorldCrowd
var markers: Array = []
var audio_wind: AudioStreamPlayer
var audio_birds: AudioStreamPlayer
var audio_city: AudioStreamPlayer
var audio_river: AudioStreamPlayer
var dance_beat: DanceBeat
var quests: QuestManager
var game_started: bool = false
var starting: bool = false
var paused: bool = false
var selected_hero: String = "igor"
var active_vehicle: Vehicle = null
var _stream_timer: float = 0.0
var _loc_timer: float = 0.0
var _loc_name: String = "Отрадная"
# --- сетевой режим (LAN / Radmin VPN через ENet) ---
var net: NetManager = null
var remote_players: Dictionary = {}
var _net_send_t: float = 0.0
var _net_sync_t: float = 0.0
var _last_roster_count: int = 0
var _amb_timer: float = 0.0
var _water_polys: Array = []
var _main_rng := RandomNumberGenerator.new()


func _ready() -> void:
	name = "Main"
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("main")
	_main_rng.seed = 20261218
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameSettings.apply_all(get_tree())
	dance_beat = DanceBeat.new()
	add_child(dance_beat)
	net = NetManager.new()
	net.name = "Net"
	add_child(net)
	net.setup(self)
	_build_loading_ui()
	select_ui = CharacterSelect.new()
	select_ui.name = "CharacterSelect"
	add_child(select_ui)
	select_ui.start_requested.connect(_on_start_requested)
	select_ui.net_host_requested.connect(_on_net_host_requested)
	select_ui.net_join_requested.connect(_on_net_join_requested)
	select_ui.net_leave_requested.connect(_on_net_leave_requested)
	select_ui.net_hero_changed.connect(_on_net_hero_changed)
	select_ui.settings_changed.connect(_on_settings_changed)
	select_ui.copy_ip_requested.connect(_on_copy_ip_requested)
	net.status_changed.connect(_on_net_status_changed)
	net.roster_changed.connect(_on_net_roster_changed)
	net.connection_changed.connect(_on_net_connection_changed)
	net.game_start_received.connect(_on_net_game_start)
	net.seats_changed.connect(_on_net_seats_changed)
	net.player_state_received.connect(_on_net_player_state)
	net.vehicle_state_received.connect(_on_net_vehicle_state)
	net.vehicle_horn_received.connect(_on_net_vehicle_horn)
	net.env_state_received.connect(_on_net_env_state)
	net.npc_hit_received.connect(_on_net_npc_hit)
	net.npcs_snapshot_received.connect(_on_net_npcs_snapshot)
	net.door_state_received.connect(_on_net_door_state)
	net.peer_removed.connect(_on_net_peer_removed)
	net.disconnected_from_server.connect(_on_net_server_lost)
	net.connection_failed_signal.connect(_on_net_connect_failed)
	if select_ui != null:
		select_ui.set_net_status(net.status_text())
		select_ui.set_net_lobby([], "offline")


func _build_loading_ui() -> void:
	loading_overlay = CanvasLayer.new()
	loading_overlay.name = "LoadingOverlay"
	loading_overlay.layer = 30
	loading_overlay.visible = false
	add_child(loading_overlay)
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	loading_overlay.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = UiTheme.BG_DEEP
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.custom_minimum_size = Vector2(560, 0)
	center.add_child(v)
	loading_title = Label.new()
	loading_title.text = "ОТРАДНАЯ — ЦЕНТР"
	loading_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_title.add_theme_font_size_override("font_size", 32)
	loading_title.add_theme_color_override("font_color", UiTheme.TEXT_MAIN)
	v.add_child(loading_title)
	var sub := Label.new()
	sub.text = "ЗАГРУЗКА СТАНИЦЫ · КРАСНОДАРСКИЙ КРАЙ"
	loading_title.add_theme_constant_override("line_spacing", 2)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 11)
	sub.add_theme_color_override("font_color", UiTheme.GOLD)
	v.add_child(sub)
	loading_bar = ProgressBar.new()
	loading_bar.custom_minimum_size = Vector2(560, 8)
	loading_bar.min_value = 0.0
	loading_bar.max_value = 100.0
	loading_bar.value = 0.0
	loading_bar.show_percentage = false
	loading_bar.add_theme_stylebox_override("background", UiTheme.box(UiTheme.BG_CARD, UiTheme.BORDER_SUBTLE, 1, 4, 0, 0))
	loading_bar.add_theme_stylebox_override("fill", UiTheme.box(UiTheme.GOLD, UiTheme.GOLD_BRIGHT, 0, 4, 0, 0))
	v.add_child(loading_bar)
	loading_label = Label.new()
	loading_label.text = "Подготовка…"
	loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_label.add_theme_font_size_override("font_size", 13)
	loading_label.add_theme_color_override("font_color", UiTheme.TEXT_SOFT)
	v.add_child(loading_label)


func _on_start_requested(id: String) -> void:
	if starting or game_started:
		return
	if net != null and net.is_online() and net.mode == "client":
		if select_ui != null:
			select_ui.set_net_status("Игру запускает хост — подождите…")
		return
	selected_hero = id
	if net != null and net.is_online():
		net.set_local_hero(id)
		net.host_start_game()
	_begin_game(id)


func _begin_game(id: String) -> void:
	if starting or game_started:
		return
	starting = true
	selected_hero = id
	if select_ui != null:
		select_ui.visible = false
		select_ui.queue_free()
		select_ui = null
	loading_overlay.visible = true
	loading_bar.value = 0.0
	_start_game()


func _on_net_game_start() -> void:
	if game_started or starting or net == null or not net.roster.has(net.my_id):
		return
	var info: Dictionary = net.roster[net.my_id]
	_begin_game(String(info.get("hero", "igor")))


func _step_loading(frac: float, text: String) -> void:
	loading_bar.value = clampf(frac * 100.0, 0.0, 100.0)
	loading_label.text = text


func _start_game() -> void:
	_step_loading(0.0, "Читаем данные OpenStreetMap…")
	await get_tree().process_frame
	await get_tree().process_frame
	world = WorldBuilder.new()
	world.name = "World"
	add_child(world)
	world._ensure_loaded()
	world.create_chunks()
	for wp in world.data["water_polygons"]:
		var pv := PackedVector2Array()
		for p in wp["pts"]:
			pv.append(Vector2(float(p[0]), float(p[1])))
		if pv.size() >= 3:
			_water_polys.append(pv)

	var steps := [
		["Рельеф, вода и парк", Callable(WorldGround, "build")],
		["Дороги, тротуары и мост через Уруп", Callable(WorldRoads, "build")],
		["Здания и крыши", Callable(WorldBuildings, "build")],
		["Центральная площадь, храм и рынок", Callable(WorldLandmarks, "build")],
		["Интерьеры домов, магазина, аптеки, администрации и кафе", Callable(WorldInteriors, "build")],
		["Деревья, поля подсолнухов и пшеницы, трава", Callable(WorldNature, "build")],
		["Улицы: фонари, заборы, знаки, ЛЭП, остановки и парковки", Callable(WorldProps, "build")],
		["Дома: наличники, цветники и уют во дворах", Callable(WorldHomeLife, "build")],
		["Баннеры и билборды по Отрадной", Callable(WorldBillboards, "build")],
		["Парк Японской софоры: кинотеатр, аллеи, памятник и площадки", Callable(WorldParkZone, "build")],
	]
	for i in steps.size():
		_step_loading(0.05 + 0.70 * float(i) / float(steps.size()), "Сборка мира: " + str(steps[i][0]) + "…")
		await get_tree().process_frame
		await get_tree().process_frame
		var fn: Callable = steps[i][1]
		fn.call(world)
	world.built = true
	world.update_streaming(START_POS, true)

	_step_loading(0.78, "Навигационная сетка улиц…")
	await get_tree().process_frame
	_collect_markers()
	var nav := NavBuilder.build(world, self)
	nav_region = nav["region"]
	nav_spots = nav["spots"]

	_step_loading(0.82, "Небо, солнце, туман и день/ночь…")
	await get_tree().process_frame
	env = EnvironmentController.new()
	add_child(env)
	env.setup(world)

	_step_loading(0.85, "Создаём героя…")
	await get_tree().process_frame
	var data: CharacterData = load("res://resources/characters/%s.tres" % selected_hero)
	player = Player.new()
	add_child(player)
	player.setup(world, data)
	var spawn_pos := START_POS
	var spawn_yaw := START_YAW_DEG
	if net != null and net.is_online():
		var my_idx := net.get_my_idx()
		if my_idx > 0:
			var ang := float(my_idx) * PI * 0.5
			spawn_pos = START_POS + Vector3(cos(ang) * 1.7, 0.0, sin(ang) * 1.7)
			spawn_yaw = START_YAW_DEG + float(my_idx) * 90.0
	player.set_spawn(spawn_pos, spawn_yaw)
	player.net = net
	player.add_to_group("player")
	player.radial_requested.connect(_on_radial_requested)
	player.dance_menu_requested.connect(_on_dance_menu_requested)
	player.entered_vehicle.connect(_on_entered_vehicle)
	player.exited_vehicle.connect(_on_exited_vehicle)
	env.focus_node = player
	GameSettings.apply_all(get_tree(), env, world, player)

	_step_loading(0.88, "Интерфейс: мини-карта, подсказки, спидометр…")
	await get_tree().process_frame
	hud = GameHud.new()
	hud.name = "HUD"
	add_child(hud)
	hud.setup(world.bounds, markers, Callable(self, "_capture_mouse"))
	hud.emotion_selected.connect(_on_emotion_selected)
	hud.dance_selected.connect(_on_dance_selected)
	hud.dance_stopped.connect(_on_dance_stopped)
	hud.settings_changed.connect(_on_settings_changed)
	hud.resume_requested.connect(_resume_game)
	hud.exit_requested.connect(_on_exit_pressed)

	_step_loading(0.91, "Ставим автомобили…")
	await get_tree().process_frame
	_spawn_vehicles()

	_step_loading(0.94, "Заселяем станицу: герои, прохожие, куры, коровы, собаки…")
	await get_tree().physics_frame
	_spawn_npcs()
	await get_tree().process_frame
	_spawn_animals()

	_step_loading(0.955, "Готовим улицы и персонажей…")
	await get_tree().process_frame

	_step_loading(0.97, "Звук станицы: ветер, птицы, река и шаги…")
	await get_tree().process_frame
	_build_ambience()
	quests = QuestManager.new()
	add_child(quests)
	quests.progress_changed.connect(func(done: int, total: int, respect: int, title: String, desc: String, dist_m: int):
		if hud != null:
			hud.update_quest(done, total, respect, title, desc, dist_m)
	)
	quests.setup(world, player, hud)

	_step_loading(1.0, "Готово! Добро пожаловать в Отрадную.")
	await get_tree().process_frame
	loading_overlay.visible = false
	game_started = true
	starting = false
	if net != null and net.is_online():
		net.on_world_ready(self)
		_on_net_seats_changed(net.vehicle_seats)
		_sync_remote_players()
		_last_roster_count = net.roster.size()
		hud.toast("Сетевая игра (Radmin VPN) · игроков: %d · F — сесть в машину (4 места)" % net.roster.size())
	else:
		hud.toast("Отрадная · выберите направление — центральная площадь к северо-западу")
	_capture_mouse()


func _capture_mouse() -> void:
	if game_started and not paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _collect_markers() -> void:
	markers.clear()
	var enterable_meta := {
		854251642: ["Пятёрочка", Color(0.95, 0.55, 0.28), "store", "МАГАЗИН", "Продуктовый магазин — можно зайти внутрь.", true],
		94158155:  ["Виктория", Color(0.95, 0.62, 0.28), "store", "МАГАЗИН", "Двухэтажный магазин на ул. Первомайской, 12. Вход открыт.", true],
		366498787: ["Универмаг", Color(0.95, 0.58, 0.30), "store", "МАГАЗИН", "Универмаг на ул. Ленина. Можно зайти внутрь.", true],
		96914106:  ["Аптека 36,6", Color(0.22, 0.82, 0.44), "pharmacy", "АПТЕКА", "Аптека в центре станицы. Вход открыт.", true],
		93952179:  ["Аптека Апрель", Color(0.20, 0.84, 0.46), "pharmacy", "АПТЕКА", "Аптека на ул. Первомайской, 20. Можно зайти внутрь.", true],
		94158161:  ["Администрация", Color(0.32, 0.58, 0.92), "admin", "ГОС. УЧРЕЖДЕНИЕ", "Сельский совет / Администрация Отрадной. Вход открыт.", true],
		94158153:  ["Социальная защита", Color(0.36, 0.62, 0.92), "admin", "ГОС. УЧРЕЖДЕНИЕ", "Соцзащита на ул. Первомайской, 10. Вход открыт.", false],
		854304519: ["Кафе «Софора»", Color(0.96, 0.68, 0.32), "cafe", "КАФЕ", "Уютное кафе в парке Японской софоры. Можно зайти внутрь.", true],
		93952207:  ["Поликлиника", Color(0.92, 0.26, 0.26), "hospital", "МЕДИЦИНА", "Центральная поликлиника на ул. Фрунзе. Внутри регистратура и кабинеты врачей.", true],
		292819806: ["Отрадненская ЦРБ", Color(0.94, 0.22, 0.22), "hospital", "МЕДИЦИНА", "Главный 4-этажный корпус районной больницы (ул. Первомайская, 6–2). Вход открыт.", true],
		292819810: ["Стационар ЦРБ", Color(0.90, 0.32, 0.32), "hospital", "МЕДИЦИНА", "Корпус №2 больничного городка ЦРБ. Можно зайти внутрь.", false],
		93952189:  ["Кинотеатр «Заря»", Color(0.84, 0.34, 0.58), "cinema", "КУЛЬТУРА", "Кинотеатр с красной крышей в центре парка. Внутри фойе, касса и зрительный зал.", true],
		96914089:  ["РДК (Дом культуры)", Color(0.76, 0.44, 0.88), "rdk", "КУЛЬТУРА", "Районный дом культуры напротив парка. Внутри зал и сцена с кулисами.", true],
		96914096:  ["Почта России", Color(0.24, 0.52, 0.94), "post", "СЕРВИС", "Отделение Почты России. Можно зайти внутрь.", true],
		96914124:  ["Сбербанк", Color(0.18, 0.78, 0.40), "bank", "БАНК", "Отделение Сбербанка на ул. Комарова. Внутри банкоматы и стойка.", true],
		96913960:  ["Школа искусств", Color(0.72, 0.46, 0.86), "school", "ОБРАЗОВАНИЕ", "Детская школа искусств. Внутри класс с пианино и партами.", false],
		295177921: ["Музей", Color(0.88, 0.72, 0.38), "school", "КУЛЬТУРА", "Краеведческий музей станицы Отрадной (ул. Первомайская, 22).", true],
	}
	for id in enterable_meta.keys():
		var bd: Dictionary = world.building_by_id.get(int(id), {})
		if not bd.is_empty():
			var meta: Array = enterable_meta[id]
			markers.append({
				"pos": Vector2(float(bd["cx"]), float(bd["cz"])),
				"label": String(meta[0]), "color": meta[1], "icon": String(meta[2]),
				"category": String(meta[3]), "desc": String(meta[4]), "major": bool(meta[5]),
			})
	if world.landmarks.has("square"):
		var sq: Dictionary = world.landmarks["square"]
		markers.append({"pos": Vector2(float(sq["x"]), float(sq["z"])), "label": "Центральная площадь", "color": Color(1.0, 0.82, 0.35), "icon": "park", "category": "ДОСТОПРИМЕЧАТЕЛЬНОСТЬ", "desc": "Главная площадь станицы Отрадной. Станцуй здесь (B) для задания!", "major": true})
	if world.landmarks.has("church"):
		var ch: Dictionary = world.landmarks["church"]
		markers.append({"pos": Vector2(float(ch["x"]), float(ch["z"])), "label": "Храм Рождества (1866)", "color": Color(0.98, 0.86, 0.38), "icon": "church", "category": "ХРАМ", "desc": "Храм Рождества Пресвятой Богородицы, построен в 1866 году.", "major": true})
	if world.landmarks.has("market"):
		var mk: Dictionary = world.landmarks["market"]
		markers.append({"pos": Vector2(float(mk["x"]), float(mk["z"])), "label": "Рынок", "color": Color(0.92, 0.56, 0.30), "icon": "store", "category": "ТОРГОВЛЯ", "desc": "Центральный рынок станицы Отрадной.", "major": true})
	if world.landmarks.has("war_memorial"):
		var wm: Dictionary = world.landmarks["war_memorial"]
		markers.append({"pos": Vector2(float(wm["x"]), float(wm["z"])), "label": "Вечный огонь", "color": Color(0.96, 0.44, 0.28), "icon": "memorial", "category": "МЕМОРИАЛ", "desc": "Мемориальный комплекс и Вечный огонь в парке Японской софоры.", "major": true})
	if world.landmarks.has("park_zone"):
		var pz: Dictionary = world.landmarks["park_zone"]
		var tk: Array = pz.get("tank", [166.5, 296.0])
		markers.append({"pos": Vector2(float(tk[0]), float(tk[1])), "label": "Танк-памятник", "color": Color(0.84, 0.62, 0.34), "icon": "memorial", "category": "ПАМЯТНИК", "desc": "Памятник-танк в восточной части парка.", "major": false})
		var sp: Array = pz.get("sports", [56.9, 310.7])
		markers.append({"pos": Vector2(float(sp[0]), float(sp[1])), "label": "Спортплощадка", "color": Color(0.40, 0.78, 0.94), "icon": "park", "category": "СПОРТ", "desc": "Спортивная площадка в центре парка.", "major": false})
	# Секретная точка: улица Кизилова (поиск Дениса)
	markers.append({
		"pos": Vector2(-765.0, -1010.0),
		"label": "ул. Кизилова (?)",
		"color": Color(1.0, 0.84, 0.26),
		"icon": "secret",
		"category": "СЕКРЕТНОЕ МЕСТО",
		"desc": "По слухам, на улице Кизилова гуляет Денис. Найди его, чтобы разблокировать секретного героя в меню!",
		"major": true,
	})
	# Школа №1 из OSM
	for poi in world.data.get("pois", []):
		var pn := String(poi.get("name", ""))
		if pn.contains("СОШ") and pn.contains("1"):
			markers.append({"pos": Vector2(float(poi["x"]), float(poi["z"])), "label": "Школа №1", "color": Color(0.46, 0.82, 0.94), "icon": "school", "category": "ОБРАЗОВАНИЕ", "desc": "МБОУ СОШ №1 им. Колесника А.С.", "major": false})
			break


func _spawn_vehicles() -> void:
	for i in world.parked_spots.size():
		var spot: Dictionary = world.parked_spots[i]
		var deco := not bool(spot.get("accessible", false))
		var v := Vehicle.new()
		v.setup(spot, i, int(spot.get("color", 0)), deco)
		v.net = net
		v.net_id = i
		add_child(v)
		vehicles.append(v)
		if not deco:
			accessible_vehicles.append(v)
			player.add_vehicle(v)


func _snap_nav(x: float, z: float, radius: float = 45.0) -> Vector3:
	if nav_spots.is_empty():
		return Vector3(x, 0.06, z)
	var p := NavBuilder.nearest_spot(nav_spots, Vector3(x, 0.06, z), radius, _main_rng)
	return Vector3(p.x, 0.06, p.z)


func _spawn_npcs() -> void:
	# другие герои гуляют по станице
	var hero_homes := {
		"igor": Vector2(-70.0, 322.0), "eldar": Vector2(-24.0, 386.0), "pgf": Vector2(-150.0, 316.0),
		"dima": Vector2(-105.0, 205.0), "spartak": Vector2(-112.0, 126.0), "narych": Vector2(-168.0, 298.0),
		"nikita": Vector2(-185.0, 304.0),
	}
	var hn := 0
	for hid in hero_homes.keys():
		hn += 1
		if String(hid) == selected_hero:
			continue
		var d: CharacterData = load("res://resources/characters/%s.tres" % str(hid))
		if d == null:
			continue
		var base: Vector2 = hero_homes[hid]
		var pos := _snap_nav(base.x, base.y, 55.0)
		var n := NpcWalker.new()
		add_child(n)
		n.setup(world, d, nav_spots, pos, 58.0, 1.32, 100 + hn)
		npcs.append(n)

	# местные жители
	var locals := [
		{"id": "npc_cossack", "x": -150.0, "z": 352.0, "r": 60.0, "sp": 1.24},
		{"id": "npc_pass1", "x": -112.0, "z": 120.0, "r": 50.0, "sp": 1.40},
		{"id": "npc_pass2", "x": -176.0, "z": 396.0, "r": 50.0, "sp": 1.34},
		{"id": "npc_schooler", "x": 68.0, "z": 115.0, "r": 55.0, "sp": 1.46},
		{"id": "npc_cossack", "x": -70.0, "z": 330.0, "r": 52.0, "sp": 1.20},
		{"id": "npc_pass1", "x": -195.0, "z": 312.0, "r": 45.0, "sp": 1.38},
		{"id": "npc_pass2", "x": -90.0, "z": 175.0, "r": 50.0, "sp": 1.28},
		{"id": "npc_schooler", "x": 8.0, "z": 392.0, "r": 50.0, "sp": 1.48},
		{"id": "npc_cossack", "x": -136.0, "z": 314.0, "r": 45.0, "sp": 1.22},
		{"id": "npc_pass1", "x": 30.0, "z": 126.0, "r": 48.0, "sp": 1.36},
	]
	var li := 0
	for loc in locals:
		li += 1
		var d: CharacterData = load("res://resources/characters/%s.tres" % str(loc["id"]))
		if d == null:
			continue
		var pos := _snap_nav(float(loc["x"]), float(loc["z"]), 45.0)
		var n := NpcWalker.new()
		add_child(n)
		n.setup(world, d, nav_spots, pos, float(loc["r"]), float(loc["sp"]), 200 + li)
		npcs.append(n)

	# секретный NPC: Денис гуляет по реальной улице Кизилова (разблокирует героя!)
	if selected_hero != "denis":
		var denis_d: CharacterData = load("res://resources/characters/denis.tres")
		if denis_d != null:
			var d_pos := Vector3(-765.0, 0.05, -1010.0)
			var dn := NpcWalker.new()
			add_child(dn)
			dn.is_secret_npc = true
			dn.setup(world, denis_d, [d_pos, Vector3(-720.0, 0.05, -1025.0), Vector3(-810.0, 0.05, -995.0)], d_pos, 48.0, 1.15, 777)
			npcs.append(dn)


func _is_water(x: float, z: float) -> bool:
	for pv in _water_polys:
		if Geometry2D.is_point_in_polygon(Vector2(x, z), pv):
			return true
	return false


func _find_ground_spot(base: Vector2, radius: float, road_clear: float = 1.5) -> Vector3:
	for attempt in 90:
		var ang := _main_rng.randf_range(0.0, TAU)
		var r := _main_rng.randf_range(0.0, radius)
		if attempt > 55:
			r = _main_rng.randf_range(radius, radius * 2.0)
		var x := base.x + cos(ang) * r
		var z := base.y + sin(ang) * r
		if not world.is_clear_of_buildings(x, z, 1.2):
			continue
		if _is_water(x, z):
			continue
		var nr := world.nearest_road_point(x, z, [])
		if float(nr["dist"]) < float(nr["width"]) * 0.5 + road_clear:
			continue
		return Vector3(x, 0.04, z)
	return Vector3(base.x, 0.04, base.y)


func _spawn_animals() -> void:
	var seed_i := 500
	# куры во дворе у дома на Красной
	var coop := _find_ground_spot(Vector2(-214.0, 82.0), 24.0, 1.2)
	for i in 6:
		var p := _find_ground_spot(Vector2(coop.x, coop.z), 9.0, 0.6)
		var a := Animal.new()
		add_child(a)
		seed_i += 1
		a.setup(world, "chicken", p, 8.5, seed_i)
		animals.append(a)
	# ещё одна стайка у дома на Курортном переулке
	var coop2 := _find_ground_spot(Vector2(205.0, -210.0), 22.0, 1.2)
	for i in 4:
		var p := _find_ground_spot(Vector2(coop2.x, coop2.z), 9.0, 0.6)
		var a := Animal.new()
		add_child(a)
		seed_i += 1
		a.setup(world, "chicken", p, 8.0, seed_i)
		animals.append(a)
	# коровы на выгоне
	var pasture1 := _find_ground_spot(Vector2(186.0, -196.0), 28.0, 2.0)
	for i in 2:
		var p := _find_ground_spot(Vector2(pasture1.x, pasture1.z), 12.0, 2.0)
		var a := Animal.new()
		add_child(a)
		seed_i += 1
		a.setup(world, "cow", p, 14.0, seed_i)
		animals.append(a)
	var pasture2 := _find_ground_spot(Vector2(-86.0, 218.0), 26.0, 2.0)
	var cow3 := Animal.new()
	add_child(cow3)
	seed_i += 1
	cow3.setup(world, "cow", pasture2, 13.0, seed_i)
	animals.append(cow3)
	# собаки в парке, на площади и у кафе
	var dog_bases := [Vector2(-58.0, 336.0), Vector2(-180.0, 300.0), Vector2(-96.0, 374.0)]
	var di := 0
	for db in dog_bases:
		di += 1
		var p := _find_ground_spot(db, 22.0, 1.2)
		var a := Animal.new()
		add_child(a)
		seed_i += 1
		a.setup(world, "dog", p, 11.0, seed_i + di * 3)
		animals.append(a)


func _make_loop(sname: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = Sfx.stream(sname, true)
	p.volume_db = db
	GameSettings.ensure_audio_buses()
	if AudioServer.get_bus_index("Ambience") >= 0:
		p.bus = "Ambience"
	add_child(p)
	if p.stream != null:
		p.play()
	return p


func _build_ambience() -> void:
	audio_wind = _make_loop("ambient_wind", -22.0)
	audio_birds = _make_loop("ambient_birds", -24.0)
	audio_city = _make_loop("ambient_city", -30.0)
	audio_river = _make_loop("ambient_river", -60.0)
	_build_ambient_music()


func _build_ambient_music() -> void:
	# Спокойный атмосферный фон (мягкие гитарные/пэд аккорды Am — F — C — G на шине Music)
	var mp := AudioStreamPlayer.new()
	mp.name = "AmbientMusic"
	mp.stream = _make_ambient_music_stream()
	mp.volume_db = -16.0
	if AudioServer.get_bus_index("Music") >= 0:
		mp.bus = "Music"
	add_child(mp)
	mp.play()


static func _make_ambient_music_stream() -> AudioStreamWAV:
	var sr := 22050
	var chord_dur := 4.0
	var chords := [
		[220.0, 261.63, 329.63, 440.0], # Am
		[174.61, 220.0, 261.63, 349.23], # F
		[196.0, 261.63, 329.63, 392.0],  # C
		[196.0, 246.94, 293.66, 392.0],  # G
	]
	var total_dur := chord_dur * float(chords.size())
	var n := int(sr * total_dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var fade := int(sr * 0.35)
	for i in n:
		var t := float(i) / float(sr)
		var ci := int(t / chord_dur) % chords.size()
		var ct := fmod(t, chord_dur)
		var ch: Array = chords[ci]
		var pad_env := sin(clampf(ct / chord_dur, 0.0, 1.0) * PI)
		var sig := 0.0
		for fi in ch.size():
			var f := float(ch[fi])
			# мягкий тёплый пэд + лёгкий перебор нот
			var pluck_t := maxf(0.0, ct - float(fi) * 0.42)
			var pluck_env := exp(-pluck_t * 1.45) if ct >= float(fi) * 0.42 else 0.0
			sig += sin(TAU * f * t) * (0.10 * pad_env + 0.14 * pluck_env)
			sig += sin(TAU * f * 0.5 * t) * 0.05 * pad_env
		var w := 1.0
		if i < fade:
			w = float(i) / float(fade)
		elif i > n - fade:
			w = float(n - i) / float(fade)
		var sample := int(round(clampf(sig * w, -0.92, 0.92) * 32767.0))
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	return wav


func _water_distance(pos: Vector2) -> float:
	var best := 1.0e9
	for pv in _water_polys:
		var poly: PackedVector2Array = pv
		var n: int = poly.size()
		if n < 3:
			continue
		for i in n:
			var d: float = NavBuilder._dist_point_seg(pos, poly[i], poly[(i + 1) % n])
			if d < best:
				best = d
	return best


func _on_radial_requested() -> void:
	if hud != null and game_started and not paused:
		hud.open_radial()


func _on_dance_menu_requested() -> void:
	if hud != null and game_started and not paused:
		hud.open_dance_menu()


func _on_dance_selected(dance_id: String, with_beat: bool) -> void:
	if player != null and active_vehicle == null:
		var ok := player.play_emotion(dance_id)
		if ok and dance_beat != null:
			if with_beat and EmoteOverlay.is_overlay_dance(dance_id):
				dance_beat.start_beat(dance_id)
			else:
				dance_beat.stop_beat()
		if ok and hud != null:
			var dname := dance_id
			if EmoteOverlay.DANCE_META.has(dance_id):
				dname = String(EmoteOverlay.DANCE_META[dance_id]["title"])
			elif dance_id == "dance":
				dname = "Фристайл"
			hud.toast("♪ Танец: %s · движение остановит" % dname)
		if ok and quests != null:
			quests.notify_dance(dance_id)


func _on_dance_stopped() -> void:
	if dance_beat != null:
		dance_beat.stop_beat()
	if player != null and player.rig != null and player.rig.emotion_active:
		player.rig.cancel_emotion()


func _on_settings_changed() -> void:
	GameSettings.apply_all(get_tree(), env, world, player)
	if net != null and net.is_online():
		net.set_local_hero(selected_hero)


func _on_copy_ip_requested() -> void:
	if net == null:
		return
	var ip := net.get_primary_ip()
	DisplayServer.clipboard_set(ip)
	if select_ui != null:
		select_ui.set_net_status("IP скопирован: %s — отправьте другу в Discord/Telegram!" % ip)


func _on_emotion_selected(emotion: String) -> void:
	if player != null and active_vehicle == null:
		player.play_emotion(emotion)
		if dance_beat != null and not EmoteOverlay.is_overlay_dance(emotion):
			dance_beat.stop_beat()


func _on_entered_vehicle(v: Node) -> void:
	active_vehicle = v as Vehicle
	hud.set_driving(true, active_vehicle.title)
	hud.set_prompt("")
	if quests != null:
		quests.set_active_vehicle(active_vehicle)
	if env != null:
		env.focus_node = active_vehicle


func _on_exited_vehicle(_v: Node) -> void:
	active_vehicle = null
	hud.set_driving(false)
	if quests != null:
		quests.set_active_vehicle(null)
	if env != null and player != null:
		env.focus_node = player
	_capture_mouse()


func _count_remote_in_vehicle(v: Vehicle) -> int:
	if v == null or net == null:
		return 0
	var c := 0
	for i in range(1, 4):
		if i < v.seats.size() and int(v.seats[i]) != -1:
			c += 1
	return c


func _process_passenger(delta: float) -> void:
	var rv: Vehicle = player.riding_vehicle
	if rv == null or net == null:
		return
	player.passenger_lock = maxf(0.0, player.passenger_lock - delta)
	if hud == null or hud.is_modal_open():
		return
	if Input.is_action_just_pressed("camera_toggle"):
		rv.cam_mode = (rv.cam_mode + 1) % 3
		rv._cam_inited = false
	if Input.is_action_just_pressed("enter_vehicle") and player.passenger_lock <= 0.0:
		player.passenger_lock = 0.5
		net.request_vehicle_exit(rv.net_id)


func _on_exit_pressed() -> void:
	get_tree().paused = false
	if net != null and net.is_online():
		net.leave()
	get_tree().quit()


# ======================= СЕТЕВОЙ РЕЖИМ (Radmin VPN / LAN) =======================

func _on_net_host_requested(hero_id: String) -> void:
	selected_hero = hero_id
	net.host_game(hero_id)
	_refresh_select_net()


func _on_net_join_requested(ip: String, hero_id: String) -> void:
	selected_hero = hero_id
	net.join_game(ip, hero_id)
	_refresh_select_net()


func _on_net_leave_requested() -> void:
	if net != null:
		net.leave()
	_refresh_select_net()


func _on_net_hero_changed(hero_id: String) -> void:
	selected_hero = hero_id
	if net != null and net.is_online():
		net.set_local_hero(hero_id)


func _on_net_status_changed(_text: String) -> void:
	_refresh_select_net()


func _on_net_connection_changed() -> void:
	_refresh_select_net()


func _on_net_roster_changed() -> void:
	_refresh_select_net()
	if game_started and net != null and net.is_online():
		_sync_remote_players()
		if net.roster.size() != _last_roster_count:
			_last_roster_count = net.roster.size()
			if hud != null:
				hud.toast("Игроков в сети: %d" % _last_roster_count)


func _refresh_select_net() -> void:
	if select_ui == null or net == null:
		return
	select_ui.set_net_status(net.status_text())
	var lines: Array = []
	for pid in net.order:
		if not net.roster.has(pid):
			continue
		var info: Dictionary = net.roster[pid]
		var tag := ""
		if int(pid) == net.my_id:
			tag = " (вы)"
		elif int(pid) == 1:
			tag = " (хост)"
		lines.append("%d. %s%s" % [int(info.get("idx", 0)) + 1, String(info.get("name", "?")), tag])
	if net.is_online() and lines.size() == 0:
		lines.append("Ожидание ответа хоста…")
	select_ui.set_net_lobby(lines, net.mode)


func _on_net_connect_failed() -> void:
	_refresh_select_net()


func _on_net_server_lost() -> void:
	if player != null:
		if player.riding_vehicle != null:
			_local_exit_passenger(player.riding_vehicle, player.ride_seat)
		if player.controlled_vehicle != null and player.controlled_vehicle is Vehicle:
			(player.controlled_vehicle as Vehicle).exit_vehicle()
	for pid in remote_players.keys().duplicate():
		var rp := remote_players[pid] as RemotePlayer
		if rp != null and is_instance_valid(rp):
			rp.queue_free()
	remote_players.clear()
	for v in vehicles:
		if v is Vehicle:
			var veh := v as Vehicle
			veh.seats = [-1, -1, -1, -1]
			veh._remote_driven = false
			veh._net_target_valid = false
			if veh.driver == null:
				veh.freeze = true
			if veh.engine_player != null:
				veh.engine_player.stop()
			if veh.tire_player != null:
				veh.tire_player.stop()
	if hud != null:
		hud.set_driving(false)
		hud.toast(net.last_status if net != null else "Соединение потеряно")
	if env != null and player != null:
		env.focus_node = player
	_capture_mouse()


func _on_net_peer_removed(pid: int) -> void:
	if remote_players.has(pid):
		var rp := remote_players[pid] as RemotePlayer
		if rp != null and is_instance_valid(rp):
			rp.queue_free()
		remote_players.erase(pid)


func _process_network(delta: float) -> void:
	_net_send_t -= delta
	if _net_send_t <= 0.0:
		_net_send_t = 0.05
		# шлём state сразу, как только есть rig (даже если анимации ещё грузятся):
		# иначе новый игрок «пропадает» у остальных до полной готовности анимаций
		if player != null and player.rig != null:
			net.send_player_state(_build_local_player_state())
		for v in vehicles:
			if v is Vehicle and (v as Vehicle).driver == player and (v as Vehicle).net_id >= 0:
				net.send_vehicle_state((v as Vehicle).state_dict())
	if net.is_host():
		_net_sync_t -= delta
		if _net_sync_t <= 0.0:
			_net_sync_t = 0.5
			if env != null:
				net.send_env_state(env.time_of_day, env.raining, env.speed_idx)
			net.send_npcs_snapshot(_build_npcs_snapshot())


func _build_local_player_state() -> Dictionary:
	var r := player.rig
	var st := {
		"id": net.my_id, "p": player.global_position, "y": r.rotation.y, "v": player.velocity,
		"f": 1 if player.is_on_floor() else 0,
		"s": r.state,
		"e": r.current_emotion if r.emotion_active else "",
		"a": r.attack_kind if r.attack_active else "",
		"h": 1 if r.hit_active else 0,
		"k": 1 if r.ko_active else 0,
		"sit": 1 if r.seated else 0,
		"in": 0, "car": -1, "seat": -1,
	}
	if player.controlled_vehicle != null:
		st["in"] = 1
		st["car"] = int(player.controlled_vehicle.get("net_id"))
		st["seat"] = 0
	elif player.riding_vehicle != null:
		st["in"] = 1
		st["car"] = int(player.riding_vehicle.get("net_id"))
		st["seat"] = player.ride_seat
	return st


func _build_npcs_snapshot() -> Array:
	var out: Array = []
	for n in npcs:
		if n is NpcWalker:
			var w := n as NpcWalker
			out.append([w.global_position, w.rig.rotation.y if w.rig != null else 0.0, w.hp])
		else:
			out.append([Vector3.ZERO, 0.0, 0.0])
	return out


func _on_net_player_state(pid: int, st: Dictionary) -> void:
	if net == null or not game_started or pid == net.my_id:
		return
	if not remote_players.has(pid):
		_sync_remote_players()
	var rp := remote_players.get(pid) as RemotePlayer
	if rp != null:
		rp.apply_snapshot(st)


func _on_net_vehicle_state(st: Dictionary) -> void:
	if not game_started:
		return
	var vidx := int(st.get("v", -1))
	if vidx < 0 or vidx >= vehicles.size():
		return
	var v := vehicles[vidx] as Vehicle
	if v == null or net == null:
		return
	if v._remote_driven or (v.seats.size() > 0 and int(v.seats[0]) != -1 and int(v.seats[0]) != net.my_id):
		v.apply_net_state(st)


func _on_net_vehicle_horn(vidx: int) -> void:
	if vidx < 0 or vidx >= vehicles.size():
		return
	var v := vehicles[vidx] as Vehicle
	if v != null:
		v.play_horn()


func _on_net_env_state(t: float, rain: bool, spd: int) -> void:
	if env == null or not game_started or net == null or net.is_host():
		return
	if env.speed_idx != spd:
		env.speed_idx = spd
	if env.raining != rain:
		env.toggle_rain()
	if absf(env.time_of_day - t) > 0.035:
		env.set_time(t)


func _on_net_npc_hit(idx: int, dmg: float, dir: Vector3, kind: String, from: Vector3) -> void:
	if not game_started or idx < 0 or idx >= npcs.size():
		return
	var n := npcs[idx] as NpcWalker
	if n != null:
		n.take_hit(dmg, dir, kind, from)


func _on_net_npcs_snapshot(data: Array) -> void:
	if not game_started:
		return
	var cnt := mini(data.size(), npcs.size())
	for i in cnt:
		var entry: Array = data[i]
		if entry.size() < 3:
			continue
		var n := npcs[i] as NpcWalker
		if n == null or n.ko_active or n.rig == null or n.rig.hit_active or n._flinch_timer > 0.0:
			continue
		var p: Vector3 = entry[0]
		var yaw := float(entry[1])
		var hp := float(entry[2])
		if Vector2(p.x - n.global_position.x, p.z - n.global_position.z).length() > 2.0:
			n.global_position = Vector3(p.x, n.global_position.y, p.z)
			n.rig.rotation.y = yaw
		if absf(n.hp - hp) > 0.5:
			n.hp = hp
			if hp <= 0.0 and not n.ko_active and n.rig != null:
				n.ko_active = true
				n.rig.play_ko()


func _on_net_door_state(idx: int, open: bool) -> void:
	var doors := get_tree().get_nodes_in_group("doors")
	if idx < 0 or idx >= doors.size():
		return
	var d := doors[idx] as HouseDoor
	if d == null:
		return
	if d.is_open != open:
		if open:
			d.open_door()
		else:
			d.close_door()


func _sync_remote_players() -> void:
	if net == null or not net.is_online() or not game_started:
		return
	for pid in net.roster.keys():
		var id := int(pid)
		if id == net.my_id:
			continue
		if not remote_players.has(id):
			_spawn_remote_player(id)
	for pid in remote_players.keys().duplicate():
		if not net.roster.has(pid):
			var rp := remote_players[pid] as RemotePlayer
			if rp != null and is_instance_valid(rp):
				rp.queue_free()
			remote_players.erase(pid)


func _spawn_remote_player(pid: int) -> void:
	if not net.roster.has(pid):
		return
	var info: Dictionary = net.roster[pid]
	var hero := String(info.get("hero", "igor"))
	var data: CharacterData = load("res://resources/characters/%s.tres" % hero)
	if data == null:
		data = load("res://resources/characters/igor.tres")
	var rp := RemotePlayer.new()
	add_child(rp)
	var idx := int(info.get("idx", 0))
	var sp := START_POS
	if idx > 0:
		var ang := float(idx) * PI * 0.5
		sp = START_POS + Vector3(cos(ang) * 1.7, 0.0, sin(ang) * 1.7)
	rp.setup(data, String(info.get("name", data.display_name)), pid, hero)
	rp.global_position = sp
	remote_players[pid] = rp


func _on_net_seats_changed(seats_data: Dictionary) -> void:
	if net == null or not game_started or player == null or vehicles.is_empty() or seats_data == null:
		return
	for k in seats_data.keys():
		var vidx := int(k)
		if vidx < 0 or vidx >= vehicles.size():
			continue
		var v := vehicles[vidx] as Vehicle
		if v == null or not v.accessible:
			continue
		var new_seats: Array = seats_data[k]
		var old_seats: Array = v.seats.duplicate()
		v.seats = new_seats.duplicate()
		_apply_vehicle_seats(v, old_seats)


func _apply_vehicle_seats(v: Vehicle, old_seats: Array) -> void:
	var my := net.my_id
	var my_old := old_seats.find(my)
	var my_new := v.seats.find(my)
	if my_new != -1 and my_old == -1:
		if int(my_new) == 0:
			if player.controlled_vehicle == null and player.seated_on == null and v.driver == null:
				player.enter_vehicle(v)
		else:
			_local_enter_passenger(v, int(my_new))
	elif my_old != -1 and my_new == -1:
		if int(my_old) == 0:
			if player.controlled_vehicle == v:
				v.exit_vehicle()
		else:
			_local_exit_passenger(v, int(my_old))
	_update_remote_riders(v)
	if int(v.seats[0]) == my:
		v._remote_driven = false
	elif int(v.seats[0]) != -1:
		if v.driver != null:
			v.exit_vehicle()
		v.freeze = true
		v.engine_force = 0.0
		v.brake = 0.0
		v.steering = 0.0
		v._remote_driven = true
		if v.engine_player != null and v.engine_player.stream != null and not v.engine_player.playing:
			v.engine_player.volume_db = -30.0
			v.engine_player.play()
	else:
		v._remote_driven = false
		v._net_target_valid = false
		if v.driver == null:
			v.freeze = true
		v.engine_force = 0.0
		v.brake = 0.0
		v.steering = 0.0
		if v.engine_player != null:
			v.engine_player.volume_db = -80.0
			v.engine_player.stop()
		if v.tire_player != null:
			v.tire_player.volume_db = -80.0
			v.tire_player.stop()


func _local_enter_passenger(v: Vehicle, seat: int) -> void:
	if player == null or player.riding_vehicle == v:
		return
	if player.seated_on != null:
		player._stand_from_ring()
	player._cancel_attack()
	player.rig.cancel_emotion()
	player.riding_vehicle = v
	player.ride_seat = seat
	player.passenger_lock = 0.4
	player.collision.disabled = true
	player.velocity = Vector3.ZERO
	player.set_active(false)
	player.camera.current = false
	v.set_local_passenger(player)
	Sfx.play_3d(v, "car_door", Vector3.ZERO, -3.0, 1.0, 25.0)
	if env != null:
		env.focus_node = v
	if hud != null:
		hud.toast("Вы сели пассажиром: %s (место %d из 4)" % [v.title, seat + 1])
	_capture_mouse()


func _local_exit_passenger(v: Vehicle, seat: int) -> void:
	var exit_pos := v.get_exit_point(seat)
	v.clear_local_passenger()
	player.riding_vehicle = null
	player.ride_seat = -1
	player.collision.disabled = false
	player.global_position = exit_pos
	player.velocity = Vector3.ZERO
	player.yaw = v.global_rotation.y
	player.piv.rotation.y = player.yaw
	player.rig.rotation.y = player.yaw
	player.set_active(true)
	player.camera.current = true
	Sfx.play_3d(v, "car_door", Vector3.ZERO, -3.0, 1.0, 25.0)
	if env != null:
		env.focus_node = player
	_capture_mouse()


func _update_remote_riders(v: Vehicle) -> void:
	for pid in remote_players.keys():
		var rp := remote_players[pid] as RemotePlayer
		if rp == null or not is_instance_valid(rp):
			continue
		if v.seats.has(int(pid)):
			rp.set_in_vehicle(v)
		elif rp.get_in_vehicle() == v:
			rp.set_in_vehicle(null)


var _water_near: float = 1.0e9


func _pause_game() -> void:
	if paused:
		return
	paused = true
	# В сетевой игре не ставим SceneTree на паузу, чтобы не замораживать остальных игроков
	if net == null or not net.is_online():
		get_tree().paused = true
	if hud != null:
		hud.set_prompt("")
		hud.show_pause(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _resume_game() -> void:
	if not paused:
		return
	paused = false
	get_tree().paused = false
	if hud != null:
		hud.show_pause(false)
	_capture_mouse()


func _process(delta: float) -> void:
	if not game_started or hud == null or player == null or env == null:
		return
	# пауза и модальные окна
	if Input.is_action_just_pressed("pause"):
		if hud.is_input_blocked():
			return
		if hud.settings_panel != null and hud.settings_panel.is_open:
			hud.settings_panel.close_panel()
		elif hud.dance_menu != null and hud.dance_menu.is_open:
			hud.dance_menu.close_menu(false)
		elif paused:
			_resume_game()
		elif hud.radial.is_open:
			hud.radial._cancel()
		elif hud.big_map_overlay.visible:
			hud.toggle_big_map()
		else:
			_pause_game()
		return
	if paused:
		return

	# большая карта (M открывает и закрывает!)
	if Input.is_action_just_pressed("map_toggle") and not hud.is_blocking_map_toggle():
		var open := hud.toggle_big_map()
		if not open:
			_capture_mouse()

	# переключатели мира
	if not hud.is_modal_open():
		if Input.is_action_just_pressed("weather_toggle"):
			if net != null and net.is_online() and not net.is_host():
				hud.toast("Погоду меняет хост игры")
			else:
				env.toggle_rain()
				hud.toast("Начался дождь" if env.raining else "Дождь прекратился")
		if Input.is_action_just_pressed("time_speed"):
			if net != null and net.is_online() and not net.is_host():
				hud.toast("Скорость времени меняет хост игры")
			else:
				env.cycle_speed()
				hud.toast(env.get_speed_label())

	# джойстик
	player.touch_input = hud.joystick.value if hud.joystick.visible else Vector2.ZERO

	# данные для HUD
	var focus_pos := player.global_position
	var map_yaw := player.rig.rotation.y
	var view_vehicles: Array = accessible_vehicles
	if active_vehicle != null:
		focus_pos = active_vehicle.global_position
		var fwd := -active_vehicle.global_transform.basis.z
		map_yaw = atan2(-fwd.x, -fwd.z)
		hud.update_vehicle(active_vehicle.get_speed_kmh(), "R" if active_vehicle.get_speed_kmh_signed() < -0.8 else ("D" if active_vehicle.get_speed_kmh() > 0.8 else "N"), active_vehicle.lights_on)
		if not hud.is_modal_open():
			hud.set_prompt("[F] Выйти · C — камера · Space — ручник · H — сигнал · L — фары" + (" · пассажиров: %d" % maxi(0, _count_remote_in_vehicle(active_vehicle)) if net != null and net.is_online() else ""))
	elif player.riding_vehicle != null:
		var rv: Vehicle = player.riding_vehicle
		focus_pos = rv.global_position
		var rfwd := -rv.global_transform.basis.z
		map_yaw = atan2(-rfwd.x, -rfwd.z)
		if not hud.is_modal_open():
			hud.set_prompt("[F] Выйти из машины · C — камера")
			hud.set_emotion_active("")
		else:
			hud.set_prompt("")
		_process_passenger(delta)
	else:
		if not hud.is_modal_open():
			hud.set_prompt(player.prompt_text)
			hud.set_emotion_active(player.rig.current_emotion if player.rig.emotion_active else "")
		else:
			hud.set_prompt("")
	hud.set_clock(env.get_clock_text(), env.get_speed_label(), env.raining, env.is_night())
	hud.update_map(delta, focus_pos, map_yaw, view_vehicles, _loc_name)
	hud.update_fps()
	if net != null:
		hud.update_net_badge(net.is_online(), net.roster.size(), net.is_host(), net.ping_ms)
	if dance_beat != null and dance_beat.playing:
		if active_vehicle != null or player.riding_vehicle != null or not player.rig.emotion_active or not EmoteOverlay.is_overlay_dance(player.rig.current_emotion):
			dance_beat.stop_beat()
			if hud != null and hud.dance_menu != null:
				hud.dance_menu.set_active_dance("")

	# локация и стриминг чанков
	_loc_timer -= delta
	if _loc_timer <= 0.0:
		_loc_timer = 0.4
		_loc_name = _location_name(focus_pos)
		hud.set_location(_loc_name)
	_stream_timer -= delta
	if _stream_timer <= 0.0:
		_stream_timer = 0.3
		world.update_streaming(focus_pos)

	# эмбиент
	if audio_wind != null:
		var target_wind := -14.0 if env.raining else -22.0
		audio_wind.volume_db = lerpf(audio_wind.volume_db, target_wind, clampf(delta * 1.2, 0.0, 1.0))
	if audio_birds != null:
		var target_birds := -60.0 if (env.is_night() or env.raining) else -23.0
		audio_birds.volume_db = lerpf(audio_birds.volume_db, target_birds, clampf(delta * 1.1, 0.0, 1.0))
	if audio_city != null:
		var target_city := -30.0 if env.is_night() else -27.0
		audio_city.volume_db = lerpf(audio_city.volume_db, target_city, clampf(delta * 0.8, 0.0, 1.0))
	_amb_timer -= delta
	if _amb_timer <= 0.0:
		_amb_timer = 0.35
		var wd := _water_distance(Vector2(focus_pos.x, focus_pos.z))
		_water_near = wd
	if audio_river != null:
		var target_river := -60.0
		if _water_near < 70.0:
			target_river = lerpf(-15.0, -36.0, clampf(_water_near / 70.0, 0.0, 1.0))
		audio_river.volume_db = lerpf(audio_river.volume_db, target_river, clampf(delta * 1.5, 0.0, 1.0))
	if net != null and net.is_online():
		_process_network(delta)


func _location_name(pos: Vector3) -> String:
	var p2 := Vector2(pos.x, pos.z)
	if world.landmarks.has("square"):
		var sq: Dictionary = world.landmarks["square"]
		if p2.distance_to(Vector2(float(sq["x"]), float(sq["z"]))) < 62.0:
			return "центральная площадь"
	if world.landmarks.has("church"):
		var ch: Dictionary = world.landmarks["church"]
		if p2.distance_to(Vector2(float(ch["x"]), float(ch["z"]))) < 75.0:
			return "храм"
	if world.landmarks.has("market"):
		var mk: Dictionary = world.landmarks["market"]
		if p2.distance_to(Vector2(float(mk["x"]), float(mk["z"]))) < 70.0:
			return "рынок"
	for pk in world.data["parks"]:
		if _point_in_poly(p2, pk["pts"]):
			return "парк Японской софоры"
	for wp in world.data["water_polygons"]:
		if String(wp.get("name", "")) == "Уруп":
			if _point_in_poly(p2, wp["pts"]) or _dist_to_poly(p2, wp["pts"]) < 42.0:
				return "река Уруп"
	var nr := world.nearest_road_point(pos.x, pos.z)
	if float(nr["dist"]) < float(nr["width"]) * 0.5 + 22.0 and String(nr["name"]) != "":
		var nm: String = String(nr["name"])
		if nm.to_lower().begins_with("улица"):
			return nm
		if nm.to_lower().begins_with("пер") or nm.to_lower().begins_with("переулок"):
			return nm
		return "ул. " + nm
	return "Отрадная"


func _point_in_poly(p: Vector2, poly: Array) -> bool:
	var inside := false
	var n := poly.size()
	var j := n - 1
	for i in n:
		var pi: Array = poly[i]
		var pj: Array = poly[j]
		var xi := float(pi[0])
		var zi := float(pi[1])
		var xj := float(pj[0])
		var zj := float(pj[1])
		if ((zi > p.y) != (zj > p.y)) and p.x < (xj - xi) * (p.y - zi) / (zj - zi) + xi:
			inside = not inside
		j = i
	return inside


func _dist_to_poly(p: Vector2, poly: Array) -> float:
	var best := 1.0e9
	var n := poly.size()
	var j := n - 1
	for i in n:
		var a := Vector2(float(poly[j][0]), float(poly[j][1]))
		var b := Vector2(float(poly[i][0]), float(poly[i][1]))
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
		j = i
	return best


func _exit_tree() -> void:
	# Освобождаем статические кэши материалов и звуков, чтобы при выходе не оставалось висящих ресурсов.
	MatLib._cache.clear()
	MatLib._tex_cache.clear()
	MatLib.glass_mat = null
	MatLib.lamp_lens_mat = null
	MatLib.water_mat = null
	Sfx._cache.clear()
	CharacterRig._face_tex.clear()
	CharacterRig._bubble_tex.clear()
