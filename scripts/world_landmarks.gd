class_name WorldLandmarks
extends RefCounted
## Центральная площадь с фонтаном и памятником, парк, мемориалы, стела и въездные знаки «Отрадная».


static func build(world: WorldBuilder) -> void:
	_build_square(world)
	_build_fountain(world)
	_build_park_memorials(world)
	_build_stele(world)
	_build_entrance_signs(world)
	WorldChurch.build(world)
	WorldMarket.build(world)


static func _poi(world: WorldBuilder, needle_amenity: String = "", needle_name: String = "", fallback: Vector2 = Vector2.ZERO) -> Vector2:
	for p in world.data["pois"]:
		var t: Dictionary = p["tags"]
		if needle_amenity != "" and String(t.get("amenity", "")) == needle_amenity:
			if needle_name == "" or String(p["name"]).find(needle_name) >= 0:
				return Vector2(float(p["x"]), float(p["z"]))
		if needle_name != "" and String(p["name"]).find(needle_name) >= 0:
			return Vector2(float(p["x"]), float(p["z"]))
	return fallback


static func _find_poi_by_tag(world: WorldBuilder, key: String, value: String, fallback: Vector2) -> Vector2:
	for p in world.data["pois"]:
		var t: Dictionary = p["tags"]
		if String(t.get(key, "")) == value:
			return Vector2(float(p["x"]), float(p["z"]))
	return fallback


static func _circle_pts(cx: float, cz: float, r: float, n: int = 20) -> Array:
	var pts: Array = []
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append([cx + cos(a) * r, cz + sin(a) * r])
	return pts


static func _add_bench(world: WorldBuilder, mb: MeshBatch, pos: Vector3, yaw: float, color: Color = Color(0.32, 0.22, 0.15)) -> void:
	var wood := MatLib.flat_material(color, 0.82)
	var metal: Material = world.extra_mats["metal_dark"]
	var b := Basis(Vector3.UP, yaw)
	# сиденье из 3 досок, спинка из 2, ножки и подлокотники
	for i in 3:
		mb.add_box_basis(pos + b * Vector3(0.0, 0.46, -0.14 + float(i) * 0.14), Vector3(1.75, 0.055, 0.115), b, wood)
	for i in 2:
		mb.add_box_basis(pos + b * Vector3(0.0, 0.72 + float(i) * 0.14, -0.25 - float(i) * 0.02), Vector3(1.75, 0.115, 0.05), b, wood)
	for sx in [-0.72, 0.72]:
		mb.add_box_basis(pos + b * Vector3(sx, 0.23, 0.02), Vector3(0.075, 0.46, 0.50), b, metal)
		mb.add_box_basis(pos + b * Vector3(sx, 0.62, -0.24), Vector3(0.065, 0.62, 0.065), b, metal)
		mb.add_box_basis(pos + b * Vector3(sx, 0.68, 0.0), Vector3(0.065, 0.055, 0.55), b, metal)


static func _add_bin(world: WorldBuilder, mb: MeshBatch, pos: Vector3) -> void:
	var mat: Material = world.extra_mats["metal_dark"]
	mb.add_prism(Vector2(pos.x, pos.z), Vector2(0.24, 0.24), 0.0, 0.78, 8, mat, 1.06, 0.0, true, false)
	mb.add_prism(Vector2(pos.x, pos.z), Vector2(0.28, 0.28), 0.78, 0.86, 8, world.extra_mats["metal_gray"], 0.95, 0.0, true, true)


static func _add_lamp_visual(world: WorldBuilder, mb: MeshBatch, x: float, z: float, height: float = 6.2) -> void:
	var metal: Material = world.extra_mats["metal_dark"]
	mb.add_prism(Vector2(x, z), Vector2(0.13, 0.13), 0.0, 0.55, 8, metal, 0.85, 0.0, true, false)
	mb.add_prism(Vector2(x, z), Vector2(0.085, 0.085), 0.55, height, 8, metal, 0.65, 0.0, true, false)
	mb.add_beam(Vector3(x, height - 0.12, z), Vector3(x, height + 0.10, z), 0.09, 0.09, metal)
	# изогнутый кронштейн в сторону +X (для парковых фонарей)
	mb.add_beam(Vector3(x, height - 0.05, z), Vector3(x + 0.95, height + 0.24, z), 0.07, 0.07, metal)
	mb.add_box(Vector3(x + 1.02, height + 0.18, z), Vector3(0.46, 0.15, 0.30), metal)
	mb.add_box(Vector3(x + 1.02, height + 0.095, z), Vector3(0.34, 0.045, 0.22), MatLib.lamp_lens_material())


static func _build_square(world: WorldBuilder) -> void:
	var root := Node3D.new()
	root.name = "CentralSquare"
	var chunk := world.get_chunk_at(-185.0, 308.0)
	chunk.add_child(root)
	var mb := MeshBatch.new()
	# мощение площади (два цвета)
	WorldGround.add_polygon_flat(mb, [[-242.0, 283.0], [-128.0, 283.0], [-128.0, 335.0], [-242.0, 335.0]], 0.047, world.extra_mats["paving"])
	WorldGround.add_polygon_flat(mb, [[-232.0, 289.0], [-138.0, 289.0], [-138.0, 329.0], [-232.0, 329.0]], 0.050, world.extra_mats["paving_red"])
	# бордюр по периметру
	for edge in [[Vector2(-242, 283), Vector2(-128, 283)], [Vector2(-128, 283), Vector2(-128, 335)], [Vector2(-128, 335), Vector2(-242, 335)], [Vector2(-242, 335), Vector2(-242, 283)]]:
		mb.add_beam(Vector3(edge[0].x, 0.055, edge[0].y), Vector3(edge[1].x, 0.055, edge[1].y), 0.30, 0.16, world.extra_mats["curb"])
	# круг вокруг памятника
	WorldGround.add_polygon_flat(mb, _circle_pts(-222.0, 307.0, 9.6, 24), 0.054, world.extra_mats["paving"])
	# сцена-пандус у РДК и клумбы
	for k in 3:
		mb.add_box(Vector3(-150.0, 0.09 + k * 0.14, 326.0), Vector3(22.0 - k * 3.0, 0.16, 3.2 - k * 0.8), world.extra_mats["concrete"], 0.0)
	for fpos in [Vector3(-235.0, 0.0, 290.0), Vector3(-130.5, 0.0, 295.0)]:
		mb.add_box(fpos + Vector3(0, 0.24, 0), Vector3(2.2, 0.38, 2.2), world.trim_mats["cream"])
		mb.add_box(fpos + Vector3(0, 0.47, 0), Vector3(1.9, 0.12, 1.9), world.extra_mats["soil_field"])
	# --- Памятник казакам-основателям станицы ---
	var mon := Vector3(-222.0, 0.0, 307.0)
	var granite: Material = MatLib.flat_material(Color(0.34, 0.34, 0.36), 0.45, 0.05)
	var granite_light: Material = MatLib.flat_material(Color(0.46, 0.45, 0.43), 0.55, 0.03)
	var bronze: Material = MatLib.flat_material(Color(0.43, 0.29, 0.12), 0.38, 0.78)
	var bronze_light: Material = MatLib.flat_material(Color(0.58, 0.41, 0.18), 0.34, 0.82)
	mb.add_box(mon + Vector3(0, 0.16, 0), Vector3(7.6, 0.32, 5.4), granite_light)
	mb.add_box(mon + Vector3(0, 0.52, 0), Vector3(6.2, 0.40, 4.2), granite_light)
	mb.add_box(mon + Vector3(0, 1.05, 0), Vector3(4.0, 0.70, 2.8), granite)
	mb.add_box(mon + Vector3(0, 2.45, 0), Vector3(2.7, 2.10, 2.0), granite)
	mb.add_box(mon + Vector3(0, 3.62, 0), Vector3(3.0, 0.26, 2.3), granite_light)
	mb.add_box(mon + Vector3(0, 3.82, 0), Vector3(2.4, 0.16, 1.8), granite)
	# бронзовая табличка с восточной стороны (к фонтану)
	mb.add_box(mon + Vector3(1.37, 2.45, 0.0), Vector3(0.06, 1.15, 1.5), bronze_light)
	# фигура казака: ноги, стан, голова, папаха, рука с древком
	mb.add_prism(Vector2(mon.x - 0.27, mon.z + 0.10), Vector2(0.28, 0.30), 3.75, 4.95, 7, bronze, 0.86, 0.0, true, false)
	mb.add_prism(Vector2(mon.x - 0.27, mon.z - 0.25), Vector2(0.27, 0.29), 3.75, 4.95, 7, bronze, 0.86, 0.0, true, false)
	mb.add_prism(Vector2(mon.x - 0.27, mon.z - 0.05), Vector2(0.68, 0.48), 4.75, 6.18, 8, bronze, 0.70, 0.0, true, true)
	mb.add_prism(Vector2(mon.x - 0.12, mon.z - 0.05), Vector2(0.31, 0.29), 6.05, 6.48, 9, bronze_light, 0.95, 0.0, true, true)
	mb.add_prism(Vector2(mon.x - 0.12, mon.z - 0.05), Vector2(0.40, 0.38), 6.40, 6.78, 9, bronze, 0.94, 0.0, true, true)
	mb.add_beam(Vector3(mon.x - 0.22, 5.95, mon.z - 0.20), Vector3(mon.x + 0.38, 5.62, mon.z - 0.72), 0.22, 0.22, bronze)
	mb.add_beam(Vector3(mon.x + 0.38, 5.60, mon.z - 0.72), Vector3(mon.x + 0.55, 5.86, mon.z - 0.84), 0.19, 0.19, bronze_light)
	# древко и знамя
	mb.add_beam(Vector3(mon.x + 0.56, 3.85, mon.z - 0.86), Vector3(mon.x + 0.56, 8.25, mon.z - 0.86), 0.08, 0.08, bronze_light)
	mb.add_box(mon + Vector3(0.56, 7.55, 0.10), Vector3(0.055, 0.92, 1.55), bronze)
	mb.add_box(mon + Vector3(0.56, 8.27, -0.86), Vector3(0.13, 0.13, 0.20), bronze_light)
	# табличка
	var lbl := Label3D.new()
	lbl.text = "КАЗАКАМ — ОСНОВАТЕЛЯМ СТАНИЦЫ"
	lbl.font_size = 64
	lbl.pixel_size = 0.0028
	lbl.modulate = Color(0.11, 0.08, 0.04)
	lbl.outline_size = 0
	lbl.position = mon + Vector3(1.41, 2.45, 0.0)
	lbl.rotation.y = PI * 0.5
	lbl.width = 420
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chunk.add_child(lbl)
	# --- Ротонда-беседка ---
	_bandstand(world, mb, Vector3(-188.0, 0.0, 314.5))
	# --- скамейки, урны, фонари площади ---
	var benches := [[Vector3(-236.0, 0, 318.0), 0.0], [Vector3(-144.0, 0, 322.0), PI], [Vector3(-160.0, 0, 290.0), -0.6], [Vector3(-225.0, 0, 295.0), 1.2]]
	for bn in benches:
		_add_bench(world, mb, bn[0], bn[1])
	_add_bin(world, mb, Vector3(-237.0, 0.0, 322.0))
	_add_bin(world, mb, Vector3(-141.0, 0.0, 319.0))
	mb.commit(root, "SquareGeometry", true)
	for lp in [[-237.0, 287.0], [-133.0, 331.0], [-133.0, 287.0], [-237.0, 331.0]]:
		world.street_lights_positions.append({"x": lp[0], "z": lp[1], "height": 5.6, "arm_yaw": 0.0, "kind": "square"})
	# коллизии памятника (сцена-эстрада строит свои коллизии в WorldParkZone)
	var body := StaticBody3D.new()
	body.name = "SquareColliders"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	for sd in [{"p": mon + Vector3(0, 1.0, 0), "s": Vector3(7.6, 2.0, 5.4)}]:
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = sd["s"]
		cs.shape = box
		cs.position = sd["p"]
		body.add_child(cs)
	# коллизии беседки (несколько стоек и пол)
	var cs2 := CollisionShape3D.new()
	var b2 := BoxShape3D.new()
	b2.size = Vector3(4.6, 0.35, 4.6)
	cs2.shape = b2
	cs2.position = Vector3(-188.0, 0.22, 314.5)
	body.add_child(cs2)
	world.landmarks["square"] = {"x": -185.0, "z": 308.0, "monument": [-222.0, 307.0], "bandstand": [-188.0, 314.5]}


static func _bandstand(world: WorldBuilder, mb: MeshBatch, center: Vector3) -> void:
	var wood: Material = world.trim_mats["brown"]
	var roof: Material = world.roof_mats["metal_green"]
	var white: Material = world.trim_mats["white"]
	mb.add_prism(Vector2(center.x, center.z), Vector2(2.9, 2.9), 0.05, 0.38, 8, world.extra_mats["concrete"], 1.0, PI / 8.0, true, true)
	mb.add_prism(Vector2(center.x, center.z), Vector2(2.65, 2.65), 0.38, 0.52, 8, wood, 0.98, PI / 8.0, true, true)
	for i in 8:
		var a := PI / 8.0 + TAU * float(i) / 8.0
		var px := center.x + cos(a) * 2.45
		var pz := center.z + sin(a) * 2.45
		if absf(angle_difference(a, PI * 0.5)) < 0.45:
			continue  # вход
		mb.add_prism(Vector2(px, pz), Vector2(0.11, 0.11), 0.52, 3.15, 8, white, 0.9, 0.0, true, false)
		# ограждение между стойками
		if i % 2 == 0:
			var a2 := a + TAU / 8.0
			var qx := center.x + cos(a2) * 2.45
			var qz := center.z + sin(a2) * 2.45
			mb.add_beam(Vector3(px, 1.35, pz), Vector3(qx, 1.35, qz), 0.07, 0.07, white)
			mb.add_beam(Vector3(px, 0.95, pz), Vector3(qx, 0.95, qz), 0.05, 0.05, white)
	mb.add_prism(Vector2(center.x, center.z), Vector2(3.25, 3.25), 3.15, 3.28, 8, white, 1.0, PI / 8.0, true, true)
	mb.add_prism(Vector2(center.x, center.z), Vector2(3.55, 3.55), 3.28, 3.42, 8, world.extra_mats["concrete_dark"], 0.78, PI / 8.0, true, true)
	mb.add_prism(Vector2(center.x, center.z), Vector2(3.4, 3.4), 3.42, 5.0, 8, roof, 0.08, PI / 8.0, true, true)
	mb.add_prism(Vector2(center.x, center.z), Vector2(0.12, 0.12), 5.0, 5.8, 8, world.trim_mats["gold_leaf"] if world.trim_mats.has("gold_leaf") else world.extra_mats["metal_dark"], 0.6, 0.0, true, true)
	# ступенька входа с северной стороны
	mb.add_box(Vector3(center.x, 0.15, center.z - 3.1), Vector3(1.9, 0.3, 1.2), world.extra_mats["concrete"])


static func _build_fountain(world: WorldBuilder) -> void:
	var fpos := _find_poi_by_tag(world, "amenity", "fountain", Vector2(-169.54, 299.32))
	var fx := fpos.x
	var fz := fpos.y
	var chunk := world.get_chunk_at(fx, fz)
	var root := Node3D.new()
	root.name = "Fountain"
	chunk.add_child(root)
	var mb := MeshBatch.new()
	var stone: Material = world.trim_mats["cream"]
	var stone_dark: Material = world.extra_mats["concrete_dark"]
	var water_mat: Material = MatLib.water_material()
	# мощение вокруг фонтана
	WorldGround.add_polygon_flat(mb, _circle_pts(fx, fz, 11.5, 28), 0.049, world.extra_mats["paving"])
	WorldGround.add_polygon_flat(mb, _circle_pts(fx, fz, 7.0, 24), 0.053, world.extra_mats["paving_red"])
	# чаша фонтана
	mb.add_prism(Vector2(fx, fz), Vector2(4.35, 4.35), 0.0, 0.88, 20, stone, 1.0, 0.0, false, false)
	mb.add_ring(Vector2(fx, fz), 4.16, 0.86, 0.14, 0.58, 20, stone)
	mb.add_ring(Vector2(fx, fz), 3.72, 0.10, 0.64, 0.22, 20, stone_dark)
	WorldGround.add_polygon_flat(mb, _circle_pts(fx, fz, 3.9, 28), 0.64, water_mat)
	# центральная колонна с двумя чашами
	mb.add_prism(Vector2(fx, fz), Vector2(0.95, 0.95), 0.64, 1.1, 10, stone, 0.85, 0.0, true, false)
	mb.add_prism(Vector2(fx, fz), Vector2(0.56, 0.56), 1.1, 1.62, 10, stone, 0.92, 0.0, true, false)
	mb.add_prism(Vector2(fx, fz), Vector2(0.55, 0.55), 1.55, 1.82, 12, stone, 2.6, 0.0, true, false)
	mb.add_prism(Vector2(fx, fz), Vector2(1.62, 1.62), 1.82, 1.92, 12, stone, 0.98, 0.0, false, true)
	mb.add_ring(Vector2(fx, fz), 1.58, 1.88, 0.10, 0.20, 16, stone)
	WorldGround.add_polygon_flat(mb, _circle_pts(fx, fz, 1.52, 24), 1.92, water_mat)
	mb.add_prism(Vector2(fx, fz), Vector2(0.32, 0.32), 1.9, 2.48, 10, stone, 0.85, 0.0, true, false)
	mb.add_prism(Vector2(fx, fz), Vector2(0.28, 0.28), 2.45, 2.64, 12, stone, 2.5, 0.0, true, false)
	mb.add_prism(Vector2(fx, fz), Vector2(0.76, 0.76), 2.64, 2.72, 12, stone, 0.98, 0.0, false, true)
	mb.add_ring(Vector2(fx, fz), 0.74, 2.70, 0.08, 0.14, 16, stone)
	WorldGround.add_polygon_flat(mb, _circle_pts(fx, fz, 0.70, 20), 2.73, water_mat)
	mb.add_prism(Vector2(fx, fz), Vector2(0.16, 0.16), 2.72, 3.05, 8, stone_dark, 0.8, 0.0, true, true)
	mb.commit(root, "FountainGeometry", true)
	# брызги: центральный и боковые водяные струи (координаты мировые — как и у геометрии чаши)
	root.add_child(_water_particles(Vector3(fx, 3.10, fz), 0.10, 70, 2.4, 3.8, 0.085, 1.3))
	for i in 6:
		var a := TAU * float(i) / 6.0
		var p := _water_particles(Vector3(fx + cos(a) * 1.55, 1.96, fz + sin(a) * 1.55), 0.06, 26, 1.0, 1.8, 0.06, 0.9)
		p.process_material.direction = Vector3(0.0, 1.0, 0.0)
		root.add_child(p)
	# коллизия чаши
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 4.55
	cyl.height = 1.4
	cs.shape = cyl
	cs.position = Vector3(fx, 0.7, fz)
	var body := StaticBody3D.new()
	body.name = "FountainCollider"
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_child(cs)
	root.add_child(body)
	# скамейки и урны вокруг
	var mb2 := MeshBatch.new()
	for i in 4:
		var a := PI * 0.25 + float(i) * PI * 0.5
		var bx := fx + cos(a) * 8.8
		var bz := fz + sin(a) * 8.8
		if not world.is_clear_of_buildings(bx, bz, 1.2):
			continue
		var yaw := atan2(fx - bx, fz - bz)
		_add_bench(world, mb2, Vector3(bx, 0.0, bz), yaw, Color(0.42, 0.28, 0.17))
	_add_bin(world, mb2, Vector3(fx - 9.8, 0.0, fz - 4.0))
	_add_bin(world, mb2, Vector3(fx + 8.6, 0.0, fz + 6.0))
	mb2.commit(root, "FountainBenches", true)
	world.street_lights_positions.append({"x": fx - 10.5, "z": fz + 8.0, "height": 5.4, "arm_yaw": 0.5, "kind": "park"})
	world.street_lights_positions.append({"x": fx + 8.5, "z": fz - 9.5, "height": 5.4, "arm_yaw": -0.6, "kind": "park"})
	world.landmarks["fountain"] = {"x": fx, "z": fz}


static func _water_particles(pos: Vector3, radius: float, count: int, vmin: float, vmax: float, drop_size: float, life: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "WaterJets"
	p.amount = count
	p.lifetime = life
	p.one_shot = false
	p.explosiveness = 0.0
	p.randomness = 0.45
	p.position = pos
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 16.0
	pm.initial_velocity_min = vmin
	pm.initial_velocity_max = vmax
	pm.gravity = Vector3(0, -5.6, 0)
	pm.scale_min = 0.55
	pm.scale_max = 1.35
	pm.color = Color(0.80, 0.92, 1.0, 0.78)
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(drop_size, drop_size)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.82, 0.93, 1.0, 0.72)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.render_priority = 3
	q.material = mat
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-3, -2, -3), Vector3(6, 7, 6))
	return p


static func _build_park_memorials(world: WorldBuilder) -> void:
	var root := Node3D.new()
	root.name = "ParkMemorials"
	var chunk := world.get_chunk_at(100.0, 250.0)
	chunk.add_child(root)
	var mb := MeshBatch.new()
	var granite: Material = MatLib.flat_material(Color(0.30, 0.30, 0.32), 0.42, 0.05)
	var granite_light: Material = MatLib.flat_material(Color(0.48, 0.47, 0.44), 0.55, 0.03)
	var gold: Material = MatLib.flat_material(Color(0.82, 0.62, 0.22), 0.30, 0.86)
	# --- Вечный огонь (фото 15): чуть выше танка-памятника (фото 16, WorldParkZone) ---
	var w0: Vector2 = WorldParkZone.FLAME_C
	WorldGround.add_polygon_flat(mb, [[w0.x - 11.5, w0.y - 9.5], [w0.x + 11.5, w0.y - 9.5], [w0.x + 11.5, w0.y + 8.5], [w0.x - 11.5, w0.y + 8.5]], 0.052, world.extra_mats["paving"])
	# ступенчатое основание мемориала (как на фото 5)
	mb.add_box(Vector3(w0.x, 0.20, w0.y), Vector3(21.0, 0.40, 4.6), granite_light)
	mb.add_box(Vector3(w0.x, 0.50, w0.y + 0.15), Vector3(19.0, 0.22, 3.4), granite)
	mb.add_box(Vector3(w0.x, 0.11, w0.y - 2.9), Vector3(11.0, 0.22, 1.0), granite_light)
	mb.add_box(Vector3(w0.x, 0.26, w0.y - 2.35), Vector3(9.6, 0.16, 0.6), granite)
	# длинная стена с плитами имён: левое и правое крылья
	for sx in [-1.0, 1.0]:
		var sxf := float(sx)
		var wx := w0.x + sxf * 6.05
		mb.add_box(Vector3(wx, 1.92, w0.y + 1.0), Vector3(7.5, 2.52, 0.70), granite_light)
		mb.add_box(Vector3(wx, 3.22, w0.y + 1.0), Vector3(7.7, 0.14, 0.86), granite)
		for ci in 5:
			var px := w0.x + sxf * (2.75 + float(ci) * 1.15)
			for ri in 3:
				var py := 1.28 + float(ri) * 0.62
				mb.add_box(Vector3(px, py, w0.y + 0.62), Vector3(0.98, 0.46, 0.06), granite)
				mb.add_box(Vector3(px, py + 0.10, w0.y + 0.56), Vector3(0.76, 0.035, 0.03), granite_light)
				mb.add_box(Vector3(px, py - 0.06, w0.y + 0.56), Vector3(0.62, 0.03, 0.03), granite_light)
	# центральная стела с рельефом ордена и звездой
	mb.add_box(Vector3(w0.x, 3.45, w0.y + 1.0), Vector3(3.3, 5.7, 1.05), granite)
	mb.add_box(Vector3(w0.x, 7.25, w0.y + 0.96), Vector3(2.5, 2.1, 0.88), granite)
	mb.add_box(Vector3(w0.x, 8.42, w0.y + 0.96), Vector3(2.9, 0.22, 1.06), granite_light)
	mb.add_box(Vector3(w0.x, 1.05, w0.y + 1.0), Vector3(3.9, 0.85, 1.4), granite_light)
	# медальон ордена (круг) и золотая звезда на лицевой стороне стелы
	mb.add_sphere_low(Vector3(w0.x, 5.55, w0.y + 0.42), Vector3(0.58, 0.58, 0.07), 10, 22, granite_light)
	mb.add_sphere_low(Vector3(w0.x, 5.55, w0.y + 0.38), Vector3(0.45, 0.45, 0.06), 8, 20, gold)
	for k in 5:
		var sa := float(k) * TAU / 5.0 + PI * 0.5
		var sd := Vector3(cos(sa), sin(sa), 0.0)
		mb.add_beam(Vector3(w0.x, 5.55, w0.y + 0.33) - sd * 0.05, Vector3(w0.x, 5.55, w0.y + 0.33) + sd * 0.42, 0.11, 0.05, gold)
	mb.add_sphere_low(Vector3(w0.x, 5.55, w0.y + 0.30), Vector3(0.12, 0.12, 0.05), 5, 10, gold)
	# венки с красными звёздами у подножия стены
	var wreath_mat: Material = MatLib.flat_material(Color(0.12, 0.28, 0.14), 0.85)
	var star_mat: Material = MatLib.flat_material(Color(0.72, 0.10, 0.08), 0.55)
	for k in 4:
		var kx := w0.x + (-8.1 + float(k) * 5.4)
		mb.add_sphere_low(Vector3(kx, 1.0, w0.y + 0.35), Vector3(0.58, 0.52, 0.20), 6, 12, wreath_mat)
		for j in 5:
			var a2 := float(j) * TAU / 5.0 + PI * 0.5
			var d2 := Vector3(cos(a2), sin(a2), 0.0)
			mb.add_beam(Vector3(kx, 1.02, w0.y + 0.11) - d2 * 0.04, Vector3(kx, 1.02, w0.y + 0.11) + d2 * 0.34, 0.10, 0.05, star_mat)
		mb.add_sphere_low(Vector3(kx, 1.02, w0.y + 0.08), Vector3(0.08, 0.08, 0.04), 5, 8, gold)
	# вечный огонь: плита с красной звездой, чаша и надпись «РОДИНЕ ДОЛГ ОТДАЛИ»
	mb.add_box(Vector3(w0.x, 0.30, w0.y - 1.9), Vector3(3.6, 0.36, 2.0), granite)
	mb.add_box(Vector3(w0.x, 0.53, w0.y - 1.9), Vector3(3.0, 0.10, 1.5), MatLib.flat_material(Color(0.10, 0.10, 0.11), 0.35, 0.05))
	var fire_star: Material = MatLib.flat_material(Color(0.62, 0.09, 0.07), 0.5, 0.1)
	for j in 5:
		var a3 := float(j) * TAU / 5.0 + PI * 0.5
		var d3 := Vector3(cos(a3), 0.0, sin(a3))
		mb.add_beam(Vector3(w0.x, 0.60, w0.y - 1.9) - d3 * 0.05, Vector3(w0.x, 0.60, w0.y - 1.9) + d3 * 0.62, 0.14, 0.05, fire_star)
	mb.add_prism(Vector2(w0.x, w0.y - 1.9), Vector2(0.36, 0.36), 0.60, 0.80, 10, gold, 0.55, 0.0, true, false)
	# надписи на стеле, стенах и плите (Label3D)
	var lbl_stele := Label3D.new()
	lbl_stele.text = "ПАМЯТИ ПАВШИХ\n1941–1945"
	lbl_stele.font_size = 72
	lbl_stele.pixel_size = 0.0034
	lbl_stele.modulate = Color(0.86, 0.84, 0.78)
	lbl_stele.outline_size = 0
	lbl_stele.line_spacing = -10.0
	lbl_stele.position = Vector3(w0.x, 4.35, w0.y + 0.44)
	lbl_stele.rotation.y = PI
	root.add_child(lbl_stele)
	for side_i in 2:
		var sgn_l := -1.0 if side_i == 0 else 1.0
		var lbl_w := Label3D.new()
		lbl_w.text = "ПОМНИМ ВАШИ ИМЕНА" if side_i == 0 else "СЛАВА ПАВШИМ"
		lbl_w.font_size = 72
		lbl_w.pixel_size = 0.0040
		lbl_w.modulate = Color(0.84, 0.82, 0.76)
		lbl_w.outline_size = 0
		lbl_w.position = Vector3(w0.x + sgn_l * 6.05, 2.93, w0.y + 0.62)
		lbl_w.rotation.y = PI
		root.add_child(lbl_w)
	var lbl_fire := Label3D.new()
	lbl_fire.text = "РОДИНЕ ДОЛГ ОТДАЛИ"
	lbl_fire.font_size = 60
	lbl_fire.pixel_size = 0.0034
	lbl_fire.modulate = Color(0.88, 0.72, 0.34)
	lbl_fire.outline_size = 0
	lbl_fire.position = Vector3(w0.x, 0.29, w0.y - 2.92)
	lbl_fire.rotation.y = PI
	root.add_child(lbl_fire)
	# вторая мемориальная плита (в глубине парка, у OSM-точки 113.1, 226.8)
	var w1 := Vector2(113.1, 226.8)
	WorldGround.add_polygon_flat(mb, [[w1.x - 6.0, w1.y - 5.5], [w1.x + 6.0, w1.y - 5.5], [w1.x + 6.0, w1.y + 5.5], [w1.x - 6.0, w1.y + 5.5]], 0.052, world.extra_mats["paving"])
	mb.add_box(Vector3(w1.x, 0.45, w1.y), Vector3(4.6, 0.9, 2.0), granite)
	mb.add_box(Vector3(w1.x, 1.9, w1.y + 0.35), Vector3(3.4, 2.2, 0.55), granite_light)
	mb.add_box(Vector3(w1.x, 2.0, w1.y + 0.02), Vector3(2.2, 1.25, 0.08), gold)
	# парковые скамейки и урны
	for bp in [[Vector3(80, 0, 250), -1.2], [Vector3(40, 0, 300), 0.4], [Vector3(-55, 0, 300), -0.8], [Vector3(140, 0, 330), 2.4], [Vector3(70, 0, 190), 0.5], [Vector3(-80, 0, 240), 1.2], [Vector3(174, 0, 260), -1.8]]:
		if world.is_clear_of_buildings(bp[0].x, bp[0].z, 1.6):
			_add_bench(world, mb, bp[0], bp[1])
	_add_bin(world, mb, Vector3(82.0, 0.0, 252.0))
	_add_bin(world, mb, Vector3(-32.0, 0.0, 312.0))
	_add_bin(world, mb, Vector3(167.0, 0.0, 305.0))
	mb.commit(root, "ParkMemorialGeometry", true)
	# вечный огонь: пламя и мерцающий свет
	var flame_pos := Vector3(w0.x, 0.88, w0.y - 1.9)
	var flame := _flame_particles(flame_pos)
	root.add_child(flame)
	var l := OmniLight3D.new()
	l.name = "EternalFlameLight"
	l.light_color = Color(1.0, 0.52, 0.20)
	l.omni_range = 8.5
	l.light_energy = 2.2
	l.position = flame_pos + Vector3(0, 0.35, 0)
	l.set_script(load("res://scripts/flame_flicker.gd"))
	root.add_child(l)
	for lp in [[w0.x - 7.0, w0.y - 7.5, 5.2], [w0.x + 7.0, w0.y + 7.5, 5.2], [w0.x - 7.5, w0.y + 5.0, 5.2], [w0.x + 7.0, w0.y - 6.5, 5.2]]:
		world.street_lights_positions.append({"x": lp[0], "z": lp[1], "height": lp[2], "arm_yaw": 0.0, "kind": "park"})
	# коллизии мемориала
	var body := StaticBody3D.new()
	body.name = "MemorialColliders"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	for sd in [
		{"p": Vector3(w0.x - 6.05, 1.9, w0.y + 1.0), "s": Vector3(7.5, 2.7, 0.9)},
		{"p": Vector3(w0.x + 6.05, 1.9, w0.y + 1.0), "s": Vector3(7.5, 2.7, 0.9)},
		{"p": Vector3(w0.x, 4.2, w0.y + 1.0), "s": Vector3(3.3, 8.5, 1.4)},
		{"p": Vector3(w0.x, 0.5, w0.y - 1.9), "s": Vector3(3.6, 1.0, 2.0)},
		{"p": Vector3(w0.x, 0.4, w0.y), "s": Vector3(21.0, 0.8, 4.6)},
	]:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = sd["s"]
		cs.shape = bx
		cs.position = sd["p"]
		body.add_child(cs)
	world.landmarks["war_memorial"] = {"x": w0.x, "z": w0.y}


static func _flame_particles(pos: Vector3) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "EternalFlame"
	p.amount = 26
	p.lifetime = 0.62
	p.one_shot = false
	p.explosiveness = 0.1
	p.randomness = 0.5
	p.position = pos
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.16
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 12.0
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 1.1
	pm.gravity = Vector3(0, 0.5, 0)
	pm.scale_min = 0.4
	pm.scale_max = 1.2
	pm.color = Color(1.0, 0.52, 0.12, 1.0)
	pm.color_ramp = _flame_gradient()
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.34, 0.42)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.72, 0.24, 1.0)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = mat
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-1, -0.5, -1), Vector3(2, 3, 2))
	return p


static func _flame_gradient() -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 0.75, 1.0])
	g.colors = PackedColorArray([Color(1.0, 0.95, 0.6, 0.0), Color(1.0, 0.72, 0.22, 0.95), Color(1.0, 0.30, 0.06, 0.65), Color(0.35, 0.05, 0.0, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	return gt


static func _build_stele(world: WorldBuilder) -> void:
	var sp := _poi(world, "", "100-летия", Vector2(-154.46, 203.43))
	var chunk := world.get_chunk_at(sp.x, sp.y)
	var root := Node3D.new()
	root.name = "Stele100"
	chunk.add_child(root)
	var mb := MeshBatch.new()
	var stone: Material = MatLib.flat_material(Color(0.62, 0.58, 0.52), 0.62, 0.02)
	var granite: Material = MatLib.flat_material(Color(0.33, 0.31, 0.30), 0.45, 0.04)
	var gold: Material = MatLib.flat_material(Color(0.80, 0.61, 0.23), 0.30, 0.86)
	WorldGround.add_polygon_flat(mb, _circle_pts(sp.x, sp.y, 5.0, 16), 0.052, world.extra_mats["paving"])
	mb.add_box(Vector3(sp.x, 0.20, sp.y), Vector3(4.4, 0.40, 3.0), stone)
	mb.add_box(Vector3(sp.x, 0.63, sp.y), Vector3(3.5, 0.46, 2.1), stone)
	mb.add_box(Vector3(sp.x, 2.35, sp.y), Vector3(2.25, 3.0, 0.85), granite)
	mb.add_box(Vector3(sp.x, 4.02, sp.y), Vector3(1.75, 0.36, 0.80), granite)
	mb.add_box(Vector3(sp.x, 4.26, sp.y), Vector3(0.95, 0.22, 0.70), granite)
	# красная звезда на вершине обелиска (как на фото 17)
	var star_red: Material = MatLib.flat_material(Color(0.70, 0.09, 0.07), 0.42, 0.20, Color(1.0, 0.16, 0.10), 0.35)
	for k in 5:
		var sa := float(k) * TAU / 5.0 + PI * 0.5
		var sd := Vector3(cos(sa), sin(sa), 0.0)
		mb.add_beam(Vector3(sp.x, 5.15, sp.y) - sd * 0.05, Vector3(sp.x, 5.15, sp.y) + sd * 0.48, 0.13, 0.07, star_red)
	mb.add_prism(Vector2(sp.x, sp.y), Vector2(0.09, 0.09), 4.37, 4.9, 8, granite, 0.85, 0.0, true, true)
	mb.add_sphere_low(Vector3(sp.x, 5.15, sp.y), Vector3(0.12, 0.12, 0.09), 5, 10, gold)
	# золотая табличка на восточной стороне (лицом к парку)
	mb.add_box(Vector3(sp.x + 1.14, 2.55, sp.y), Vector3(0.06, 1.55, 1.55), gold)
	var lbl := Label3D.new()
	lbl.text = "В ОЗНАМЕНОВАНИЕ\n100-ЛЕТИЯ СТАНИЦЫ\nОТРАДНОЙ"
	lbl.font_size = 64
	lbl.pixel_size = 0.0032
	lbl.modulate = Color(0.10, 0.075, 0.035)
	lbl.outline_size = 0
	lbl.line_spacing = -8.0
	lbl.position = Vector3(sp.x + 1.18, 2.55, sp.y)
	lbl.rotation.y = PI * 0.5
	lbl.width = 460
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(lbl)
	mb.commit(root, "SteleGeometry", true)
	var body := StaticBody3D.new()
	body.name = "SteleCollider"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(4.4, 4.4, 3.0)
	cs.shape = bx
	cs.position = Vector3(sp.x, 2.2, sp.y)
	body.add_child(cs)
	world.landmarks["stele"] = {"x": sp.x, "z": sp.y}


static func _build_entrance_signs(world: WorldBuilder) -> void:
	var root := Node3D.new()
	root.name = "EntranceSigns"
	world.add_child(root)
	var specs := [
		{"q": Vector2(236.0, -1008.0), "side": 1.0, "subtitle": "Краснодарский край · Отрадненский район"},
		{"q": Vector2(197.0, 1008.0), "side": -1.0, "subtitle": "Краснодарский край · основана в 1857 году"},
	]
	for sp in specs:
		var nr := world.nearest_road_point(sp["q"].x, sp["q"].y)
		if float(nr["dist"]) > 80.0:
			continue
		var dir: Vector2 = nr["dir"]
		var normal := Vector2(-dir.y, dir.x) * float(sp["side"])
		var cx := float(nr["x"]) + normal.x * 7.2
		var cz := float(nr["z"]) + normal.y * 7.2
		# не ставим знак в воду / на дом
		var chunk := world.get_chunk_at(cx, cz)
		var mb := MeshBatch.new()
		var steel: Material = world.extra_mats["metal_dark"]
		var face_dir := Vector2(-dir.y, dir.x)  # знак развёрнут к проезжающим
		if float(sp["side"]) < 0.0:
			face_dir = -face_dir
		var yaw_face := atan2(face_dir.x, face_dir.y)  # +Z модели смотрит навстречу движению
		var b := Basis(Vector3.UP, yaw_face)
		var base := Vector3(cx, 0.0, cz)
		# стойки
		for sx in [-2.3, 2.3]:
			mb.add_box_basis(base + b * Vector3(sx, 2.35, 0.0), Vector3(0.22, 4.7, 0.22), b, steel)
			mb.add_box_basis(base + b * Vector3(sx, 0.22, 0.0), Vector3(0.55, 0.44, 0.55), b, world.extra_mats["concrete"])
		# щит
		mb.add_box_basis(base + b * Vector3(0.0, 4.0, 0.0), Vector3(5.6, 1.9, 0.18), b, MatLib.flat_material(Color(0.10, 0.25, 0.20), 0.55))
		mb.add_box_basis(base + b * Vector3(0.0, 4.0, -0.10), Vector3(5.9, 2.15, 0.10), b, world.trim_mats["cream"])
		mb.add_box_basis(base + b * Vector3(0.0, 3.18, 0.06), Vector3(5.2, 0.10, 0.16), b, MatLib.flat_material(Color(0.80, 0.64, 0.28), 0.4, 0.5))
		mb.commit(chunk, "EntranceSignMesh", true)
		var lbl := Label3D.new()
		lbl.text = "ОТРАДНАЯ"
		lbl.font_size = 160
		lbl.pixel_size = 0.0056
		lbl.outline_size = 18
		lbl.modulate = Color(0.98, 0.94, 0.82)
		lbl.outline_modulate = Color(0.04, 0.07, 0.06, 0.9)
		lbl.shaded = false
		lbl.double_sided = true
		lbl.position = base + b * Vector3(0.0, 4.18, 0.105)
		lbl.rotation.y = yaw_face
		chunk.add_child(lbl)
		var lbl2 := Label3D.new()
		lbl2.text = sp["subtitle"]
		lbl2.font_size = 56
		lbl2.pixel_size = 0.0042
		lbl2.outline_size = 10
		lbl2.modulate = Color(0.90, 0.84, 0.68)
		lbl2.outline_modulate = Color(0.04, 0.07, 0.06, 0.85)
		lbl2.shaded = false
		lbl2.double_sided = true
		lbl2.position = base + b * Vector3(0.0, 3.47, 0.105)
		lbl2.rotation.y = yaw_face
		chunk.add_child(lbl2)
		var body := StaticBody3D.new()
		body.name = "EntranceSignCollider"
		body.collision_layer = 1
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(5.6, 4.8, 0.5)
		cs.shape = bx
		cs.transform = Transform3D(b, base + Vector3(0, 2.4, 0))
		body.add_child(cs)
		chunk.add_child(body)
		world.landmarks["entrance_" + str(cx)] = {"x": cx, "z": cz}
