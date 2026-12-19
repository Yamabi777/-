class_name QuestManager
extends Node
## Система заданий и «Уважения станицы» для свободной прогулки по Отрадной.
## Не мешает фрирому: отслеживает реальные действия игрока (встреча друзей, танцы на площади,
## скорость на авто, посещение Храма Рождества Пресвятой Богородицы, Вечного огня, реки Уруп).

signal progress_changed(done: int, total: int, respect: int, active_title: String, active_desc: String, dist_m: int)
signal quest_completed(title: String, reward: int)

var tasks: Array = []
var respect: int = 0
var _check_t: float = 0.0
var _world: WorldBuilder
var _player: Player
var _active_veh: Node
var _hud: GameHud
var _visited_places: Dictionary = {}
var _danced_on_square: bool = false
var _hit_100_kmh: bool = false
var _met_friends: Dictionary = {}


func setup(world: WorldBuilder, player: Player, hud: GameHud) -> void:
	name = "QuestManager"
	_world = world
	_player = player
	_hud = hud
	var sq := Vector3(-169.5, 0.0, 299.3)
	var ch := Vector3(0.0, 0.0, 970.0)
	var wm := Vector3(176.7, 0.0, 295.4)
	var urup := Vector3(410.0, 0.0, 300.0)
	if world != null:
		if world.landmarks.has("square"):
			var d: Dictionary = world.landmarks["square"]
			sq = Vector3(float(d["x"]), 0.0, float(d["z"]))
		if world.landmarks.has("church"):
			var d: Dictionary = world.landmarks["church"]
			ch = Vector3(float(d["x"]), 0.0, float(d["z"]))
		if world.landmarks.has("war_memorial"):
			var d: Dictionary = world.landmarks["war_memorial"]
			wm = Vector3(float(d["x"]), 0.0, float(d["z"]))
	tasks = [
		{"id": "square_dance", "title": "Танцы на площади", "desc": "Дойди до Центральной площади и станцуй (B)", "pos": sq, "reward": 150, "done": false},
		{"id": "meet_friends", "title": "Встреть своих", "desc": "Подойди к 3 друзьям в станице (0/3)", "pos": Vector3(-70.0, 0.0, 322.0), "reward": 120, "done": false},
		{"id": "speed_100", "title": "Разгон до 100 км/ч", "desc": "Сядь в машину (F) и разгонись до 100 км/ч", "pos": Vector3(-45.7, 0.0, 385.1), "reward": 140, "done": false},
		{"id": "memorial", "title": "Вечный огонь", "desc": "Загляни к мемориалу в парке «Софора»", "pos": wm, "reward": 100, "done": false},
		{"id": "church", "title": "Храм (1866 г.)", "desc": "Посети Храм Рождества Пресвятой Богородицы", "pos": ch, "reward": 150, "done": false},
		{"id": "river", "title": "На берег Урупа", "desc": "Доберёмся до реки Уруп или моста", "pos": urup, "reward": 120, "done": false},
		{"id": "secret_denis", "title": "Секрет: Денис", "desc": "Найди Дениса на улице Кизилова (откроет героя!)", "pos": Vector3(-765.0, 0.0, -1010.0), "reward": 300, "done": bool(GameSettings.get_val("unlocked_denis"))},
	]
	_emit_ui(Vector3(-72.0, 0.0, 355.0))


func set_active_vehicle(v: Node) -> void:
	_active_veh = v


func notify_dance(dance_id: String) -> void:
	if _player == null:
		return
	var pos := _player.global_position
	var sq: Vector3 = tasks[0]["pos"]
	if Vector2(pos.x - sq.x, pos.z - sq.z).length() < 68.0:
		_danced_on_square = true
		_complete("square_dance")
	elif respect < 5000 and EmoteOverlay.is_overlay_dance(dance_id):
		# небольшая награда за стиль на улицах
		respect += 10
		_emit_ui(pos)


func notify_door_open() -> void:
	respect += 5
	if _player != null:
		_emit_ui(_player.global_position)


func _complete(id: String) -> void:
	for t in tasks:
		if String(t["id"]) == id and not bool(t["done"]):
			t["done"] = true
			var rew := int(t["reward"])
			respect += rew
			if _hud != null:
				_hud.toast("ВЫПОЛНЕНО: %s (+%d уважения)" % [String(t["title"]), rew])
			if _player != null:
				Sfx.play_ui(_player, "ui_confirm", -6.0, 1.12)
			quest_completed.emit(String(t["title"]), rew)
			if _player != null:
				_emit_ui(_player.global_position)
			return


func _process(delta: float) -> void:
	if _player == null or _world == null or tasks.is_empty():
		return
	_check_t -= delta
	if _check_t > 0.0:
		return
	_check_t = 0.25
	var pos := _player.global_position
	var speed_kmh := 0.0
	if _active_veh != null and is_instance_valid(_active_veh):
		pos = (_active_veh as Node3D).global_position
		speed_kmh = float(_active_veh.call("get_speed_kmh"))

	# 1. Скорость 100+ км/ч
	if not _hit_100_kmh and speed_kmh >= 99.0:
		_hit_100_kmh = true
		_complete("speed_100")

	# 2. Мемориал
	var wm: Vector3 = tasks[3]["pos"]
	if not bool(tasks[3]["done"]) and Vector2(pos.x - wm.x, pos.z - wm.z).length() < 26.0:
		_complete("memorial")

	# 3. Храм
	var ch: Vector3 = tasks[4]["pos"]
	if not bool(tasks[4]["done"]) and Vector2(pos.x - ch.x, pos.z - ch.z).length() < 52.0:
		_complete("church")

	# 4. Река Уруп
	if not bool(tasks[5]["done"]):
		var main_node := get_parent()
		if main_node != null and main_node.get("_water_near") != null and float(main_node.get("_water_near")) < 28.0:
			_complete("river")

	# 5. Встретить 3 друзей (герои-NPC)
	if not bool(tasks[1]["done"]):
		var main_node := get_parent()
		if main_node != null and main_node.get("npcs") != null:
			var npcs: Array = main_node.get("npcs")
			var hero_ids := ["igor", "eldar", "pgf", "dima", "spartak", "narych", "nikita"]
			for n in npcs:
				var w := n as NpcWalker
				if w == null or w.rig == null or w.rig.data == null:
					continue
				var cid := w.rig.data.character_id
				if cid in hero_ids and not _met_friends.has(cid):
					if Vector2(pos.x - w.global_position.x, pos.z - w.global_position.z).length() < 6.5:
						_met_friends[cid] = true
						respect += 20
						if _hud != null:
							_hud.toast("Привет, %s! (+20 уважения)" % w.rig.data.display_name)
						tasks[1]["desc"] = "Подойди к 3 друзьям в станице (%d/3)" % mini(_met_friends.size(), 3)
						if _met_friends.size() >= 3:
							_complete("meet_friends")

	# 6. Танцы на площади (если игрок прямо сейчас танцует там)
	if not bool(tasks[0]["done"]) and _active_veh == null and _player.rig != null and _player.rig.emotion_active:
		var emo := _player.rig.current_emotion
		if emo in CharacterRig.DANCE_RING_IDS:
			var sq: Vector3 = tasks[0]["pos"]
			if Vector2(pos.x - sq.x, pos.z - sq.z).length() < 68.0:
				_complete("square_dance")

	# 7. Секретный квест: найти Дениса на ул. Кизилова -> разблокировка героя!
	if tasks.size() > 6 and not bool(tasks[6]["done"]):
		var dp: Vector3 = tasks[6]["pos"]
		var main_node2 := get_parent()
		if main_node2 != null and main_node2.get("npcs") != null:
			for n in main_node2.get("npcs"):
				var w := n as NpcWalker
				if w != null and w.rig != null and w.rig.data != null and w.rig.data.character_id == "denis":
					dp = w.global_position
					tasks[6]["pos"] = dp
					break
		if Vector2(pos.x - dp.x, pos.z - dp.z).length() < 10.0:
			GameSettings.set_val("unlocked_denis", true, true)
			_complete("secret_denis")
			if _hud != null:
				_hud.toast("★ СЕКРЕТНЫЙ ГЕРОЙ «ДЕНИС» РАЗБЛОКИРОВАН В МЕНЮ!")

	_emit_ui(pos)


func _emit_ui(pos: Vector3) -> void:
	var done_cnt := 0
	var active: Dictionary = {}
	for t in tasks:
		if bool(t["done"]):
			done_cnt += 1
		elif active.is_empty():
			active = t
	if active.is_empty():
		progress_changed.emit(done_cnt, tasks.size(), respect, "Все цели выполнены!", "Гуляй, танцуй и гоняй с друзьями", -1)
	else:
		var tp: Vector3 = active["pos"]
		var dm := int(round(Vector2(pos.x - tp.x, pos.z - tp.z).length()))
		progress_changed.emit(done_cnt, tasks.size(), respect, String(active["title"]), String(active["desc"]), dm)
