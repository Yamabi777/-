class_name WorldBuildings
extends RefCounted
## Процедурные здания из OSM-контуров: стены, скаты крыш, окна MultiMesh, двери, коллизии, вывески.

const SIGN_NAMES := [
	["Кинотеатр", "КИНОТЕАТР"], ["Центральная поликлиника", "ПОЛИКЛИНИКА"],
	["МБОУ СОШ №1", "ШКОЛА №1"], ["Почта России", "ПОЧТА РОССИИ"],
	["Универмаг", "УНИВЕРМАГ"], ["Пятёрочка", "ПЯТЁРОЧКА"], ["Виктория", "ВИКТОРИЯ"],
	["Дом интернат", "ДОМ-ИНТЕРНАТ"], ["Школа искусств", "ШКОЛА ИСКУССТВ"],
	["Сельский совет", "СЕЛЬСКИЙ СОВЕТ"], ["Социальная защита", "СОЦЗАЩИТА"],
]

## Точные переопределения фасадов, крыш и этажности по данным Google Street View (август 2013)
## для улиц Красная (от 150/148 до Первомайской) и Первомайская (от Комарова до Фрунзе).
const STREETVIEW_OVERRIDES := {
	# --- ул. Красная ---
	292732689: {"wall_h": 9.4, "roof_h": 0.4, "facade": "brick_red", "roof_mat": "flat", "roof_kind": "flat", "trim": "white"}, # 148–150 Красная (В): 3-эт. кирпичный дом
	292732687: {"wall_h": 3.3, "facade": "brick_light", "roof_mat": "slate", "roof_kind": "gable", "trim": "cream"},              # 148–150 Красная (З): светлый дом
	292732815: {"wall_h": 3.1, "facade": "concrete", "roof_mat": "metal_brown", "roof_kind": "gable", "trim": "white", "sign": "ОВОЩИ\nФРУКТЫ", "sign_bg": "orange"}, # 140–142 Красная (В): киоск «Овощи Фрукты»
	292732766: {"wall_h": 3.4, "facade": "brick_red", "roof_mat": "slate", "roof_kind": "hip", "trim": "white"},                  # 121 Красная (З): 1-эт. красный кирпич
	292732805: {"wall_h": 6.4, "roof_h": 1.6, "facade": "brick_red", "roof_mat": "slate", "roof_kind": "hip", "trim": "white"}, # 138 Красная (В): 2-эт. красный кирпич
	292732723: {"wall_h": 3.4, "facade": "plaster_beige", "roof_mat": "slate", "roof_kind": "gable", "trim": "white"},          # 93–91 Красная (З): бежевый магазин
	292819296: {"wall_h": 3.8, "roof_h": 1.4, "facade": "plaster_olive", "roof_mat": "metal_red", "roof_kind": "gable", "trim": "white"}, # 85–83 Красная (В): мятно-зелёный магазин
	242536264: {"wall_h": 6.6, "roof_h": 1.2, "facade": "plaster_cream", "roof_mat": "flat", "roof_kind": "flat", "trim": "white"}, # 71 Красная (В): 2-эт. кремовый ТЦ
	366498823: {"wall_h": 3.7, "facade": "plaster_beige", "roof_mat": "metal_red", "roof_kind": "hip", "trim": "white"},          # 90 Красная (ЮЗ): 1-эт. бежевый
	96914142:  {"wall_h": 6.6, "roof_h": 0.4, "facade": "concrete", "roof_mat": "flat", "roof_kind": "flat", "trim": "white"},  # 90 Красная (В): 2-эт. серо-кремовый
	96914211:  {"wall_h": 3.6, "facade": "plaster_lightblue", "roof_mat": "metal_brown", "roof_kind": "hip", "trim": "white"},  # 90 Красная (СЗ): бело-голубой
	# --- ул. Первомайская ---
	295177921: {"wall_h": 3.8, "facade": "plaster_cream", "roof_mat": "metal_brown", "roof_kind": "hip", "trim": "white", "blue_band": true}, # 22 Первомайская (СЗ): банк с синим поясом
	96913956:  {"wall_h": 3.8, "facade": "plaster_white", "roof_mat": "slate", "roof_kind": "hip", "trim": "white"},          # 22 Первомайская (ЮЗ): белый кирпич
	96913958:  {"wall_h": 6.4, "roof_h": 1.8, "facade": "plaster_white", "roof_mat": "slate", "roof_kind": "gable", "trim": "white", "blue_balcony": true}, # 3 Первомайская (Ю): 2-эт. белый с синими балконами
	96911144:  {"wall_h": 6.8, "roof_h": 0.5, "facade": "plaster_beige", "roof_mat": "flat", "roof_kind": "flat", "trim": "white"}, # 20 Первомайская (С): 2-эт. ДК
	93952179:  {"wall_h": 3.7, "facade": "plaster_olive", "roof_mat": "metal_green", "roof_kind": "hip", "trim": "white", "sign": "АПТЕКА\nАПРЕЛЬ", "sign_bg": "green"}, # 20 Первомайская (Ю): Аптека Апрель
	96913934:  {"wall_h": 7.6, "roof_h": 0.4, "facade": "plaster_beige", "roof_mat": "flat", "roof_kind": "flat", "trim": "white"}, # 18 Первомайская (С): 2–3 эт. панельное
	295177907: {"wall_h": 6.4, "roof_h": 1.6, "facade": "brick_red", "roof_mat": "metal_brown", "roof_kind": "hip", "trim": "white"}, # 16 Первомайская (С): 2-эт. красный кирпич
	94158155:  {"wall_h": 6.6, "roof_h": 1.8, "facade": "plaster_cream", "roof_mat": "metal_red", "roof_kind": "hip", "trim": "white", "blue_band": true}, # 12 Первомайская (С): 2-эт. кремовый с синей полосой
	94158153:  {"wall_h": 6.4, "roof_h": 1.6, "facade": "brick_light", "roof_mat": "slate", "roof_kind": "hip", "trim": "white"}, # 10 Первомайская (С): Соцзащита
	# --- ул. Первомайская (8 -> 2, восток, у ЦРБ) ---
	94158158:  {"wall_h": 6.4, "roof_h": 1.6, "facade": "plaster_lightblue", "roof_mat": "slate", "roof_kind": "hip", "trim": "white"}, # 8 Первомайская: 2-эт. голубой кирпич
	854304521: {"wall_h": 3.2, "roof_h": 0.4, "facade": "brick_red", "roof_mat": "flat", "roof_kind": "flat", "trim": "white", "sign": "МАГАЗИН\nСОФОРА", "sign_bg": "orange"}, # 6 Первомайская (угол парка): павильон Софора
	295178251: {"wall_h": 3.5, "facade": "brick_light", "roof_mat": "metal_red", "roof_kind": "hip", "trim": "white"}, # 6 Первомайская (С): светлый кирпич, красно-коричневая крыша
	295178231: {"wall_h": 3.4, "facade": "brick_light", "roof_mat": "metal_red", "roof_kind": "hip", "trim": "white"}, # 4 Первомайская (С): светлый кирпич
	242536055: {"wall_h": 6.5, "roof_h": 2.0, "facade": "brick_red", "roof_mat": "slate", "roof_kind": "gable", "trim": "white"}, # 2 Первомайская / Курортная: 2-эт. красный кирпич
	366785345: {"wall_h": 3.8, "roof_h": 0.4, "facade": "brick_red", "roof_mat": "flat", "roof_kind": "flat", "trim": "white"}, # 2 Первомайская (Ю): вост. крыло ЦРБ
	# --- ул. Фрунзе (42 -> 40, севернее Первомайской) ---
	295178243: {"wall_h": 6.2, "roof_h": 0.4, "facade": "brick_light", "roof_mat": "flat", "roof_kind": "flat", "trim": "white"}, # 42 Фрунзе (В): 2-эт. светлый силикатный кирпич
	295178249: {"wall_h": 6.3, "roof_h": 0.4, "facade": "brick_red", "roof_mat": "flat", "roof_kind": "flat", "trim": "white"}, # 40–42 Фрунзе (В): 2-эт. красный кирпич
	295178248: {"wall_h": 3.5, "roof_h": 0.4, "facade": "plaster_pink", "roof_mat": "flat", "roof_kind": "flat", "trim": "white", "sign": "HOTEL\nVIKTORIA", "sign_bg": "green"}, # 42 Фрунзе (З): отель Viktoria
	295178237: {"wall_h": 3.4, "facade": "brick_red", "roof_mat": "slate", "roof_kind": "gable", "trim": "white"}, # 41 Фрунзе: 1-эт. красный кирпич
	295178212: {"wall_h": 3.4, "facade": "brick_red", "roof_mat": "slate", "roof_kind": "hip", "trim": "white"}, # 40 Фрунзе: 1-эт. красный кирпич
}


static func build(world: WorldBuilder) -> void:
	_init_window_units(world)
	var batches: Dictionary = {}
	var bodies: Dictionary = {}
	var sign_requests: Array = []
	var bridge_ids := {}
	for br in world.data["bridges"]:
		bridge_ids[int(br["id"])] = true
	for bd in world.data["buildings"]:
		var id := int(bd["id"])
		if world.ENTERABLES.has(id):
			continue
		var x := float(bd["cx"])
		var z := float(bd["cz"])
		if is_cleared_zone(x, z):
			continue
		var key := world.chunk_key(x, z)
		if not batches.has(key):
			batches[key] = MeshBatch.new()
		if not bodies.has(key):
			bodies[key] = {"shapes": []}
		var mb: MeshBatch = batches[key]
		_generate_building(world, mb, bd, key, sign_requests)
		# коллизия (учитываем переопределённую высоту из Street View)
		var col_wh: float = float(bd["wall_h"])
		var col_rh: float = float(bd["roof_h"])
		if STREETVIEW_OVERRIDES.has(id):
			var ov_c: Dictionary = STREETVIEW_OVERRIDES[id]
			if ov_c.has("wall_h"):
				col_wh = float(ov_c["wall_h"])
			if ov_c.has("roof_h"):
				col_rh = float(ov_c["roof_h"])
		var col_h: float = col_wh + col_rh * 0.55
		bodies[key]["shapes"].append({
			"center": Vector3(x, col_h * 0.5, z),
			"size": Vector3(float(bd["w"]) + 0.08, col_h, float(bd["d"]) + 0.08),
			"rot_y": float(bd["rot_y"]),
		})
	# коммит батчей
	for key in batches.keys():
		var coords: PackedStringArray = String(key).split("_")
		var chunk := world.get_chunk(int(coords[0]), int(coords[1]))
		var mb: MeshBatch = batches[key]
		mb.commit(chunk, "Buildings_" + key, true)
	# коллизии одним StaticBody3D на чанк
	for key in bodies.keys():
		var coords: PackedStringArray = String(key).split("_")
		var chunk := world.get_chunk(int(coords[0]), int(coords[1]))
		var body := StaticBody3D.new()
		body.name = "Bodies_" + key
		body.collision_layer = 1
		body.collision_mask = 0
		chunk.add_child(body)
		for sd in bodies[key]["shapes"]:
			var cs := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = sd["size"]
			cs.shape = box
			cs.transform = Transform3D(Basis(Vector3.UP, float(sd["rot_y"])), sd["center"])
			body.add_child(cs)
	# окна: MultiMesh по чанкам и вариантам
	for full_key in world.window_transforms.keys():
		var parts := String(full_key).split("|")
		var ck := parts[0]
		var variant := parts[1]
		var arr: Array = world.window_transforms[full_key]
		if arr.is_empty():
			continue
		var coords := ck.split("_")
		var chunk := world.get_chunk(int(coords[0]), int(coords[1]))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = world.window_units[variant]["mesh"]
		mm.instance_count = arr.size()
		for i in arr.size():
			mm.set_instance_transform(i, arr[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Windows_%s_%s" % [ck, variant]
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 340.0
		mmi.visibility_range_end_margin = 40.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		chunk.add_child(mmi)
	# вывески
	for sr in sign_requests:
		_add_sign_label(sr)


static func is_cleared_zone(x: float, z: float) -> bool:
	# Территории, отведённые под храм, центральную площадь и рынок (там стоят отдельные объекты).
	if x > -38.0 and x < 44.0 and z > 932.0 and z < 1032.0:
		return true
	if x > -246.0 and x < -128.0 and z > 282.0 and z < 336.0:
		return true
	if x > -897.0 and x < -832.0 and z > 430.0 and z < 524.0:
		return true
	return false


static func _local(basis: Basis, center: Vector3, x: float, y: float, z: float) -> Vector3:
	return center + basis * Vector3(x, y, z)


static func _add_roof_quad(mb: MeshBatch, a: Vector3, b: Vector3, c: Vector3, d: Vector3, mat: Material) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-8:
		n = (c - a).cross(d - a)
	if n.y < 0.0:
		n = -n
	mb.add_quad(a, b, c, d, mat, n.normalized() if n.length_squared() > 1e-8 else Vector3.UP)


static func _add_roof_tri(mb: MeshBatch, a: Vector3, b: Vector3, c: Vector3, mat: Material) -> void:
	var n := (b - a).cross(c - a)
	if n.y < 0.0:
		n = -n
	if n.length_squared() < 1e-8:
		n = Vector3.UP
	mb.add_triangle(a, b, c, mat, n.normalized())


static func _front_out_local(front: String) -> Vector3:
	match front:
		"nz": return Vector3(0, 0, -1)
		"pz": return Vector3(0, 0, 1)
		"nx": return Vector3(-1, 0, 0)
		_: return Vector3(1, 0, 0)


static func _generate_building(world: WorldBuilder, mb: MeshBatch, bd: Dictionary, chunk_key: String, sign_requests: Array) -> void:
	var id := int(bd["id"])
	var cx := float(bd["cx"])
	var cz := float(bd["cz"])
	var w := float(bd["w"])
	var d := float(bd["d"])
	var wall_h := float(bd["wall_h"])
	var roof_h := float(bd["roof_h"])
	var fill := float(bd["fill"])
	var rot_y := float(bd["rot_y"])
	var kind: String = bd["kind"]
	var front: String = bd["front"]
	var basis := Basis(Vector3.UP, rot_y)
	var center := Vector3(cx, 0.0, cz)
	var wall_mat: Material = world.facade_mats.get(bd["facade"], world.facade_mats["plaster_cream"])
	var roof_mat: Material = world.roof_mats.get(bd["roof_mat"], world.roof_mats["slate"])
	if String(bd["roof_mat"]) == "metal":
		var v := id % 4
		roof_mat = [world.roof_mats["metal_blue"], world.roof_mats["metal_green"], world.roof_mats["metal_brown"], world.roof_mats["metal_red"]][v]
	var roof_kind: String = bd["roof_kind"]
	var pts: Array = bd["pts"]
	var trim_mat: Material = world.trim_mats["white"]
	if String(bd["facade"]) in ["wood", "brick_red", "brick_light"]:
		trim_mat = world.trim_mats["wood"] if String(bd["facade"]) == "wood" else world.trim_mats["cream"]
	# Кинотеатр в центре парка — красная крыша, как на спутниковой карте
	if id == 93952189:
		roof_mat = world.roof_mats["metal_red"]
	# Кафе «Софора» — тёмное дерево с тёмной крышей, как на фото 18
	if id == 854304519:
		wall_mat = world.facade_mats["wood"]
		roof_mat = world.roof_mats["metal_brown"]
		trim_mat = world.trim_mats["white"]
	# Переопределения по реальным улицам из Google Street View
	var sv_ov: Dictionary = STREETVIEW_OVERRIDES.get(id, {})
	if not sv_ov.is_empty():
		if sv_ov.has("wall_h"):
			wall_h = float(sv_ov["wall_h"])
		if sv_ov.has("roof_h"):
			roof_h = float(sv_ov["roof_h"])
		if sv_ov.has("facade"):
			wall_mat = world.facade_mats.get(String(sv_ov["facade"]), wall_mat)
		if sv_ov.has("roof_mat"):
			roof_mat = world.roof_mats.get(String(sv_ov["roof_mat"]), roof_mat)
		if sv_ov.has("roof_kind"):
			roof_kind = String(sv_ov["roof_kind"])
		if sv_ov.has("trim"):
			trim_mat = world.trim_mats.get(String(sv_ov["trim"]), trim_mat)
	# --- стены по реальному контуру ---
	for i in pts.size():
		var p1: Array = pts[i]
		var p2: Array = pts[(i + 1) % pts.size()]
		var x1 := float(p1[0])
		var z1 := float(p1[1])
		var x2 := float(p2[0])
		var z2 := float(p2[1])
		var dx := x2 - x1
		var dz := z2 - z1
		if absf(dx) + absf(dz) < 0.01:
			continue
		var n2 := Vector2(dz, -dx).normalized()
		var mid := Vector2((x1 + x2) * 0.5, (z1 + z2) * 0.5)
		if n2.dot(Vector2(cx, cz) - mid) < 0.0:
			n2 = -n2
		var a := Vector3(x1, -0.02, z1)
		var b := Vector3(x2, -0.02, z2)
		var c := Vector3(x2, wall_h, z2)
		var dd := Vector3(x1, wall_h, z1)
		mb.add_quad(a, b, c, dd, wall_mat, Vector3(n2.x, 0.0, n2.y))
	# --- цоколь и угловые пилястры для аккуратных прямоугольных домов ---
	if fill >= 0.80 and not bd["small"]:
		var base_mat: Material = world.extra_mats["concrete"]
		# 4 полосы цоколя по периметру OBB
		mb.add_box_basis(center + basis * Vector3(0, 0.19, -d * 0.5 - 0.03), Vector3(w + 0.16, 0.38, 0.10), basis, base_mat)
		mb.add_box_basis(center + basis * Vector3(0, 0.19, d * 0.5 + 0.03), Vector3(w + 0.16, 0.38, 0.10), basis, base_mat)
		mb.add_box_basis(center + basis * Vector3(-w * 0.5 - 0.03, 0.19, 0), Vector3(0.10, 0.38, d + 0.16), basis, base_mat)
		mb.add_box_basis(center + basis * Vector3(w * 0.5 + 0.03, 0.19, 0), Vector3(0.10, 0.38, d + 0.16), basis, base_mat)
		# угловые пилястры (не для всех деревянных)
		if kind != "outbuilding" and (kind != "house" or id % 3 == 0):
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					mb.add_box_basis(center + basis * Vector3(sx * (w * 0.5 - 0.06), wall_h * 0.5 + 0.15, sz * (d * 0.5 - 0.06)),
						Vector3(0.22, wall_h - 0.1, 0.22), basis, trim_mat)
	# --- дверь, окна, вывеска ---
	var door_off := _add_door(world, mb, bd, basis, center)
	_plan_windows(world, bd, basis, center, chunk_key, door_off)
	if not sv_ov.is_empty():
		if bool(sv_ov.get("blue_band", false)):
			var blue_band_mat: Material = MatLib.flat_material(Color(0.12, 0.36, 0.72), 0.52)
			var band_y := minf(3.35, wall_h * 0.52)
			mb.add_box_basis(center + basis * Vector3(0, band_y, -d * 0.5 - 0.08), Vector3(w + 0.24, 0.34, 0.22), basis, blue_band_mat)
			mb.add_box_basis(center + basis * Vector3(0, band_y, d * 0.5 + 0.08), Vector3(w + 0.24, 0.34, 0.22), basis, blue_band_mat)
			mb.add_box_basis(center + basis * Vector3(-w * 0.5 - 0.08, band_y, 0), Vector3(0.22, 0.34, d + 0.24), basis, blue_band_mat)
			mb.add_box_basis(center + basis * Vector3(w * 0.5 + 0.08, band_y, 0), Vector3(0.22, 0.34, d + 0.24), basis, blue_band_mat)
		if bool(sv_ov.get("blue_balcony", false)):
			var bal_mat: Material = MatLib.flat_material(Color(0.16, 0.42, 0.74), 0.55)
			for bi in [-1.0, 0.0, 1.0]:
				var bx := float(bi) * minf(w * 0.28, 7.5)
				mb.add_box_basis(center + basis * Vector3(bx, 3.85, -d * 0.5 - 0.55), Vector3(3.0, 1.05, 1.1), basis, bal_mat)
		if sv_ov.has("sign"):
			var sbg := Color(0.10, 0.44, 0.22) if String(sv_ov.get("sign_bg", "")) == "green" else Color(0.82, 0.36, 0.12)
			var out_s := _front_out_local(front)
			var sign_pos := center + basis * (out_s * ((d * 0.5 if front in ["nz", "pz"] else w * 0.5) + 0.16) + Vector3(0, minf(wall_h - 0.45, 3.15), 0))
			mb.add_box_basis(sign_pos, Vector3(3.2, 0.85, 0.12), basis * Basis(Vector3.UP, 0.0 if front in ["nz", "pz"] else PI * 0.5), MatLib.flat_material(sbg, 0.5))
			var coords_s := String(chunk_key).split("_")
			sign_requests.append({
				"parent": world.get_chunk(int(coords_s[0]), int(coords_s[1])),
				"pos": sign_pos + basis * (out_s * 0.10),
				"rot_y": rot_y + (PI if front == "nz" else (0.0 if front == "pz" else (PI * 0.5 if front == "px" else -PI * 0.5))),
				"text": String(sv_ov["sign"]), "font_size": 76, "pixel_size": 0.0042, "color": Color(1.0, 0.98, 0.90),
			})
	if kind in ["public", "retail", "school", "hospital", "apartments"]:
		_maybe_add_sign(world, mb, bd, basis, center, chunk_key, sign_requests)
	# --- крыша ---
	if roof_kind == "flat" or fill < 0.80 or bd["small"] or kind == "outbuilding":
		if fill >= 0.82 and not bd["small"] and not (roof_kind == "flat" and fill < 0.82):
			# плита и парапет по OBB
			mb.add_box_basis(center + basis * Vector3(0, wall_h + 0.12, 0), Vector3(w + 0.42, 0.28, d + 0.42), basis, roof_mat)
			var par: Material = world.extra_mats["concrete_dark"] if String(bd["roof_mat"]) == "flat" else roof_mat
			for sz in [-1.0, 1.0]:
				mb.add_box_basis(center + basis * Vector3(0, wall_h + 0.42, sz * (d * 0.5 + 0.08)), Vector3(w + 0.44, 0.42, 0.24), basis, par)
			for sx in [-1.0, 1.0]:
				mb.add_box_basis(center + basis * Vector3(sx * (w * 0.5 + 0.08), wall_h + 0.42, 0), Vector3(0.24, 0.42, d + 0.44), basis, par)
		else:
			# плоская кровля по точному контуру
			var rev: Array = []
			for p in pts:
				rev.append([p[0], p[1]])
			WorldGround.add_polygon_flat(mb, rev, wall_h + 0.02, roof_mat)
			for i in pts.size():
				var p1: Array = pts[i]
				var p2: Array = pts[(i + 1) % pts.size()]
				mb.add_beam(Vector3(p1[0], wall_h + 0.08, p1[1]), Vector3(p2[0], wall_h + 0.08, p2[1]), 0.18, 0.28, trim_mat)
		# вентиляция / надстройки на плоской крыше
		if kind in ["public", "retail", "school", "hospital", "apartments"] and fill >= 0.82:
			for k in 2:
				var vx := (float((id + k * 5) % 9) / 9.0 - 0.4) * w * 0.55
				var vz := (float((id * 3 + k * 7) % 9) / 9.0 - 0.4) * d * 0.5
				mb.add_box_basis(center + basis * Vector3(vx, wall_h + 0.72, vz), Vector3(0.85, 0.85, 0.85), basis, world.extra_mats["metal_gray"])
				mb.add_box_basis(center + basis * Vector3(vx, wall_h + 1.18, vz), Vector3(1.05, 0.10, 1.05), basis, world.extra_mats["metal_dark"])
		return
	# скатные крыши
	var mat_ridge: Material = world.extra_mats["metal_dark"] if String(bd["roof_mat"]) != "tile" else world.extra_mats["concrete_dark"]
	var ov := 0.40
	var hw := w * 0.5 + ov
	var hd := d * 0.5 + ov
	var eave_y := wall_h
	var ridge_y := wall_h + roof_h
	if roof_kind == "gable":
		_add_roof_quad(mb, _local(basis, center, -hw, eave_y, -hd), _local(basis, center, hw, eave_y, -hd),
			_local(basis, center, hw, ridge_y, 0.0), _local(basis, center, -hw, ridge_y, 0.0), roof_mat)
		_add_roof_quad(mb, _local(basis, center, -hw, eave_y, hd), _local(basis, center, hw, eave_y, hd),
			_local(basis, center, hw, ridge_y, 0.0), _local(basis, center, -hw, ridge_y, 0.0), roof_mat)
		# фронтоны
		for sx in [-1.0, 1.0]:
			var a := _local(basis, center, sx * w * 0.5, wall_h, -d * 0.5)
			var b := _local(basis, center, sx * w * 0.5, wall_h, d * 0.5)
			var c := _local(basis, center, sx * w * 0.5, ridge_y, 0.0)
			mb.add_triangle(a, b, c, wall_mat, (basis * Vector3(sx, 0, 0)).normalized())
		# карнизные доски и конёк
		for sz in [-1.0, 1.0]:
			mb.add_beam(_local(basis, center, -hw, eave_y - 0.05, sz * hd), _local(basis, center, hw, eave_y - 0.05, sz * hd), 0.14, 0.22, mat_ridge)
		mb.add_beam(_local(basis, center, -hw - 0.05, ridge_y + 0.04, 0.0), _local(basis, center, hw + 0.05, ridge_y + 0.04, 0.0), 0.24, 0.12, mat_ridge)
		# слуховое окно / дымоход
		_add_chimney(world, mb, basis, center, id, w, d, wall_h, roof_h, roof_kind)
	elif roof_kind == "hip":
		var ridge_x := maxf(0.0, (w - d) * 0.42)
		_add_roof_quad(mb, _local(basis, center, -hw, eave_y, -hd), _local(basis, center, hw, eave_y, -hd),
			_local(basis, center, ridge_x, ridge_y, 0.0), _local(basis, center, -ridge_x, ridge_y, 0.0), roof_mat)
		_add_roof_quad(mb, _local(basis, center, -hw, eave_y, hd), _local(basis, center, hw, eave_y, hd),
			_local(basis, center, ridge_x, ridge_y, 0.0), _local(basis, center, -ridge_x, ridge_y, 0.0), roof_mat)
		if ridge_x > 0.15:
			_add_roof_quad(mb, _local(basis, center, hw, eave_y, -hd), _local(basis, center, hw, eave_y, hd),
				_local(basis, center, ridge_x, ridge_y, 0.0), _local(basis, center, ridge_x, ridge_y, 0.0), roof_mat)
			_add_roof_quad(mb, _local(basis, center, -hw, eave_y, hd), _local(basis, center, -hw, eave_y, -hd),
				_local(basis, center, -ridge_x, ridge_y, 0.0), _local(basis, center, -ridge_x, ridge_y, 0.0), roof_mat)
			mb.add_beam(_local(basis, center, -ridge_x - 0.08, ridge_y + 0.04, 0.0), _local(basis, center, ridge_x + 0.08, ridge_y + 0.04, 0.0), 0.24, 0.12, mat_ridge)
		else:
			_add_roof_tri(mb, _local(basis, center, hw, eave_y, -hd), _local(basis, center, hw, eave_y, hd), _local(basis, center, 0.0, ridge_y, 0.0), roof_mat)
			_add_roof_tri(mb, _local(basis, center, -hw, eave_y, hd), _local(basis, center, -hw, eave_y, -hd), _local(basis, center, 0.0, ridge_y, 0.0), roof_mat)
		for sz in [-1.0, 1.0]:
			for sx in [-1.0, 1.0]:
				mb.add_beam(_local(basis, center, sx * hw, eave_y - 0.05, sz * hd), _local(basis, center, sx * hw, eave_y - 0.05, sz * hd), 0.14, 0.22, mat_ridge)
		_add_chimney(world, mb, basis, center, id, w, d, wall_h, roof_h, roof_kind)
	else:
		# односкатная
		var high_y := wall_h + roof_h
		_add_roof_quad(mb, _local(basis, center, -hw, eave_y + 0.03, -hd), _local(basis, center, hw, eave_y + 0.03, -hd),
			_local(basis, center, hw, high_y, hd), _local(basis, center, -hw, high_y, hd), roof_mat)
		# треугольные вставки фронтонов и задней стены
		for sx in [-1.0, 1.0]:
			var a := _local(basis, center, sx * w * 0.5, wall_h, -d * 0.5)
			var b := _local(basis, center, sx * w * 0.5, wall_h, d * 0.5)
			var c := _local(basis, center, sx * w * 0.5, high_y, d * 0.5)
			mb.add_triangle(a, b, c, wall_mat, (basis * Vector3(sx, 0, 0)).normalized())
		var ba := _local(basis, center, -w * 0.5, wall_h, d * 0.5)
		var bb := _local(basis, center, w * 0.5, wall_h, d * 0.5)
		var bc := _local(basis, center, w * 0.5, high_y, d * 0.5)
		var bd2 := _local(basis, center, -w * 0.5, high_y, d * 0.5)
		mb.add_quad(ba, bb, bc, bd2, wall_mat, (basis * Vector3(0, 0, 1)).normalized())
		mb.add_beam(_local(basis, center, -hw, high_y - 0.02, hd), _local(basis, center, hw, high_y - 0.02, hd), 0.14, 0.22, mat_ridge)
	# спутниковая тарелка на части домов
	if kind == "house" and id % 5 == 0:
		var dish_pos := _local(basis, center, w * 0.30, wall_h + 0.48, -d * 0.5 - 0.14)
		mb.add_box_basis(dish_pos, Vector3(0.62, 0.58, 0.05), basis * Basis(Vector3.RIGHT, -0.35) * Basis(Vector3.UP, 0.45), MatLib.flat_material(Color(0.78, 0.78, 0.76), 0.55, 0.2))
		mb.add_box_basis(_local(basis, center, w * 0.30, wall_h + 0.18, -d * 0.5 - 0.08), Vector3(0.06, 0.55, 0.08), basis, world.extra_mats["metal_dark"])
	# водосточные трубы по углам для общественных зданий и части домов
	if kind != "house" or id % 4 == 0:
		for sx in [-1.0, 1.0]:
			var px: float = sx * (w * 0.5 + 0.10)
			var pz := -d * 0.5 - 0.10
			mb.add_box_basis(_local(basis, center, px, wall_h * 0.5, pz), Vector3(0.09, wall_h, 0.09), basis, world.extra_mats["metal_dark"])


static func _add_chimney(world: WorldBuilder, mb: MeshBatch, basis: Basis, center: Vector3, id: int, w: float, d: float, wall_h: float, roof_h: float, roof_kind: String) -> void:
	if roof_kind == "hip" and w <= d * 1.08:
		return
	var cxm := (float((id % 5) - 2) * 0.14) * w
	var cz := d * 0.12
	var top := wall_h + roof_h + 0.75
	var brick: Material = world.facade_mats["brick_light"] if id % 3 else world.facade_mats["brick_red"]
	mb.add_box_basis(_local(basis, center, cxm, top - 0.62, cz), Vector3(0.56, 1.55, 0.56), basis, brick)
	mb.add_box_basis(_local(basis, center, cxm, top + 0.16, cz), Vector3(0.68, 0.13, 0.68), basis, world.extra_mats["concrete_dark"])


static func _add_door(world: WorldBuilder, mb: MeshBatch, bd: Dictionary, basis: Basis, center: Vector3) -> float:
	var w := float(bd["w"])
	var d := float(bd["d"])
	var wall_h := float(bd["wall_h"])
	var kind: String = bd["kind"]
	var front: String = bd["front"]
	var out_l := _front_out_local(front)
	var is_public := kind in ["public", "retail", "school", "hospital", "apartments"]
	var door_w := 1.45 if is_public else 0.98
	var door_h := 2.18 if is_public else 2.02
	var off := 0.0
	var door_mat: Material = world.trim_mats["brown"] if not is_public else world.extra_mats["metal_dark"]
	var frame_mat: Material = world.trim_mats["white"] if is_public else world.trim_mats["wood"]
	var local_center := Vector3.ZERO
	var size_local := Vector3.ZERO
	if front in ["nz", "pz"]:
		var zz := (-d * 0.5 - 0.04) if front == "nz" else (d * 0.5 + 0.04)
		local_center = Vector3(off, 1.0 + 0.02, zz)
		size_local = Vector3(door_w, door_h, 0.10)
		# коробка
		for sx in [-1.0, 1.0]:
			mb.add_box_basis(center + basis * Vector3(off + sx * (door_w * 0.5 + 0.07), door_h * 0.5 + 0.04, zz + (out_l.z * 0.02)), Vector3(0.11, door_h + 0.14, 0.14), basis, frame_mat)
		mb.add_box_basis(center + basis * Vector3(off, door_h + 0.09, zz + (out_l.z * 0.02)), Vector3(door_w + 0.26, 0.12, 0.14), basis, frame_mat)
		# крыльцо
		var porch_z := zz + out_l.z * 0.42
		mb.add_box_basis(center + basis * Vector3(off, 0.08, porch_z), Vector3(door_w + 0.65, 0.16, 0.85), basis, world.extra_mats["concrete"])
	else:
		var xx := (-w * 0.5 - 0.04) if front == "nx" else (w * 0.5 + 0.04)
		local_center = Vector3(xx, 1.02, off)
		size_local = Vector3(0.10, door_h, door_w)
		for sz in [-1.0, 1.0]:
			mb.add_box_basis(center + basis * Vector3(xx + out_l.x * 0.02, door_h * 0.5 + 0.04, off + sz * (door_w * 0.5 + 0.07)), Vector3(0.14, door_h + 0.14, 0.11), basis, frame_mat)
		mb.add_box_basis(center + basis * Vector3(xx + out_l.x * 0.02, door_h + 0.09, off), Vector3(0.14, 0.12, door_w + 0.26), basis, frame_mat)
		var porch_x := xx + out_l.x * 0.42
		mb.add_box_basis(center + basis * Vector3(porch_x, 0.08, off), Vector3(0.85, 0.16, door_w + 0.65), basis, world.extra_mats["concrete"])
	mb.add_box_basis(center + basis * local_center, size_local, basis, door_mat)
	# филёнка двери и ручка
	var handle_off := door_w * 0.30
	if front in ["nz", "pz"]:
		mb.add_box_basis(center + basis * Vector3(off + handle_off, 1.02, local_center.z + out_l.z * 0.065), Vector3(0.055, 0.055, 0.05), basis, MatLib.flat_material(Color(0.72, 0.58, 0.24), 0.35, 0.8))
		if is_public:
			mb.add_box_basis(center + basis * Vector3(off, 1.02, local_center.z), Vector3(0.035, door_h, 0.12), basis, frame_mat)
	else:
		mb.add_box_basis(center + basis * Vector3(local_center.x + out_l.x * 0.065, 1.02, off + handle_off), Vector3(0.05, 0.055, 0.055), basis, MatLib.flat_material(Color(0.72, 0.58, 0.24), 0.35, 0.8))
		if is_public:
			mb.add_box_basis(center + basis * Vector3(local_center.x, 1.02, off), Vector3(0.12, door_h, 0.035), basis, frame_mat)
	# козырёк над общественным входом
	if is_public and wall_h > 3.4 and front in ["nz", "pz"]:
		var czp := (out_l.z) * (d * 0.5 + 0.75)
		mb.add_box_basis(center + basis * Vector3(off, 2.75, czp), Vector3(door_w + 1.4, 0.12, 1.5), basis, world.extra_mats["metal_dark"])
	return off


static func _maybe_add_sign(world: WorldBuilder, mb: MeshBatch, bd: Dictionary, basis: Basis, center: Vector3, chunk_key: String, sign_requests: Array) -> void:
	var name: String = bd["name"]
	if name == "" or world.ENTERABLES.has(int(bd["id"])):
		return
	var label := ""
	for entry in SIGN_NAMES:
		if name.find(entry[0]) >= 0:
			label = entry[1]
			break
	if label == "":
		return
	var front: String = bd["front"]
	var w := float(bd["w"])
	var d := float(bd["d"])
	var wall_h := float(bd["wall_h"])
	var out_l := _front_out_local(front)
	var by := maxf(3.05, minf(wall_h - 0.75, 3.75))
	if by + 0.6 > wall_h:
		return
	var side_len := w if front in ["nz", "pz"] else d
	var bw := clampf(float(label.length()) * 0.46, 2.6, minf(11.0, side_len - 1.4))
	if side_len < 4.0:
		return
	var dark := MatLib.flat_material(Color(0.09, 0.14, 0.21), 0.55)
	var accent := MatLib.flat_material(Color(0.68, 0.18, 0.16), 0.55)
	if label.find("АПТЕК") >= 0:
		dark = MatLib.flat_material(Color(0.10, 0.34, 0.22), 0.55)
	elif label.find("ПОЧТА") >= 0:
		dark = MatLib.flat_material(Color(0.14, 0.24, 0.46), 0.55)
	elif label.find("КИНО") >= 0:
		accent = MatLib.flat_material(Color(0.45, 0.14, 0.32), 0.55)
	var local_center: Vector3
	var board_size: Vector3
	var border_size: Vector3
	if front in ["nz", "pz"]:
		var zz := (-d * 0.5 - 0.11) if front == "nz" else (d * 0.5 + 0.11)
		local_center = Vector3(0.0, by, zz)
		board_size = Vector3(bw, 0.78, 0.10)
		border_size = Vector3(bw + 0.16, 0.93, 0.08)
	else:
		var xx := (-w * 0.5 - 0.11) if front == "nx" else (w * 0.5 + 0.11)
		local_center = Vector3(xx, by, 0.0)
		board_size = Vector3(0.10, 0.78, bw)
		border_size = Vector3(0.08, 0.93, bw + 0.16)
	var outward := (basis * out_l).normalized()
	mb.add_box_basis(center + basis * (local_center - out_l * 0.03), border_size, basis, accent)
	mb.add_box_basis(center + basis * local_center, board_size, basis, dark)
	var lp := center + basis * local_center + outward * 0.068
	sign_requests.append({
		"text": label, "pos": lp, "rot_y": atan2(outward.x, outward.z),
		"font_size": 96, "pixel_size": clampf(bw / maxf(1.0, float(label.length())) * 0.16, 0.0034, 0.0058),
		"parent": world.get_chunk_at(float(bd["cx"]), float(bd["cz"])),
		"color": Color(0.99, 0.94, 0.82),
	})


static func _plan_windows(world: WorldBuilder, bd: Dictionary, basis: Basis, center: Vector3, chunk_key: String, door_off: float) -> void:
	if bool(bd["small"]) or String(bd["kind"]) in ["outbuilding", "garage"]:
		return
	if float(bd["fill"]) < 0.80:
		return
	var id := int(bd["id"])
	var w := float(bd["w"])
	var d := float(bd["d"])
	var wall_h := float(bd["wall_h"])
	var levels := int(bd["levels"])
	var kind: String = bd["kind"]
	var facade: String = bd["facade"]
	var wood_frame := facade == "wood" or (kind == "house" and id % 3 == 0)
	var curtain := (id % 100) < 38
	var variant := ("wood" if wood_frame else "white") + ("_curtain" if curtain else "_glass")
	var key := chunk_key + "|" + variant
	if not world.window_transforms.has(key):
		world.window_transforms[key] = []
	var arr: Array = world.window_transforms[key]
	var spacing := 2.7 if kind == "house" else 3.15
	var margin := 0.95 if kind == "house" else 1.2
	var sides := [["nz", w], ["pz", w], ["nx", d], ["px", d]]
	var front: String = bd["front"]
	for row in levels:
		var wy := 1.62 + float(row) * 3.05
		if wy + 0.85 > wall_h:
			continue
		for sd in sides:
			var side_name: String = sd[0]
			var side_len: float = float(sd[1])
			if kind == "outbuilding":
				continue
			var usable := side_len - 2.0 * margin
			var n := 1
			if usable >= spacing:
				n = int(usable / spacing) + 1
			elif side_len < 3.3:
				continue
			if kind == "house" and side_len < 5.2:
				n = mini(n, 1)
			for k in n:
				var t := 0.0
				if n > 1:
					t = -usable * 0.5 + usable * float(k) / float(n - 1)
				if side_name == front and absf(t - door_off) < 1.08:
					continue
				if side_name == front and row == 0 and kind != "house" and absf(t) < spacing * 0.9 and n > 1:
					# окна по бокам от входа не ставим вплотную к двери
					if absf(t) < 1.2:
						continue
				var pos_w: Vector3
				var out_l: Vector3
				match side_name:
					"nz":
						pos_w = center + basis * Vector3(t, wy, -d * 0.5)
						out_l = Vector3(0, 0, -1)
					"pz":
						pos_w = center + basis * Vector3(t, wy, d * 0.5)
						out_l = Vector3(0, 0, 1)
					"nx":
						pos_w = center + basis * Vector3(-w * 0.5, wy, t)
						out_l = Vector3(-1, 0, 0)
					_:
						pos_w = center + basis * Vector3(w * 0.5, wy, t)
						out_l = Vector3(1, 0, 0)
				var outward := (basis * out_l).normalized()
				var x_axis := Vector3.UP.cross(outward).normalized()
				var xf := Transform3D(Basis(x_axis, Vector3.UP, outward), pos_w + outward * 0.03)
				arr.append(xf)
				if kind == "house":
					world.window_meta.append({"xf": xf, "facade": facade, "id": id, "chunk": chunk_key})


static func _window_mesh(world: WorldBuilder, variant: String, frame_mat: Material, curtain: bool) -> ArrayMesh:
	if world.window_units[variant]["mesh"] != null:
		return world.window_units[variant]["mesh"]
	var mb := MeshBatch.new()
	# рама
	var fz := 0.055
	mb.add_box(Vector3(0.0, 0.70, fz), Vector3(1.18, 0.085, 0.075), frame_mat)
	mb.add_box(Vector3(0.0, -0.70, fz), Vector3(1.18, 0.085, 0.075), frame_mat)
	mb.add_box(Vector3(-0.56, 0.0, fz), Vector3(0.08, 1.46, 0.075), frame_mat)
	mb.add_box(Vector3(0.56, 0.0, fz), Vector3(0.08, 1.46, 0.075), frame_mat)
	mb.add_box(Vector3(0.0, 0.0, 0.04), Vector3(0.035, 1.34, 0.04), frame_mat)
	mb.add_box(Vector3(0.0, -0.76, 0.07), Vector3(1.28, 0.075, 0.18), frame_mat)
	# стекло
	mb.add_quad(Vector3(-0.52, -0.66, 0.022), Vector3(0.52, -0.66, 0.022), Vector3(0.52, 0.66, 0.022), Vector3(-0.52, 0.66, 0.022),
		MatLib.glass_material(), Vector3(0, 0, 1))
	if curtain:
		var cmat: Material = MatLib.flat_material(Color(0.80, 0.75, 0.63), 0.95)
		mb.add_box(Vector3(-0.39, 0.01, 0.038), Vector3(0.23, 1.28, 0.015), cmat)
		mb.add_box(Vector3(0.39, 0.01, 0.038), Vector3(0.23, 1.28, 0.015), cmat)
		mb.add_box(Vector3(0.0, 0.58, 0.040), Vector3(1.02, 0.15, 0.016), cmat)
	var mesh := mb.commit_mesh()
	world.window_units[variant]["mesh"] = mesh
	return mesh


static func _init_window_units(world: WorldBuilder) -> void:
	for variant in world.window_units.keys():
		var info: Dictionary = world.window_units[variant]
		_window_mesh(world, variant, info["frame"], bool(info["curtain"]))


static func _add_sign_label(sr: Dictionary) -> void:
	var label := Label3D.new()
	label.name = "Sign_" + String(sr["text"]).substr(0, 16)
	label.text = sr["text"]
	label.font_size = int(sr.get("font_size", 96))
	label.pixel_size = float(sr.get("pixel_size", 0.0055))
	label.outline_size = 12
	label.modulate = sr.get("color", Color(0.98, 0.93, 0.80))
	label.outline_modulate = Color(0.05, 0.05, 0.06, 0.9)
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.shaded = false
	label.double_sided = true
	label.no_depth_test = false
	label.position = sr["pos"]
	label.rotation.y = float(sr["rot_y"])
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sr["parent"].add_child(label)
