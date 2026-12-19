class_name WorldGround
extends RefCounted
## Земля, вода, парк, поля и подложки районов. Точные вырезы рек через Geometry2D.

const FIELD_RECTS := [
	{"name": "sunflower_south", "rect": [520.0, 530.0, 706.0, 760.0], "crop": "sunflower"},
	{"name": "wheat_south", "rect": [536.0, 800.0, 706.0, 990.0], "crop": "wheat"},
	{"name": "wheat_north", "rect": [312.0, -440.0, 472.0, -160.0], "crop": "wheat"},
]


static func build(world: WorldBuilder) -> void:
	var root := Node3D.new()
	root.name = "Ground"
	world.add_child(root)
	_build_ground_mesh(world, root)
	_build_hills(world, root)
	_build_water(world, root)
	_build_overlays(world, root)
	_build_streams(world, root)


static func add_polygon_flat(mb: MeshBatch, pts: Array, y: float, mat: Material) -> int:
	var pv := PackedVector2Array()
	for p in pts:
		var v := Vector2(float(p[0]), float(p[1]))
		if pv.size() == 0 or pv[pv.size() - 1].distance_to(v) > 0.01:
			pv.append(v)
	if pv.size() > 2 and pv[0].distance_to(pv[pv.size() - 1]) < 0.01:
		pv.remove_at(pv.size() - 1)
	if pv.size() < 3:
		return 0
	var idx := Geometry2D.triangulate_polygon(pv)
	if idx.is_empty():
		return 0
	for i in range(0, idx.size(), 3):
		var a := pv[idx[i]]
		var b := pv[idx[i + 1]]
		var c := pv[idx[i + 2]]
		mb.add_triangle(Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(c.x, y, c.y), mat, Vector3.UP)
	return idx.size() / 3


static func _cell_minus_water(cell: PackedVector2Array, water_bboxes: Array) -> Array:
	# Вырезаем из ячейки все водные полигоны. Возвращает массив простых полигонов.
	var pieces: Array = [cell]
	for wb in water_bboxes:
		var wpoly: PackedVector2Array = wb["poly"]
		if not wb["rect"].intersects(Rect2(cell[0].x, cell[0].y, cell[2].x - cell[0].x, cell[2].y - cell[0].y)):
			continue
		var next: Array = []
		for piece in pieces:
			var res := Geometry2D.clip_polygons(piece, wpoly)
			if res.is_empty():
				continue
			# если вода оказалась целиком внутри куска (получилось отверстие), отбрасываем всю ячейку
			var hole_found := false
			for rp in res:
				if rp.size() < 3:
					continue
				var c := _centroid(rp)
				if Geometry2D.is_point_in_polygon(c, wpoly):
					hole_found = true
					break
			if hole_found:
				next.clear()
				break
			for rp in res:
				if rp.size() >= 3:
					next.append(rp)
		pieces = next
		if pieces.is_empty():
			break
	return pieces


static func _centroid(p: PackedVector2Array) -> Vector2:
	var c := Vector2.ZERO
	for v in p:
		c += v
	return c / float(maxi(1, p.size()))


static func _build_ground_mesh(world: WorldBuilder, root: Node3D) -> void:
	var tex_root := Node3D.new()
	tex_root.name = "Land"
	root.add_child(tex_root)
	# Физическая плоскость земли (верх на y=0)
	var body := StaticBody3D.new()
	body.name = "GroundCollider"
	body.collision_layer = 1
	body.collision_mask = 0
	tex_root.add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(5200.0, 1.0, 5200.0)
	shape.shape = box
	shape.position = Vector3(0.0, -0.5, 0.0)
	body.add_child(shape)
	# Водные полигоны и их bbox
	var water_bboxes: Array = []
	for wp in world.data["water_polygons"]:
		var pp := PackedVector2Array()
		for p in wp["pts"]:
			pp.append(Vector2(float(p[0]), float(p[1])))
		if pp.size() < 3:
			continue
		var mn := Vector2(1e9, 1e9)
		var mx := Vector2(-1e9, -1e9)
		for v in pp:
			mn = mn.min(v)
			mx = mx.max(v)
		water_bboxes.append({"poly": pp, "rect": Rect2(mn, mx - mn)})
	# Внутренняя земля: сетка 8 м с точным вырезанием водоёмов
	var step := 8.0
	var x0 := float(world.bounds["min_x"]) - 12.0
	var z0 := float(world.bounds["min_z"]) - 12.0
	var x1 := float(world.bounds["max_x"]) + 12.0
	var z1 := float(world.bounds["max_z"]) + 12.0
	var mb := MeshBatch.new()
	var land_mat: Material = world.extra_mats["grass"]
	var nx := int(ceil((x1 - x0) / step))
	var nz := int(ceil((z1 - z0) / step))
	for iz in nz:
		var za := z0 + iz * step
		var zb := minf(za + step, z1)
		for ix in nx:
			var xa := x0 + ix * step
			var xb := minf(xa + step, x1)
			var cell := PackedVector2Array([Vector2(xa, za), Vector2(xb, za), Vector2(xb, zb), Vector2(xa, zb)])
			var pieces: Array = [cell]
			for wb in water_bboxes:
				if not wb["rect"].grow(0.05).intersects(Rect2(xa, za, xb - xa, zb - za)):
					continue
				var wpoly: PackedVector2Array = wb["poly"]
				var next: Array = []
				for piece in pieces:
					var res := Geometry2D.clip_polygons(piece, wpoly)
					if res.is_empty():
						continue
					var hole := false
					for rp in res:
						if rp.size() >= 3 and Geometry2D.is_point_in_polygon(_centroid(rp), wpoly):
							hole = true
							break
					if hole:
						next.clear()
						break
					for rp in res:
						if rp.size() >= 3:
							next.append(rp)
				pieces = next
				if pieces.is_empty():
					break
			for piece in pieces:
				var idx := Geometry2D.triangulate_polygon(piece)
				for k in range(0, idx.size(), 3):
					var a: Vector2 = piece[idx[k]]
					var b: Vector2 = piece[idx[k + 1]]
					var c: Vector2 = piece[idx[k + 2]]
					mb.add_triangle(Vector3(a.x, -0.04, a.y), Vector3(b.x, -0.04, b.y), Vector3(c.x, -0.04, c.y), land_mat, Vector3.UP)
	mb.commit(tex_root, "LandMesh", false)
	# Дальняя земля (кольцо вокруг игровой зоны) — 4 больших квада
	var far := MeshBatch.new()
	var far_mat: Material = MatLib.world_material("grass", Color(0.72, 0.86, 0.62), 0.05, 1.0)
	var fx0 := -3400.0
	var fz0 := -3400.0
	var fx1 := 3400.0
	var fz1 := 3400.0
	var fy := -0.09
	far.add_quad(Vector3(fx0, fy, fz0), Vector3(fx1, fy, fz0), Vector3(fx1, fy, z0), Vector3(fx0, fy, z0), far_mat, Vector3.UP)
	far.add_quad(Vector3(fx0, fy, z1), Vector3(fx1, fy, z1), Vector3(fx1, fy, fz1), Vector3(fx0, fy, fz1), far_mat, Vector3.UP)
	far.add_quad(Vector3(fx0, fy, z0), Vector3(x0, fy, z0), Vector3(x0, fy, z1), Vector3(fx0, fy, z1), far_mat, Vector3.UP)
	far.add_quad(Vector3(x1, fy, z0), Vector3(fx1, fy, z0), Vector3(fx1, fy, z1), Vector3(x1, fy, z1), far_mat, Vector3.UP)
	far.commit(tex_root, "FarGround", false)


static func _build_water(world: WorldBuilder, root: Node3D) -> void:
	var water_root := Node3D.new()
	water_root.name = "Water"
	root.add_child(water_root)
	var mb_bank := MeshBatch.new()
	var mb_water := MeshBatch.new()
	var bank_mat: Material = world.extra_mats["sand"]
	var water_mat: Material = MatLib.water_material()
	# рамка мира: вода не должна выходить за края карты (иначе заливает поля/фон за границами)
	var bx0 := float(world.bounds["min_x"]) - 1.5
	var bz0 := float(world.bounds["min_z"]) - 1.5
	var bx1 := float(world.bounds["max_x"]) + 1.5
	var bz1 := float(world.bounds["max_z"]) + 1.5
	var world_rect := PackedVector2Array([
		Vector2(bx0, bz0), Vector2(bx1, bz0), Vector2(bx1, bz1), Vector2(bx0, bz1),
	])
	for wp in world.data["water_polygons"]:
		var pts: Array = wp["pts"]
		if pts.size() < 3:
			continue
		var pv := PackedVector2Array()
		for p in pts:
			pv.append(Vector2(float(p[0]), float(p[1])))
		var polys: Array = [pv]
		# обрезаем по рамке мира
		var clipped := Geometry2D.intersect_polygons(pv, world_rect)
		if not clipped.is_empty():
			polys = clipped
		for poly in polys:
			if poly.size() < 3:
				continue
			var arr: Array = []
			for v in poly:
				arr.append([v.x, v.y])
			add_polygon_flat(mb_water, arr, 0.02, water_mat)
			var offs := Geometry2D.offset_polygon(poly, 1.35, Geometry2D.JOIN_MITER)
			for op in offs:
				if op.size() >= 3:
					var bank_arr: Array = []
					for v in op:
						bank_arr.append([v.x, v.y])
					add_polygon_flat(mb_bank, bank_arr, -0.013, bank_mat)
	# откосы у реки: тонкая полоса глины/песка уже добавлена offset-полигоном
	# отдельные узкие протоки и старицы (без имени) получают более тёмную кромку
	mb_bank.commit(water_root, "RiverBanks", false)
	mb_water.commit(water_root, "WaterSurface", false)


static func _build_hills(world: WorldBuilder, root: Node3D) -> void:
	# Плавные предгорья и холмы вокруг станицы Отрадной (силуэты на горизонте в тумане)
	var hills_root := Node3D.new()
	hills_root.name = "Foothills"
	root.add_child(hills_root)
	var mb := MeshBatch.new()
	var inner_mat: Material = MatLib.world_material("grass", Color(0.46, 0.62, 0.44), 0.02, 1.0)
	var outer_mat: Material = MatLib.world_material("grass", Color(0.38, 0.52, 0.46), 0.015, 1.0)
	var ridge_mat: Material = MatLib.world_material("grass", Color(0.44, 0.52, 0.58), 0.01, 1.0)
	var rings := [
		{"r": 1900.0, "w": 640.0, "h": 54.0, "seg": 72, "phase": 0.4, "mat": inner_mat},
		{"r": 2480.0, "w": 780.0, "h": 110.0, "seg": 80, "phase": 1.9, "mat": outer_mat},
		{"r": 3080.0, "w": 920.0, "h": 175.0, "seg": 88, "phase": 3.7, "mat": ridge_mat},
	]
	for rg in rings:
		var r_mid := float(rg["r"])
		var rw := float(rg["w"])
		var mh := float(rg["h"])
		var seg := int(rg["seg"])
		var ph := float(rg["phase"])
		var mat: Material = rg["mat"]
		var r_in := r_mid - rw * 0.5
		var r_out := r_mid + rw * 0.5
		for i in seg:
			var a0 := TAU * float(i) / float(seg)
			var a1 := TAU * float(i + 1) / float(seg)
			var h0 := mh * (0.50 + 0.28 * sin(a0 * 3.0 + ph) + 0.16 * cos(a0 * 5.0 - ph))
			var h1 := mh * (0.50 + 0.28 * sin(a1 * 3.0 + ph) + 0.16 * cos(a1 * 5.0 - ph))
			if sin(a0) > 0.0:
				h0 *= 1.0 + 0.35 * sin(a0)
			if sin(a1) > 0.0:
				h1 *= 1.0 + 0.35 * sin(a1)
			var p_in0 := Vector3(cos(a0) * r_in, -0.5, sin(a0) * r_in)
			var p_in1 := Vector3(cos(a1) * r_in, -0.5, sin(a1) * r_in)
			var p_top0 := Vector3(cos(a0) * r_mid, h0, sin(a0) * r_mid)
			var p_top1 := Vector3(cos(a1) * r_mid, h1, sin(a1) * r_mid)
			var p_out0 := Vector3(cos(a0) * r_out, -0.5, sin(a0) * r_out)
			var p_out1 := Vector3(cos(a1) * r_out, -0.5, sin(a1) * r_out)
			# внутренний склон лицом к центру станицы
			mb.add_quad(p_in0, p_top0, p_top1, p_in1, mat, Vector3.UP)
			# внешний склон (чтобы с любого ракурса не было щелей)
			mb.add_quad(p_top0, p_out0, p_out1, p_top1, mat, Vector3.UP)
	mb.commit(hills_root, "KubanHills", false)


static func _build_overlays(world: WorldBuilder, root: Node3D) -> void:
	var mb := MeshBatch.new()
	# парк
	var park_mat: Material = world.extra_mats["grass_lawn"]
	for p in world.data["parks"]:
		add_polygon_flat(mb, p["pts"], -0.026, park_mat)
	# луга, спортплощадки, газоны
	for g in world.data["grass"]:
		var k: String = g.get("kind", "grass")
		var mat: Material = park_mat if k in ["grass", "meadow", "garden"] else world.extra_mats["ground"]
		add_polygon_flat(mb, g["pts"], -0.020, mat)
	# леса — слегка затемнённая подложка
	var forest_mat: Material = MatLib.world_material("grass", Color(0.62, 0.78, 0.56), 0.11, 1.0)
	for f in world.data["forests"]:
		add_polygon_flat(mb, f["pts"], -0.015, forest_mat)
	# пляжи и промзона
	for b in world.data["beaches"]:
		add_polygon_flat(mb, b["pts"], -0.010, world.extra_mats["sand"])
	for ind in world.data["industrial"]:
		add_polygon_flat(mb, ind["pts"], -0.008, world.extra_mats["concrete_dark"])
	# поля
	for fld in FIELD_RECTS:
		var r: Array = fld["rect"]
		add_polygon_flat(mb, [[r[0], r[1]], [r[2], r[1]], [r[2], r[3]], [r[0], r[3]]], -0.005, world.extra_mats["soil_field"])
	mb.commit(root, "LandUseOverlays", false)


static func _offset_polyline(pts: Array, dist: float) -> Array:
	var out: Array = []
	var n := pts.size()
	for i in n:
		var prev: Array = pts[maxi(0, i - 1)]
		var next: Array = pts[mini(n - 1, i + 1)]
		var d := Vector2(float(next[0]) - float(prev[0]), float(next[1]) - float(prev[1]))
		if d.length_squared() < 0.0001:
			d = Vector2(1, 0)
		d = d.normalized()
		var left := Vector2(-d.y, d.x)
		out.append([float(pts[i][0]) + left.x * dist, float(pts[i][1]) + left.y * dist])
	return out


static func add_ribbon(mb: MeshBatch, pts: Array, width: float, y: float, mat: Material, normal_up: bool = true) -> void:
	if pts.size() < 2:
		return
	var left := _offset_polyline(pts, width * 0.5)
	var right := _offset_polyline(pts, -width * 0.5)
	for i in range(pts.size() - 1):
		var a := Vector3(left[i][0], y, left[i][1])
		var b := Vector3(right[i][0], y, right[i][1])
		var c := Vector3(right[i + 1][0], y, right[i + 1][1])
		var d := Vector3(left[i + 1][0], y, left[i + 1][1])
		mb.add_quad(a, b, c, d, mat, Vector3.UP)


static func _build_streams(world: WorldBuilder, root: Node3D) -> void:
	# Малые реки/ручьи (Большой Тегинь и др.), для которых в OSM задана линия waterway
	var mb := MeshBatch.new()
	var mb_bank := MeshBatch.new()
	var water_mat: Material = MatLib.water_material()
	var bank_mat: Material = world.extra_mats["sand"]
	for r in world.data["rivers"]:
		if r["name"] == "Уруп":
			continue  # Уруп уже задан полигоном natural=water
		var pts: Array = r["pts"]
		if pts.size() < 2:
			continue
		var w := maxf(5.0, float(r["width"]))
		add_ribbon(mb_bank, pts, w + 2.0, -0.012, bank_mat)
		add_ribbon(mb, pts, w, -0.008, water_mat)
	mb_bank.commit(root, "StreamBanks", false)
	mb.commit(root, "StreamWater", false)
