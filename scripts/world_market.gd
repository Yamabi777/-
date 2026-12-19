class_name WorldMarket
extends RefCounted
## Центральный рынок у западной границы карты: 10 торговых мест, вывески, ворота и коллизии.


static func build(world: WorldBuilder) -> void:
	var x0 := -892.0
	var x1 := -838.0
	var z0 := 436.0
	var z1 := 518.0
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	var root := Node3D.new()
	root.name = "CentralMarket"
	var chunk := world.get_chunk_at(cx, cz)
	chunk.add_child(root)
	var mb := MeshBatch.new()
	# мощение и центральная аллея
	WorldGround.add_polygon_flat(mb, [[x0, z0], [x1, z0], [x1, z1], [x0, z1]], 0.046, world.extra_mats["paving"])
	WorldGround.add_polygon_flat(mb, [[cx - 4.2, z0 + 2.0], [cx + 4.2, z0 + 2.0], [cx + 4.2, z1 - 2.0], [cx - 4.2, z1 - 2.0]], 0.050, world.extra_mats["paving_red"])
	# дорожка к улице с востока
	WorldGround.add_polygon_flat(mb, [[x1, cz - 2.8], [x1 + 15.0, cz - 2.8], [x1 + 15.0, cz + 2.8], [x1, cz + 2.8]], 0.049, world.extra_mats["paving"])
	# бордюр по периметру
	for edge in [[Vector2(x0, z0), Vector2(x1, z0)], [Vector2(x1, z0), Vector2(x1, z1)], [Vector2(x1, z1), Vector2(x0, z1)], [Vector2(x0, z1), Vector2(x0, z0)]]:
		mb.add_beam(Vector3(edge[0].x, 0.055, edge[0].y), Vector3(edge[1].x, 0.055, edge[1].y), 0.32, 0.16, world.extra_mats["curb"])
	var names := ["ОВОЩИ", "ФРУКТЫ", "МОЛОКО", "МЁД", "МЯСО", "РЫБА", "ХЛЕБ", "ЗЕЛЕНЬ", "СУВЕНИРЫ", "СЕМЕНА"]
	var rows_z := [448.0, 463.0, 478.0, 493.0, 507.0]
	var counters: Array = []
	var idx := 0
	for iz in rows_z.size():
		# западный ряд (лицом на восток)
		_stall(world, mb, root, cx - 12.2, rows_z[iz], 1.0, names[idx], idx, counters)
		idx += 1
		# восточный ряд (лицом на запад)
		_stall(world, mb, root, cx + 12.2, rows_z[iz], -1.0, names[idx], idx, counters)
		idx += 1
	# ворота рынка с восточной стороны
	var gate_x := x1 + 0.5
	for sz in [-2.9, 2.9]:
		mb.add_box(Vector3(gate_x, 1.95, cz + sz), Vector3(0.55, 3.9, 0.55), world.trim_mats["cream"])
		mb.add_box(Vector3(gate_x, 0.28, cz + sz), Vector3(0.85, 0.56, 0.85), world.extra_mats["concrete"])
		mb.add_box(Vector3(gate_x, 3.98, cz + sz), Vector3(0.72, 0.16, 0.72), world.extra_mats["concrete_dark"])
	mb.add_box(Vector3(gate_x, 3.55, cz), Vector3(0.28, 0.26, 6.5), world.trim_mats["cream"])
	mb.add_box(Vector3(gate_x + 0.05, 3.95, cz), Vector3(0.18, 1.15, 6.0), MatLib.flat_material(Color(0.12, 0.28, 0.22), 0.55))
	mb.add_box(Vector3(gate_x + 0.05, 4.62, cz), Vector3(0.26, 0.18, 7.2), world.roof_mats["metal_green"])
	# урны и лавки
	for s in [-1.0, 1.0]:
		WorldLandmarks._add_bench(world, mb, Vector3(cx, 0.0, cz + s * 19.0), PI * 0.5 if s < 0 else -PI * 0.5, Color(0.36, 0.25, 0.16))
	WorldLandmarks._add_bin(world, mb, Vector3(cx - 3.6, 0.0, z0 + 6.0))
	WorldLandmarks._add_bin(world, mb, Vector3(cx + 3.6, 0.0, z1 - 6.0))
	mb.commit(root, "MarketGeometry", true)
	# вывеска на воротах (лицом на восток)
	var lbl := Label3D.new()
	lbl.text = "ЦЕНТРАЛЬНЫЙ РЫНОК"
	lbl.font_size = 110
	lbl.pixel_size = 0.0040
	lbl.outline_size = 10
	lbl.modulate = Color(0.98, 0.93, 0.78)
	lbl.outline_modulate = Color(0.04, 0.06, 0.05, 0.9)
	lbl.shaded = false
	lbl.double_sided = true
	lbl.position = Vector3(gate_x + 0.16, 3.95, cz)
	lbl.rotation.y = PI * 0.5
	root.add_child(lbl)
	# фонари
	for lp in [[-888.0, 441.0], [-842.0, 441.0], [-888.0, 513.0], [-842.0, 513.0]]:
		world.street_lights_positions.append({"x": lp[0], "z": lp[1], "height": 5.4, "arm_yaw": 0.0, "kind": "market"})
	# коллизии прилавков и ворот
	var body := StaticBody3D.new()
	body.name = "MarketColliders"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	for c in counters:
		_add_box(body, c["p"], c["s"])
	for sz in [-2.9, 2.9]:
		_add_box(body, Vector3(gate_x, 2.0, cz + sz), Vector3(0.7, 4.0, 0.7))
	world.landmarks["market"] = {"x": cx, "z": cz}


static func _stall(world: WorldBuilder, mb: MeshBatch, root: Node3D, sx: float, sz: float, facing_x: float, title: String, idx: int, counters: Array) -> void:
	var wood_cols := [Color(0.42, 0.32, 0.22), Color(0.26, 0.38, 0.46), Color(0.34, 0.46, 0.34), Color(0.52, 0.34, 0.25)]
	var paint_cols := [Color(0.20, 0.36, 0.50), Color(0.30, 0.48, 0.36), Color(0.55, 0.24, 0.22), Color(0.48, 0.40, 0.24)]
	var roof_cols := ["metal_blue", "metal_green", "metal_red", "metal_brown"]
	var wood: Material = MatLib.flat_material(wood_cols[idx % 4].lightened(0.15), 0.82)
	var wood_dark: Material = MatLib.flat_material(wood_cols[idx % 4].darkened(0.2), 0.85)
	var paint: Material = MatLib.flat_material(paint_cols[idx % 4], 0.72)
	var roof: Material = world.roof_mats[roof_cols[idx % 4]]
	var metal: Material = world.extra_mats["metal_dark"]
	# прилавок и навес
	mb.add_box(Vector3(sx + facing_x * 1.08, 0.54, sz), Vector3(0.72, 1.08, 4.25), paint)
	mb.add_box(Vector3(sx + facing_x * 1.10, 1.12, sz), Vector3(1.02, 0.085, 4.38), wood, 0.0, 0.0, 0.0)
	mb.add_box(Vector3(sx + facing_x * 1.08, 0.50, sz), Vector3(0.76, 0.09, 4.28), wood_dark)
	# задняя стенка с полками
	mb.add_box(Vector3(sx - facing_x * 1.35, 1.16, sz), Vector3(0.16, 2.25, 4.25), wood_dark)
	for py in [0.65, 1.25, 1.85]:
		mb.add_box(Vector3(sx - facing_x * 1.12, py, sz), Vector3(0.55, 0.065, 4.05), wood)
	# столбы и крыша
	for dz in [-2.05, 2.05]:
		for dx in [-1.42, 1.42]:
			mb.add_prism(Vector2(sx + dx, sz + dz), Vector2(0.065, 0.065), 0.0, 2.62 if dx * facing_x < 0 else 2.42, 6, metal, 0.8, 0.0, true, false)
	mb.add_box(Vector3(sx, 2.61, sz), Vector3(3.55, 0.11, 4.65), roof, 0.0, 0.0, -0.07 * facing_x)
	mb.add_box(Vector3(sx, 2.86, sz), Vector3(3.2, 0.09, 4.5), roof, 0.0, 0.0, -0.07 * facing_x)
	# вывеска над прилавком
	mb.add_box(Vector3(sx + facing_x * 1.46, 2.22, sz), Vector3(0.08, 0.50, 3.15), MatLib.flat_material(paint_cols[idx % 4].darkened(0.25), 0.65))
	var lbl := Label3D.new()
	lbl.text = title
	lbl.font_size = 80
	lbl.pixel_size = 0.0034
	lbl.outline_size = 8
	lbl.modulate = Color(0.99, 0.94, 0.80)
	lbl.outline_modulate = Color(0.05, 0.06, 0.06, 0.9)
	lbl.shaded = false
	lbl.double_sided = true
	lbl.position = Vector3(sx + facing_x * 1.52, 2.22, sz)
	lbl.rotation.y = PI * 0.5 * facing_x
	root.add_child(lbl)
	# товары в ящиках на прилавке
	var goods := [
		[Color(0.78, 0.16, 0.12), Color(0.70, 0.12, 0.10)],
		[Color(0.86, 0.62, 0.12), Color(0.78, 0.48, 0.10)],
		[Color(0.28, 0.56, 0.20), Color(0.42, 0.66, 0.24)],
		[Color(0.62, 0.34, 0.16), Color(0.52, 0.42, 0.22)],
		[Color(0.50, 0.22, 0.46), Color(0.40, 0.18, 0.38)],
	]
	for k in 4:
		var gz := sz - 1.45 + float(k) * 0.97
		var gx := sx + facing_x * 1.10
		# ящик
		mb.add_box(Vector3(gx, 1.25, gz), Vector3(0.72, 0.24, 0.80), wood_dark)
		var gcol: Color = goods[idx % goods.size()][k % 2]
		var gm := MatLib.flat_material(gcol, 0.72)
		var n := 4 + (idx + k) % 3
		for j in n:
			var ox := gx - facing_x * 0.10 + float(j % 3) * 0.13 * facing_x - 0.13 * facing_x
			var oz := gz - 0.28 + float((j * 5 + idx) % 8) * 0.08
			mb.add_box(Vector3(ox, 1.43 + (j % 2) * 0.045, oz), Vector3(0.17, 0.14, 0.20), gm, 0.0, 0.0, 0.15 * (j % 3 - 1))
	# товары на полках сзади
	for py in [0.76, 1.36, 1.96]:
		for k in 3:
			var gz2 := sz - 1.25 + float(k) * 1.25
			var mat_col: Material = MatLib.flat_material(goods[(idx + k) % goods.size()][0], 0.5)
			mb.add_prism(Vector2(sx - facing_x * 1.08, gz2), Vector2(0.16, 0.16), py + 0.035, py + 0.44, 8, mat_col, 0.85, 0.0, true, true)
			mb.add_prism(Vector2(sx - facing_x * 1.08 + 0.05, gz2 + 0.34), Vector2(0.13, 0.13), py + 0.035, py + 0.34, 8, MatLib.flat_material(goods[(idx + k + 2) % goods.size()][1], 0.55), 0.88, 0.0, true, true)
	counters.append({"p": Vector3(sx + facing_x * 1.08, 0.62, sz), "s": Vector3(0.8, 1.24, 4.3)})


static func _add_box(body: StaticBody3D, pos: Vector3, size: Vector3, rot_y: float = 0.0) -> void:
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	cs.transform = Transform3D(Basis(Vector3.UP, rot_y), pos)
	body.add_child(cs)
