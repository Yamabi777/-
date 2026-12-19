class_name WorldBuilder
extends Node3D
## Строит открытый мир центра станицы Отрадная из data/world_data.json.
## Геометрия группируется в чанки 256×256 м; чанки можно стримить по расстоянию.

const CHUNK_SIZE := 256.0
const ENTERABLES := {
	854251642: {"role": "store", "title": "Магазин «Пятёрочка»", "sign": "ПРОДУКТЫ", "style": "store", "levels": 1, "wall_h": 4.2},
	96914106: {"role": "pharmacy", "title": "Аптека 36,6", "sign": "АПТЕКА", "style": "pharmacy", "levels": 1, "wall_h": 3.8},
	94158161: {"role": "admin", "title": "Администрация", "sign": "АДМИНИСТРАЦИЯ", "style": "admin", "levels": 1, "wall_h": 4.2},
	854304519: {"role": "cafe", "title": "Кафе «Софора»", "sign": "КАФЕ «СОФОРА»", "style": "cafe", "levels": 1, "wall_h": 3.8},
	# --- Основные общественные здания вокруг парка, больницы и главных улиц ---
	93952207: {"role": "hospital", "title": "Центральная поликлиника", "sign": "ПОЛИКЛИНИКА", "style": "clinic", "levels": 2, "wall_h": 6.4},
	292819806: {"role": "hospital", "title": "Отрадненская ЦРБ", "sign": "ОТРАДНЕНСКАЯ ЦРБ", "style": "hospital", "levels": 2, "wall_h": 11.8},
	292819810: {"role": "hospital", "title": "ЦРБ — корпус №2", "sign": "СТАЦИОНАР ЦРБ", "style": "hospital_b", "levels": 1, "wall_h": 4.0},
	93952189: {"role": "cinema", "title": "Кинотеатр «Заря»", "sign": "КИНОТЕАТР", "style": "cinema", "levels": 1, "wall_h": 5.8},
	93952179: {"role": "pharmacy", "title": "Аптека Апрель", "sign": "АПТЕКА АПРЕЛЬ", "style": "pharmacy_green", "levels": 1, "wall_h": 3.7},
	94158155: {"role": "store", "title": "Магазин «Виктория»", "sign": "ВИКТОРИЯ", "style": "victoria", "levels": 2, "wall_h": 6.6},
	94158153: {"role": "admin", "title": "Социальная защита", "sign": "СОЦЗАЩИТА", "style": "socprotect", "levels": 1, "wall_h": 4.0},
	96914089: {"role": "rdk", "title": "РДК (Дом культуры)", "sign": "ДОМ КУЛЬТУРЫ", "style": "rdk", "levels": 2, "wall_h": 6.3},
	96914096: {"role": "post", "title": "Почта России", "sign": "ПОЧТА РОССИИ", "style": "post", "levels": 1, "wall_h": 3.8},
	366498787: {"role": "store", "title": "Универмаг", "sign": "УНИВЕРМАГ", "style": "dept_store", "levels": 1, "wall_h": 4.0},
	96914124: {"role": "bank", "title": "Сбербанк", "sign": "СБЕРБАНК", "style": "bank", "levels": 2, "wall_h": 6.3},
	96913960: {"role": "school", "title": "Школа искусств", "sign": "ШКОЛА ИСКУССТВ", "style": "art_school", "levels": 1, "wall_h": 3.8},
	295177921: {"role": "museum", "title": "Краеведческий музей", "sign": "МУЗЕЙ", "style": "museum", "levels": 1, "wall_h": 3.8},
	# --- Жилые дома с интерьерами ---
	736433652: {"role": "house", "title": "Дом на улице Ленина, 11", "sign": "ул. Ленина, 11", "style": "house_a", "levels": 1, "wall_h": 3.2},
	296477376: {"role": "house", "title": "Дом на Революционной, 14", "sign": "Революционная, 14", "style": "house_b", "levels": 2, "wall_h": 5.9},
	295178225: {"role": "house", "title": "Дом на улице Фрунзе, 31", "sign": "ул. Фрунзе, 31", "style": "house_c", "levels": 1, "wall_h": 3.2},
	295177910: {"role": "house", "title": "Дом на Красной, 72Б", "sign": "Красная, 72Б", "style": "house_d", "levels": 1, "wall_h": 3.2},
	295178218: {"role": "house", "title": "Дом на Пионерской, 42А", "sign": "Пионерская, 42А", "style": "house_e", "levels": 2, "wall_h": 5.9},
	296472025: {"role": "house", "title": "Дом на Красной, 62–64", "sign": "Красная, 62–64", "style": "house_f", "levels": 1, "wall_h": 3.2},
	296477374: {"role": "house", "title": "Дом на улице Фрунзе, 14", "sign": "ул. Фрунзе, 14", "style": "house_g", "levels": 1, "wall_h": 3.2},
	295178561: {"role": "house", "title": "Дом в Курортном переулке, 35Б", "sign": "Курортный пер., 35Б", "style": "house_h", "levels": 1, "wall_h": 3.2},
}

var data: Dictionary = {}
var bounds: Dictionary = {}
var world_min := Vector2.ZERO
var world_max := Vector2.ZERO
var chunks: Dictionary = {}
var chunk_grid := Vector2i(8, 9)
var facade_mats: Dictionary = {}
var roof_mats: Dictionary = {}
var trim_mats: Dictionary = {}
var extra_mats: Dictionary = {}
var building_by_id: Dictionary = {}
var enterable_nodes: Dictionary = {}
var doors_root: Node3D
var dynamic_root: Node3D
var lamps: Array = []
var sign_labels: Array = []
var park_info: Dictionary = {}
var landmarks: Dictionary = {}
var window_units: Dictionary = {}
var window_transforms: Dictionary = {}
var window_meta: Array = []
var street_lights_positions: Array = []
var parked_spots: Array = []
var nav_spots: Array = []
var built: bool = false
var stream_radius: float = 610.0
var _last_stream_pos: Vector3 = Vector3(1e9, 0, 1e9)
var _last_stream_radius: float = -1.0
var _chunk_stats: Dictionary = {}


func _ready() -> void:
	_ensure_loaded()


func _ensure_loaded() -> void:
	if not data.is_empty():
		return
	var f := FileAccess.open("res://data/world_data.json", FileAccess.READ)
	if f == null:
		push_error("Не найден res://data/world_data.json — запустите tools/build_world_data.py")
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("world_data.json повреждён")
		return
	data = parsed
	bounds = data["bounds"]
	world_min = Vector2(float(bounds["min_x"]), float(bounds["min_z"]))
	world_max = Vector2(float(bounds["max_x"]), float(bounds["max_z"]))
	chunk_grid = Vector2i(int(ceil(float(bounds["width"]) / CHUNK_SIZE)), int(ceil(float(bounds["height"]) / CHUNK_SIZE)))
	for bd in data["buildings"]:
		building_by_id[int(bd["id"])] = bd
	_init_materials()


func _init_materials() -> void:
	facade_mats = {
		"brick_red": MatLib.world_material("brick", Color(0.86, 0.56, 0.47), 0.36, 0.95),
		"brick_light": MatLib.world_material("brick", Color(0.98, 0.86, 0.74), 0.36, 0.95),
		"plaster_cream": MatLib.world_material("plaster", Color(0.97, 0.89, 0.72), 0.25, 0.95),
		"plaster_beige": MatLib.world_material("plaster", Color(0.90, 0.80, 0.66), 0.25, 0.95),
		"plaster_white": MatLib.world_material("plaster", Color(1.0, 0.98, 0.93), 0.25, 0.95),
		"plaster_olive": MatLib.world_material("plaster", Color(0.78, 0.82, 0.62), 0.25, 0.95),
		"plaster_pink": MatLib.world_material("plaster", Color(0.95, 0.78, 0.75), 0.25, 0.95),
		"plaster_lightblue": MatLib.world_material("plaster", Color(0.76, 0.86, 0.92), 0.25, 0.95),
		"plaster_yellow": MatLib.world_material("plaster", Color(0.98, 0.88, 0.62), 0.25, 0.95),
		"wood": MatLib.world_material("wood", Color(1.32, 1.08, 0.84), 0.38, 0.95),
		"corrugated": MatLib.world_material("corrugated", Color(0.82, 0.82, 0.76), 0.35, 0.85, 0.2),
		"concrete": MatLib.world_material("concrete", Color(0.78, 0.78, 0.76), 0.25, 0.9),
	}
	roof_mats = {
		"slate": MatLib.world_material("roof_slate", Color(0.56, 0.59, 0.63), 0.48, 1.0),
		"metal_blue": MatLib.world_material("corrugated", Color(0.45, 0.66, 0.88), 0.42, 0.85, 0.25),
		"metal_green": MatLib.world_material("corrugated", Color(0.44, 0.72, 0.62), 0.42, 0.85, 0.25),
		"metal_brown": MatLib.world_material("corrugated", Color(0.70, 0.50, 0.42), 0.42, 0.85, 0.25),
		"metal_red": MatLib.world_material("corrugated", Color(0.72, 0.40, 0.34), 0.42, 0.85, 0.25),
		"tile": MatLib.world_material("rooftile", Color(0.95, 0.80, 0.70), 0.5, 0.88),
		"flat": MatLib.world_material("concrete", Color(0.32, 0.33, 0.35), 0.25, 1.0),
	}
	trim_mats = {
		"white": MatLib.world_material("plaster", Color(1.0, 0.99, 0.95), 0.9, 0.9),
		"cream": MatLib.world_material("plaster", Color(0.95, 0.90, 0.78), 0.9, 0.9),
		"wood": MatLib.world_material("wood", Color(1.25, 0.98, 0.72), 1.0, 0.9),
		"dark": MatLib.world_material("plaster", Color(0.34, 0.31, 0.28), 0.9, 0.9),
		"brown": MatLib.world_material("wood", Color(0.95, 0.72, 0.52), 1.0, 0.9),
	}
	extra_mats = {
		"glass": MatLib.glass_material(),
		"asphalt": MatLib.world_material("asphalt", Color(0.92, 0.92, 0.94), 0.20, 1.0),
		"asphalt_patch": MatLib.world_material("asphalt", Color(0.70, 0.70, 0.72), 0.20, 1.0),
		"paving": MatLib.world_material("paving", Color(0.88, 0.87, 0.82), 0.32, 0.95),
		"paving_red": MatLib.world_material("paving", Color(0.78, 0.62, 0.55), 0.36, 0.95),
		"curb": MatLib.world_material("concrete", Color(0.78, 0.78, 0.75), 0.5, 0.9),
		"concrete": MatLib.world_material("concrete", Color(0.74, 0.74, 0.72), 0.4, 0.92),
		"concrete_dark": MatLib.world_material("concrete", Color(0.42, 0.42, 0.42), 0.45, 0.95),
		"grass": MatLib.world_material("grass", Color(0.86, 1.0, 0.76), 0.16, 1.0),
		"grass_lawn": MatLib.world_material("grass", Color(0.80, 0.97, 0.66), 0.30, 1.0),
		"ground": MatLib.world_material("ground", Color(0.80, 0.78, 0.66), 0.16, 1.0),
		"soil_field": MatLib.world_material("ground", Color(0.46, 0.39, 0.30), 0.2, 1.0),
		"sand": MatLib.world_material("ground", Color(0.92, 0.86, 0.66), 0.28, 1.0),
		"riverbed": MatLib.world_material("ground", Color(0.28, 0.30, 0.24), 0.2, 1.0),
		"metal_dark": MatLib.world_material("corrugated", Color(0.22, 0.24, 0.26), 0.9, 0.75, 0.55),
		"metal_gray": MatLib.world_material("corrugated", Color(0.55, 0.57, 0.60), 0.8, 0.8, 0.5),
		"fence_corrugated": MatLib.world_material("corrugated", Color(0.62, 0.66, 0.66), 0.55, 0.85, 0.35),
		"fence_green": MatLib.world_material("corrugated", Color(0.44, 0.66, 0.52), 0.55, 0.85, 0.3),
		"fence_brown": MatLib.world_material("corrugated", Color(0.62, 0.44, 0.34), 0.55, 0.85, 0.3),
		"wood_fence": MatLib.world_material("wood", Color(1.20, 0.98, 0.78), 0.85, 0.95),
		"wood_dark": MatLib.world_material("wood", Color(0.85, 0.70, 0.56), 0.7, 0.95),
		"slate_purple": MatLib.world_material("roof_slate", Color(0.48, 0.42, 0.48), 0.5, 1.0),
	}
	# материалы для оконных юнитов (обычные non-triplanar не нужны — используется world-трипланар)
	window_units = {
		"white_glass": {"frame": trim_mats["white"], "curtain": false, "mesh": null},
		"white_curtain": {"frame": trim_mats["white"], "curtain": true, "mesh": null},
		"wood_glass": {"frame": trim_mats["wood"], "curtain": false, "mesh": null},
		"wood_curtain": {"frame": trim_mats["wood"], "curtain": true, "mesh": null},
	}


func is_enterable(id: int) -> bool:
	return ENTERABLES.has(id)


func chunk_of(x: float, z: float) -> Vector2i:
	var cx := clampi(int(floor((x - world_min.x) / CHUNK_SIZE)), 0, chunk_grid.x - 1)
	var cz := clampi(int(floor((z - world_min.y) / CHUNK_SIZE)), 0, chunk_grid.y - 1)
	return Vector2i(cx, cz)


func chunk_key(x: float, z: float) -> String:
	var c := chunk_of(x, z)
	return "%d_%d" % [c.x, c.y]


func get_chunk(cx: int, cz: int) -> Node3D:
	cx = clampi(cx, 0, chunk_grid.x - 1)
	cz = clampi(cz, 0, chunk_grid.y - 1)
	var key := Vector2i(cx, cz)
	if chunks.has(key):
		return chunks[key]
	var n := Node3D.new()
	n.name = "Chunk_%02d_%02d" % [cx, cz]
	add_child(n)
	chunks[key] = n
	return n


func get_chunk_at(x: float, z: float) -> Node3D:
	var c := chunk_of(x, z)
	return get_chunk(c.x, c.y)


func chunk_center(key: Vector2i) -> Vector3:
	return Vector3(world_min.x + (key.x + 0.5) * CHUNK_SIZE, 0.0, world_min.y + (key.y + 0.5) * CHUNK_SIZE)


func create_chunks() -> void:
	for cz in chunk_grid.y:
		for cx in chunk_grid.x:
			get_chunk(cx, cz)
	if doors_root == null:
		doors_root = Node3D.new()
		doors_root.name = "Doors"
		add_child(doors_root)
	if dynamic_root == null:
		dynamic_root = Node3D.new()
		dynamic_root.name = "Dynamic"
		add_child(dynamic_root)


func build_all(progress: Callable = Callable()) -> void:
	_ensure_loaded()
	if built:
		return
	create_chunks()
	var steps := [
		["Рельеф, вода и парк", Callable(WorldGround, "build")],
		["Дороги, тротуары и мост", Callable(WorldRoads, "build")],
		["Здания и крыши", Callable(WorldBuildings, "build")],
		["Центральная площадь, храм и рынок", Callable(WorldLandmarks, "build")],
		["Интерьеры зданий", Callable(WorldInteriors, "build")],
		["Деревья, поля и трава", Callable(WorldNature, "build")],
		["Улицы: фонари, заборы, знаки", Callable(WorldProps, "build")],
		["Дома: наличники, цветники и уют во дворах", Callable(WorldHomeLife, "build")],
		["Баннеры и билборды по Отрадной", Callable(WorldBillboards, "build")],
		["Парк Японской софоры: кинотеатр, аллеи, памятник и площадки", Callable(WorldParkZone, "build")],
	]
	for i in steps.size():
		if progress.is_valid():
			progress.call(float(i) / float(steps.size()), steps[i][0])
		var fn: Callable = steps[i][1]
		fn.call(self)
	built = true
	update_streaming(Vector3(-70, 0, 360), true)


func update_streaming(pos: Vector3, force_all: bool = false) -> void:
	if not force_all and _last_stream_radius == stream_radius and pos.distance_squared_to(_last_stream_pos) < 36.0:
		return
	_last_stream_pos = pos
	_last_stream_radius = stream_radius
	var pr := 0.0
	if force_all:
		pr = 1.0e9
	for key in chunks.keys():
		var node: Node3D = chunks[key]
		var c := chunk_center(key)
		var dx := maxf(0.0, absf(pos.x - c.x) - CHUNK_SIZE * 0.5)
		var dz := maxf(0.0, absf(pos.z - c.z) - CHUNK_SIZE * 0.5)
		var d := sqrt(dx * dx + dz * dz)
		var vis := d <= pr or d <= stream_radius
		if node.visible != vis:
			node.visible = vis


func surface_at(pos: Vector3) -> String:
	# внутри домов с интерьером
	for id in ENTERABLES.keys():
		var bd: Dictionary = building_by_id.get(int(id), {})
		if bd.is_empty():
			continue
		var dx := pos.x - float(bd["cx"])
		var dz := pos.z - float(bd["cz"])
		var ang := -float(bd["rot_y"])
		var lx := dx * cos(ang) - dz * sin(ang)
		var lz := dx * sin(ang) + dz * cos(ang)
		if absf(lx) < float(bd["w"]) * 0.5 and absf(lz) < float(bd["d"]) * 0.5 and pos.y > -0.5 and pos.y < 6.5:
			var role: String = ENTERABLES[id]["role"]
			if role in ["house", "cafe", "museum", "rdk", "school"]:
				return "wood"
			return "tile"
	# дороги
	var best := 1.0e9
	var best_type := ""
	for r in data["roads"]:
		if r["type"] in ["footway", "path", "steps"]:
			continue
		var w := float(r["width"]) * 0.5 + 1.5
		var pts: Array = r["pts"]
		for i in range(pts.size() - 1):
			var a: Array = pts[i]
			var b: Array = pts[i + 1]
			var dx := float(b[0]) - float(a[0])
			var dz := float(b[1]) - float(a[1])
			var l2 := dx * dx + dz * dz
			if l2 < 0.01:
				continue
			var t := clampf(((pos.x - float(a[0])) * dx + (pos.z - float(a[1])) * dz) / l2, 0.0, 1.0)
			var d := Vector2(pos.x - (float(a[0]) + dx * t), pos.z - (float(a[1]) + dz * t)).length() - w
			if d < best:
				best = d
				best_type = r["type"]
	if best < 0.5:
		if best_type == "pedestrian":
			return "tile"
		return "asphalt"
	return "grass"


func is_clear_of_buildings(x: float, z: float, radius: float = 1.0) -> bool:
	for id in building_by_id.keys():
		var bd: Dictionary = building_by_id[id]
		if not ENTERABLES.has(int(id)) and WorldBuildings.is_cleared_zone(float(bd["cx"]), float(bd["cz"])):
			continue
		var local := Basis(Vector3.UP, -float(bd["rot_y"])) * Vector3(x - float(bd["cx"]), 0.0, z - float(bd["cz"]))
		if absf(local.x) < float(bd["w"]) * 0.5 + radius and absf(local.z) < float(bd["d"]) * 0.5 + radius:
			return false
	return true


func nearest_road_point(x: float, z: float, skip_types: Array = ["footway", "path", "steps"]) -> Dictionary:
	var best := {"dist": 1.0e9, "x": x, "z": z, "name": "", "type": "", "dir": Vector2(1, 0), "width": 6.0, "bridge": false}
	for r in data["roads"]:
		if skip_types.has(r["type"]):
			continue
		var pts: Array = r["pts"]
		for i in range(pts.size() - 1):
			var a: Array = pts[i]
			var b: Array = pts[i + 1]
			var dx := float(b[0]) - float(a[0])
			var dz := float(b[1]) - float(a[1])
			var l2 := dx * dx + dz * dz
			if l2 < 0.01:
				continue
			var t := clampf(((x - float(a[0])) * dx + (z - float(a[1])) * dz) / l2, 0.0, 1.0)
			var px := float(a[0]) + dx * t
			var pz := float(a[1]) + dz * t
			var d := Vector2(x - px, z - pz).length()
			if d < float(best["dist"]):
				best = {"dist": d, "x": px, "z": pz, "name": r["name"], "type": r["type"], "dir": Vector2(dx, dz).normalized(),
					"width": float(r["width"]), "bridge": bool(r["bridge"]), "id": int(r["id"])}
	return best
