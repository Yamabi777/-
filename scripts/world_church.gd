class_name WorldChurch
extends RefCounted
## Храм Рождества Пресвятой Богородицы в южной части карты: кирпичный однокупольный храм с колокольней.


static func _window_static(mb: MeshBatch, pos: Vector3, outward: Vector3, width: float, height: float, trim: Material, glass: Material, arched: bool = true, crossbars: bool = true) -> void:
	var o := outward.normalized()
	var x_axis := Vector3.UP.cross(o).normalized()
	var b := Basis(x_axis, Vector3.UP, o)
	var c := pos + o * 0.035
	# тёмное стекло
	mb.add_box_basis(c, Vector3(width, height, 0.045), b, glass)
	# белая рама
	mb.add_box_basis(c + b * Vector3(0, height * 0.5 + 0.09, 0.035), Vector3(width + 0.34, 0.18, 0.17), b, trim)
	mb.add_box_basis(c + b * Vector3(0, -height * 0.5 - 0.10, 0.055), Vector3(width + 0.42, 0.18, 0.22), b, trim)
	for sx in [-1.0, 1.0]:
		mb.add_box_basis(c + b * Vector3(sx * (width * 0.5 + 0.10), 0.0, 0.035), Vector3(0.20, height + 0.20, 0.17), b, trim)
	if crossbars:
		mb.add_box_basis(c + b * Vector3(0.0, 0.0, 0.035), Vector3(0.075, height, 0.08), b, trim)
		mb.add_box_basis(c + b * Vector3(0.0, height * 0.16, 0.035), Vector3(width, 0.075, 0.08), b, trim)
	if arched:
		# имитация арочного завершения: две наклонные перемычки и замковый камень
		for sx in [-1.0, 1.0]:
			var ab := b * Basis(Vector3.BACK, sx * 0.58)
			mb.add_box_basis(c + b * Vector3(sx * width * 0.25, height * 0.5 + 0.23, 0.045), Vector3(width * 0.64, 0.17, 0.18), ab, trim)
		mb.add_box_basis(c + b * Vector3(0.0, height * 0.5 + 0.47, 0.045), Vector3(0.28, 0.30, 0.20), b, trim)


static func build(world: WorldBuilder) -> void:
	# Координаты POI храма
	var px := 2.72
	var pz := 971.78
	for p in world.data["pois"]:
		if String(p["tags"].get("amenity", "")) == "place_of_worship":
			px = float(p["x"])
			pz = float(p["z"])
			break
	var ox := px
	var oz := 982.2  # центр основного объёма
	var root := Node3D.new()
	root.name = "Church"
	var chunk := world.get_chunk_at(ox, oz)
	chunk.add_child(root)
	var mb := MeshBatch.new()
	var brick: Material = world.facade_mats["brick_light"]  # реальный светлый силикатный кирпич (Street View)
	var brick_dark: Material = world.facade_mats["brick_red"]  # красные кирпичные пилястры и пояса
	var trim: Material = world.trim_mats["white"]
	var roof_mat: Material = MatLib.world_material("corrugated", Color(0.28, 0.34, 0.38), 0.55, 0.82, 0.35)
	var silver_dome: Material = MatLib.flat_material(Color(0.76, 0.78, 0.81), 0.24, 0.86)
	var gold: Material = MatLib.flat_material(Color(0.88, 0.66, 0.20), 0.22, 0.88)
	var gold_dark: Material = MatLib.flat_material(Color(0.50, 0.36, 0.10), 0.36, 0.8)
	var blue_orb: Material = MatLib.flat_material(Color(0.14, 0.38, 0.76), 0.28, 0.4)
	var glass: Material = MatLib.glass_material()
	var wood: Material = world.trim_mats["brown"]
	var stone: Material = world.extra_mats["concrete"]
	var stone_dark: Material = world.extra_mats["concrete_dark"]
	var iron_black: Material = world.extra_mats["metal_dark"]
	# ---------------- Церковный двор ----------------
	WorldGround.add_polygon_flat(mb, [[-32.0, 940.0], [37.0, 940.0], [37.0, 1024.0], [-32.0, 1024.0]], 0.046, world.extra_mats["paving"])
	WorldGround.add_polygon_flat(mb, [[ox - 3.8, 933.0], [ox + 3.8, 933.0], [ox + 3.8, 968.0], [ox - 3.8, 968.0]], 0.052, world.extra_mats["paving_red"])
	WorldGround.add_polygon_flat(mb, _circle_pts(ox, oz - 16.5, 8.0, 28), 0.055, world.extra_mats["paving"])
	# ограда: краснокирпичные столбы с тёмно-серыми крышками и чёрные кованые решётки (по Google Street View)
	_stone_fence(world, mb, Vector2(-32.0, 1024.0), Vector2(37.0, 1024.0), brick_dark, stone_dark, iron_black)
	_stone_fence(world, mb, Vector2(-32.0, 940.0), Vector2(ox - 4.6, 940.0), brick_dark, stone_dark, iron_black)
	_stone_fence(world, mb, Vector2(ox + 4.6, 940.0), Vector2(37.0, 940.0), brick_dark, stone_dark, iron_black)
	_stone_fence(world, mb, Vector2(-32.0, 940.0), Vector2(-32.0, 1024.0), brick_dark, stone_dark, iron_black)
	_stone_fence(world, mb, Vector2(37.0, 940.0), Vector2(37.0, 1024.0), brick_dark, stone_dark, iron_black)
	# яркие клумбы перед оградой (бархатцы, астры — как на фото с ул. Красной)
	var flower_orange: Material = MatLib.flat_material(Color(0.92, 0.46, 0.14), 0.9)
	var flower_gold: Material = MatLib.flat_material(Color(0.96, 0.78, 0.18), 0.9)
	var flower_purple: Material = MatLib.flat_material(Color(0.62, 0.30, 0.72), 0.9)
	var bush_mat: Material = MatLib.flat_material(Color(0.20, 0.44, 0.18), 0.95)
	for side_x in [-1.0, 1.0]:
		for i in 5:
			var fx := ox + float(side_x) * (7.0 + float(i) * 4.4)
			var fz := 938.7
			mb.add_box(Vector3(fx, 0.22, fz), Vector3(3.2, 0.44, 1.1), bush_mat)
			mb.add_box(Vector3(fx - 0.85, 0.48, fz), Vector3(0.75, 0.24, 0.65), flower_orange)
			mb.add_box(Vector3(fx, 0.50, fz), Vector3(0.78, 0.26, 0.65), flower_gold)
			mb.add_box(Vector3(fx + 0.85, 0.48, fz), Vector3(0.72, 0.24, 0.65), flower_purple)
	# Святые ворота (север): краснокирпичная арка с синей сферой и золотым крестом
	for sx in [-1.0, 1.0]:
		mb.add_box(Vector3(ox + sx * 4.7, 1.55, 940.0), Vector3(0.90, 3.1, 0.90), brick_dark)
		mb.add_box(Vector3(ox + sx * 4.7, 3.18, 940.0), Vector3(1.12, 0.18, 1.12), stone_dark)
		mb.add_box(Vector3(ox + sx * 4.7, 3.42, 940.0), Vector3(0.56, 0.34, 0.56), gold)
	mb.add_box(Vector3(ox, 3.05, 940.0), Vector3(11.0, 0.44, 0.66), brick_dark)
	mb.add_box(Vector3(ox, 3.42, 940.0), Vector3(11.6, 0.26, 1.12), roof_mat)
	# синяя сфера под крестом на воротах (над вывеской — как на Street View)
	mb.add_sphere_low(Vector3(ox, 4.95, 940.0), Vector3(0.56, 0.56, 0.56), 8, 12, blue_orb)
	# крест на воротах
	mb.add_beam(Vector3(ox, 5.20, 940.0), Vector3(ox, 6.55, 940.0), 0.095, 0.095, gold)
	mb.add_beam(Vector3(ox - 0.34, 6.12, 940.0), Vector3(ox + 0.34, 6.12, 940.0), 0.08, 0.08, gold)
	mb.add_beam(Vector3(ox - 0.24, 5.72, 940.0), Vector3(ox + 0.22, 5.64, 940.0), 0.07, 0.07, gold)
	# одноэтажный приходской домик (оранжевые стены, ярко-синяя крыша — видно на Street View)
	var parish_wall: Material = MatLib.world_material("plaster", Color(0.88, 0.48, 0.24), 0.25, 0.92)
	var parish_roof: Material = MatLib.world_material("corrugated", Color(0.16, 0.44, 0.80), 0.45, 0.82, 0.28)
	var px_h := ox - 18.5
	var pz_h := 964.0
	mb.add_box(Vector3(px_h, 1.75, pz_h), Vector3(9.2, 3.5, 6.6), parish_wall)
	mb.add_box(Vector3(px_h, 0.25, pz_h), Vector3(9.4, 0.5, 6.8), stone_dark)
	WorldBuildings._add_roof_quad(mb, Vector3(px_h - 4.9, 3.5, pz_h - 3.6), Vector3(px_h - 4.9, 3.5, pz_h + 3.6), Vector3(px_h, 5.2, pz_h + 2.4), Vector3(px_h, 5.2, pz_h - 2.4), parish_roof)
	WorldBuildings._add_roof_quad(mb, Vector3(px_h + 4.9, 3.5, pz_h - 3.6), Vector3(px_h, 5.2, pz_h - 2.4), Vector3(px_h, 5.2, pz_h + 2.4), Vector3(px_h + 4.9, 3.5, pz_h + 3.6), parish_roof)
	WorldBuildings._add_roof_tri(mb, Vector3(px_h - 4.9, 3.5, pz_h - 3.6), Vector3(px_h, 5.2, pz_h - 2.4), Vector3(px_h + 4.9, 3.5, pz_h - 3.6), parish_roof)
	WorldBuildings._add_roof_tri(mb, Vector3(px_h - 4.9, 3.5, pz_h + 3.6), Vector3(px_h + 4.9, 3.5, pz_h + 3.6), Vector3(px_h, 5.2, pz_h + 2.4), parish_roof)
	_window_static(mb, Vector3(px_h + 4.62, 1.9, pz_h - 1.5), Vector3(1, 0, 0), 1.1, 1.35, trim, glass, false, true)
	_window_static(mb, Vector3(px_h + 4.62, 1.9, pz_h + 1.5), Vector3(1, 0, 0), 1.1, 1.35, trim, glass, false, true)
	# вывеска над воротами
	mb.add_box(Vector3(ox, 4.15, 940.0), Vector3(7.6, 0.95, 0.16), MatLib.flat_material(Color(0.10, 0.16, 0.24), 0.55))
	# ---------------- Основной объём храма ----------------
	var nave_w := 15.0
	var nave_d := 20.0
	var nave_h := 10.6
	var nave_z := oz + 0.3
	mb.add_box(Vector3(ox, 0.42, nave_z), Vector3(nave_w + 0.55, 0.84, nave_d + 0.55), stone)
	mb.add_box(Vector3(ox, nave_h * 0.5 + 0.35, nave_z), Vector3(nave_w, nave_h - 0.5, nave_d), brick)
	mb.add_box(Vector3(ox, nave_h - 0.12, nave_z), Vector3(nave_w + 0.55, 0.42, nave_d + 0.55), trim)
	mb.add_box(Vector3(ox, 1.22, nave_z), Vector3(nave_w + 0.35, 0.22, nave_d + 0.35), trim)
	# боковые пилястры и арочные окна
	for s in [-1.0, 1.0]:
		var wx: float = ox + float(s) * (nave_w * 0.5 + 0.14)
		for k in 5:
			var pz0 := nave_z - 8.0 + float(k) * 4.0
			mb.add_box(Vector3(wx, nave_h * 0.5 + 0.3, pz0), Vector3(0.42, nave_h - 1.2, 0.55), brick_dark)
			mb.add_box(Vector3(wx + s * 0.10, nave_h - 1.05, pz0), Vector3(0.56, 0.34, 0.72), trim)
			mb.add_box(Vector3(wx + s * 0.10, 1.42, pz0), Vector3(0.52, 0.30, 0.66), trim)
			if k < 4:
				var wz := pz0 + 2.0
				_window_static(mb, Vector3(wx + s * 0.04, 6.0, wz), Vector3(s, 0, 0), 1.05, 3.1, trim, glass, true, true)
	# северный и южный фронтоны
	var eave_y := nave_h
	var ridge_y := nave_h + 3.55
	for zf in [nave_z - nave_d * 0.5, nave_z + nave_d * 0.5]:
		var nz := -1.0 if zf < nave_z else 1.0
		mb.add_triangle(Vector3(ox - nave_w * 0.5, nave_h, zf), Vector3(ox + nave_w * 0.5, nave_h, zf), Vector3(ox, ridge_y, zf), brick, Vector3(0, 0, nz))
		# киот / икона на фронтоне
		mb.add_box(Vector3(ox, 11.95, zf + nz * 0.08), Vector3(1.5, 1.9, 0.14), trim)
		mb.add_box(Vector3(ox, 11.95, zf + nz * 0.15), Vector3(1.1, 1.5, 0.08), MatLib.flat_material(Color(0.36, 0.24, 0.12), 0.5, 0.25))
		mb.add_box(Vector3(ox, 12.82, zf + nz * 0.22), Vector3(1.75, 0.16, 0.18), gold)
		# белые наличники по скатам фронтона
		for sx in [-1.0, 1.0]:
			mb.add_beam(Vector3(ox + sx * (nave_w * 0.5 + 0.28), nave_h + 0.05, zf + nz * 0.05), Vector3(ox, ridge_y + 0.2, zf + nz * 0.05), 0.28, 0.32, trim)
	# скаты крыши основного объёма (конёк вдоль Z)
	var hw := nave_w * 0.5 + 0.55
	var hd := nave_d * 0.5 + 0.5
	var roof_a := Vector3(ox - hw, eave_y, nave_z - hd)
	var roof_b := Vector3(ox, ridge_y, nave_z - hd)
	var roof_c := Vector3(ox, ridge_y, nave_z + hd)
	var roof_d := Vector3(ox - hw, eave_y, nave_z + hd)
	WorldBuildings._add_roof_quad(mb, roof_a, roof_b, roof_c, roof_d, roof_mat)
	var roof_e := Vector3(ox + hw, eave_y, nave_z - hd)
	WorldBuildings._add_roof_quad(mb, roof_e, roof_b, roof_c, Vector3(ox + hw, eave_y, nave_z + hd), roof_mat)
	mb.add_beam(Vector3(ox, ridge_y + 0.06, nave_z - hd), Vector3(ox, ridge_y + 0.06, nave_z + hd), 0.28, 0.24, gold_dark)
	# ---------------- Апсида ----------------
	var apse_z := nave_z + nave_d * 0.5 + 1.7
	mb.add_prism(Vector2(ox, apse_z), Vector2(4.35, 4.35), 0.0, 8.4, 8, brick, 0.95, PI / 8.0, true, false)
	mb.add_prism(Vector2(ox, apse_z), Vector2(4.55, 4.55), 8.25, 8.65, 8, trim, 0.95, PI / 8.0, true, true)
	mb.add_prism(Vector2(ox, apse_z), Vector2(4.85, 4.85), 8.65, 10.1, 8, roof_mat, 0.10, PI / 8.0, true, true)
	mb.add_box(Vector3(ox, 0.52, apse_z + 1.4), Vector3(8.9, 1.04, 5.4), stone)
	for ang in [-PI * 0.5, -PI * 0.25, -PI * 0.75]:
		var out := Vector3(cos(ang), 0.0, sin(ang))
		_window_static(mb, Vector3(ox + cos(ang) * 4.15, 5.15, apse_z + sin(ang) * 4.15), out, 0.8, 2.4, trim, glass, true, true)
	# ---------------- Барабан и главный купол ----------------
	var dome_c := Vector2(ox, nave_z)
	mb.add_prism(dome_c, Vector2(4.55, 4.55), 11.6, 17.45, 8, brick, 1.0, PI / 8.0, false, false)
	mb.add_prism(dome_c, Vector2(4.95, 4.95), 12.0, 12.55, 8, trim, 1.0, PI / 8.0, true, true)
	mb.add_prism(dome_c, Vector2(4.92, 4.92), 16.95, 17.42, 8, trim, 1.0, PI / 8.0, true, true)
	mb.add_prism(dome_c, Vector2(5.15, 5.15), 17.42, 17.62, 8, gold_dark, 1.0, PI / 8.0, true, true)
	for i in 8:
		var a := PI / 8.0 + TAU * float(i) / 8.0
		var out := Vector3(cos(a), 0.0, sin(a))
		var wpos := Vector3(ox + cos(a) * 4.36, 14.75, nave_z + sin(a) * 4.36)
		_window_static(mb, wpos, out, 0.85, 2.25, trim, glass, true, true)
	# золотая луковица (отдельный MeshInstance3D)
	var onion := ProcMesh.loft([
		[0.0, 3.9, 3.9], [0.75, 4.65, 4.65], [1.9, 4.95, 4.95], [3.25, 4.25, 4.25],
		[4.65, 2.65, 2.65], [5.75, 1.10, 1.10], [6.35, 0.22, 0.22], [6.65, 0.035, 0.035],
	], 16, null, 1.0, true, true)
	var onion_node := MeshInstance3D.new()
	onion_node.name = "SilverOnionDome"
	onion_node.mesh = onion
	onion_node.material_override = silver_dome
	onion_node.position = Vector3(ox, 17.62, nave_z)
	root.add_child(onion_node)
	_cross(mb, Vector3(ox, 17.62 + 6.6, nave_z), 4.3, 0.17, 1.7, 0.95, gold)
	# ---------------- Колокольня ----------------
	var tower_z := nave_z - nave_d * 0.5 - 3.0
	mb.add_box(Vector3(ox, 0.45, tower_z), Vector3(7.0, 0.90, 6.9), stone)
	mb.add_box(Vector3(ox, 8.55, tower_z), Vector3(6.4, 17.1, 6.3), brick)
	for by in [1.25, 7.2, 11.35, 16.95]:
		mb.add_box(Vector3(ox, by, tower_z), Vector3(6.85, 0.34, 6.75), trim)
	# звонница: арочные проёмы с трёх сторон
	_window_static(mb, Vector3(ox, 14.05, tower_z - 3.19), Vector3(0, 0, -1), 1.5, 3.25, trim, glass, true, false)
	_window_static(mb, Vector3(ox - 3.24, 14.05, tower_z), Vector3(-1, 0, 0), 1.5, 3.25, trim, glass, true, false)
	_window_static(mb, Vector3(ox + 3.24, 14.05, tower_z), Vector3(1, 0, 0), 1.5, 3.25, trim, glass, true, false)
	# вход в колокольню с севера
	mb.add_box(Vector3(ox, 1.72, tower_z - 3.20), Vector3(2.5, 3.15, 0.16), wood)
	mb.add_box(Vector3(ox, 3.44, tower_z - 3.26), Vector3(3.25, 0.28, 0.30), trim)
	for sx in [-1.0, 1.0]:
		mb.add_box(Vector3(ox + sx * 1.45, 1.78, tower_z - 3.26), Vector3(0.32, 3.3, 0.30), trim)
		_window_static(mb, Vector3(ox + sx * 1.9, 6.2, tower_z - 3.19), Vector3(0, 0, -1), 0.72, 1.9, trim, glass, true, true)
	mb.add_box(Vector3(ox, 1.7, tower_z - 3.28), Vector3(0.08, 3.0, 0.08), trim)
	# крыльцо
	mb.add_box(Vector3(ox, 0.13, tower_z - 4.3), Vector3(5.2, 0.26, 2.4), stone)
	mb.add_box(Vector3(ox, 0.07, tower_z - 5.8), Vector3(5.8, 0.14, 1.2), stone)
	mb.add_box(Vector3(ox, 2.85, tower_z - 4.15), Vector3(4.4, 0.14, 2.2), roof_mat)
	for sx in [-1.95, 1.95]:
		mb.add_prism(Vector2(ox + sx, tower_z - 5.05), Vector2(0.11, 0.11), 0.26, 2.82, 8, trim, 0.8, 0.0, true, false)
	# шатёр колокольни
	mb.add_prism(Vector2(ox, tower_z), Vector2(4.25, 4.25), 17.4, 22.1, 8, roof_mat, 0.20, PI / 8.0, true, false)
	mb.add_prism(Vector2(ox, tower_z), Vector2(1.25, 1.25), 22.0, 22.75, 8, trim, 0.92, PI / 8.0, true, true)
	var small_onion := ProcMesh.loft([
		[0.0, 1.35, 1.35], [0.38, 1.72, 1.72], [0.92, 1.78, 1.78], [1.55, 1.28, 1.28],
		[2.15, 0.66, 0.66], [2.62, 0.20, 0.20], [2.90, 0.03, 0.03],
	], 14, null, 1.0, true, true)
	var small_node := MeshInstance3D.new()
	small_node.name = "BellTowerDome"
	small_node.mesh = small_onion
	small_node.material_override = silver_dome
	small_node.position = Vector3(ox, 22.72, tower_z)
	root.add_child(small_node)
	_cross(mb, Vector3(ox, 22.72 + 2.85, tower_z), 2.75, 0.13, 1.20, 0.70, gold)
	# ---------------- Скамейки, фонари, вывеска ----------------
	for s in [-1.0, 1.0]:
		WorldLandmarks._add_bench(world, mb, Vector3(ox + s * 9.5, 0.0, tower_z + 1.0), PI * 0.5 * s, Color(0.38, 0.26, 0.16))
	for lp in [[ox - 6.5, 946.0], [ox + 6.5, 946.0], [ox - 8.5, 930.0], [ox + 8.5, 930.0]]:
		world.street_lights_positions.append({"x": lp[0], "z": lp[1], "height": 5.4, "arm_yaw": 0.0, "kind": "church"})
	mb.commit(root, "ChurchGeometry", true)
	# табличка на воротах
	var lbl := Label3D.new()
	lbl.text = "ХРАМ РОЖДЕСТВА\nПРЕСВЯТОЙ БОГОРОДИЦЫ"
	lbl.font_size = 64
	lbl.pixel_size = 0.0040
	lbl.line_spacing = -8.0
	lbl.modulate = Color(0.98, 0.93, 0.80)
	lbl.outline_size = 8
	lbl.outline_modulate = Color(0.04, 0.06, 0.08, 0.9)
	lbl.shaded = false
	lbl.double_sided = true
	lbl.position = Vector3(ox, 4.15, 939.90)
	lbl.rotation.y = PI
	lbl.width = 640
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(lbl)
	# ---------------- Коллизии ----------------
	var body := StaticBody3D.new()
	body.name = "ChurchColliders"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	_add_box(body, Vector3(ox, 7.2, nave_z), Vector3(nave_w + 0.5, 14.4, nave_d + 0.5))
	_add_box(body, Vector3(ox, 13.5, tower_z), Vector3(6.8, 27.0, 6.7))
	_add_box(body, Vector3(ox, 4.6, apse_z + 0.8), Vector3(8.8, 9.2, 6.4))
	# ограда и ворота
	_add_box(body, Vector3((ox - 4.6 - 32.0) * 0.5, 1.2, 940.0), Vector3(ox - 4.6 + 32.0, 2.4, 0.6))
	_add_box(body, Vector3((ox + 4.6 + 37.0) * 0.5, 1.2, 940.0), Vector3(37.0 - ox - 4.6, 2.4, 0.6))
	_add_box(body, Vector3(2.5, 1.2, 1024.0), Vector3(69.0, 2.4, 0.6))
	_add_box(body, Vector3(-32.0, 1.2, 982.0), Vector3(0.6, 2.4, 84.0))
	_add_box(body, Vector3(37.0, 1.2, 982.0), Vector3(0.6, 2.4, 84.0))
	for sx in [-1.0, 1.0]:
		_add_box(body, Vector3(ox + sx * 4.7, 1.8, 940.0), Vector3(0.95, 3.6, 0.95))
	world.landmarks["church"] = {"x": ox, "z": nave_z, "tower_x": ox, "tower_z": tower_z}


static func _stone_fence(world: WorldBuilder, mb: MeshBatch, a: Vector2, b: Vector2, brick: Material, stone: Material, iron: Material) -> void:
	var L := a.distance_to(b)
	if L < 1.0:
		return
	var dir := (b - a) / L
	var posts := maxi(2, int(ceil(L / 4.2)) + 1)
	for i in posts:
		var t := float(i) / float(posts - 1)
		var p := a.lerp(b, t)
		mb.add_box(Vector3(p.x, 0.98, p.y), Vector3(0.56, 1.96, 0.56), brick)
		mb.add_box(Vector3(p.x, 2.02, p.y), Vector3(0.74, 0.14, 0.74), stone)
	for i in posts - 1:
		var p0 := a.lerp(b, float(i) / float(posts - 1))
		var p1 := a.lerp(b, float(i + 1) / float(posts - 1))
		# невысокий цоколь + верхняя и нижняя перекладины чёрной решётки
		mb.add_beam(Vector3(p0.x, 0.30, p0.y), Vector3(p1.x, 0.30, p1.y), 0.34, 0.60, brick)
		mb.add_beam(Vector3(p0.x, 0.64, p0.y), Vector3(p1.x, 0.64, p1.y), 0.42, 0.08, stone)
		mb.add_beam(Vector3(p0.x, 1.72, p0.y), Vector3(p1.x, 1.72, p1.y), 0.06, 0.06, iron)
		mb.add_beam(Vector3(p0.x, 0.88, p0.y), Vector3(p1.x, 0.88, p1.y), 0.06, 0.06, iron)
		for k in range(1, 5):
			var bar := p0.lerp(p1, float(k) / 5.0)
			mb.add_box(Vector3(bar.x, 1.28, bar.y), Vector3(0.05, 1.22, 0.05), iron)


static func _cross(mb: MeshBatch, base: Vector3, height: float, thick: float, main_w: float, small_w: float, mat: Material) -> void:
	mb.add_beam(base, base + Vector3(0, height, 0), thick, thick, mat)
	mb.add_box(base + Vector3(0, height * 0.68, 0), Vector3(main_w, thick * 0.85, thick * 0.9), mat)
	mb.add_box(base + Vector3(0, height * 0.84, 0), Vector3(small_w, thick * 0.8, thick * 0.9), mat)
	mb.add_beam(base + Vector3(-0.42, height * 0.48, 0), base + Vector3(0.42, height * 0.42, 0), thick * 0.8, thick * 0.85, mat)


static func _circle_pts(cx: float, cz: float, r: float, n: int = 20) -> Array:
	var pts: Array = []
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append([cx + cos(a) * r, cz + sin(a) * r])
	return pts


static func _add_box(body: StaticBody3D, pos: Vector3, size: Vector3, rot_y: float = 0.0) -> void:
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	cs.transform = Transform3D(Basis(Vector3.UP, rot_y), pos)
	body.add_child(cs)
