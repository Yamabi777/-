class_name NavBuilder
extends RefCounted
## Навигационная сетка улиц, площади, парка и храма для NavigationRegion3D / NavigationAgent3D.

const CELL := 9.0
const NAV_MIN_X := -432.0
const NAV_MAX_X := 378.0
const NAV_MIN_Z := -333.0
const NAV_MAX_Z := 1125.0


static func build(world: WorldBuilder, parent: Node3D) -> Dictionary:
	var nx := int(ceil((NAV_MAX_X - NAV_MIN_X) / CELL))
	var nz := int(ceil((NAV_MAX_Z - NAV_MIN_Z) / CELL))
	var grid := PackedByteArray()
	grid.resize(nx * nz)
	grid.fill(0)
	var cell := CELL
	var x0 := NAV_MIN_X
	var z0 := NAV_MIN_Z

	# 1. дороги
	for r in world.data["roads"]:
		var rtype: String = String(r["type"])
		if rtype in ["steps"]:
			continue
		var half := float(r["width"]) * 0.5 + 2.7
		if rtype in ["footway", "path"]:
			half = 1.9
		var pts: Array = r["pts"]
		for i in range(pts.size() - 1):
			var a := Vector2(float(pts[i][0]), float(pts[i][1]))
			var b := Vector2(float(pts[i + 1][0]), float(pts[i + 1][1]))
			_mark_segment(grid, nx, nz, x0, z0, cell, a, b, half)

	# 2. площадь, парк, дворы храма
	_mark_rect(grid, nx, nz, x0, z0, cell, -252.0, -122.0, 276.0, 342.0)
	_mark_rect(grid, nx, nz, x0, z0, cell, -42.0, 48.0, 928.0, 1038.0)
	for p in world.data["parks"]:
		var pv := PackedVector2Array()
		for v in p["pts"]:
			pv.append(Vector2(float(v[0]), float(v[1])))
		if pv.size() < 3:
			continue
		_mark_polygon_cells(grid, nx, nz, x0, z0, cell, pv, 0.0)

	# 3. вычитаем здания
	for bd in world.data["buildings"]:
		var bx := float(bd["cx"])
		var bz := float(bd["cz"])
		var bw := float(bd["w"]) * 0.5 + 0.8
		var bd_h := float(bd["d"]) * 0.5 + 0.8
		var rad := sqrt(bw * bw + bd_h * bd_h)
		var ix0 := clampi(int(floor((bx - rad - x0) / cell)), 0, nx - 1)
		var ix1 := clampi(int(floor((bx + rad - x0) / cell)), 0, nx - 1)
		var iz0 := clampi(int(floor((bz - rad - z0) / cell)), 0, nz - 1)
		var iz1 := clampi(int(floor((bz + rad - z0) / cell)), 0, nz - 1)
		var ang := -float(bd["rot_y"])
		var ca := cos(ang)
		var sa := sin(ang)
		for iz in range(iz0, iz1 + 1):
			var cz := z0 + (float(iz) + 0.5) * cell
			for ix in range(ix0, ix1 + 1):
				if grid[iz * nx + ix] == 0:
					continue
				var cx := x0 + (float(ix) + 0.5) * cell
				var dx := cx - bx
				var dz := cz - bz
				var lx := dx * ca - dz * sa
				var lz := dx * sa + dz * ca
				if absf(lx) < bw and absf(lz) < bd_h:
					grid[iz * nx + ix] = 0

	# 4. вычитаем воду
	for wp in world.data["water_polygons"]:
		var pv := PackedVector2Array()
		for v in wp["pts"]:
			pv.append(Vector2(float(v[0]), float(v[1])))
		if pv.size() < 3:
			continue
		_block_polygon_cells(grid, nx, nz, x0, z0, cell, pv, 2.2)

	# 4b. вычитаем крупные объекты площади (фонтан, сцена, памятники, стела)
	_block_landmark_obstacles(world, grid, nx, nz, x0, z0, cell)

	# 5. полигоны навмеша
	var verts := PackedVector3Array()
	var vmap := {}
	var polys: Array = PackedInt32Array()
	var spots: Array = []
	var quad := PackedInt32Array()
	for iz in nz:
		for ix in nx:
			if grid[iz * nx + ix] == 0:
				continue
			var cx := x0 + (float(ix) + 0.5) * cell
			var cz := z0 + (float(iz) + 0.5) * cell
			spots.append(Vector3(cx, 0.06, cz))
			var v00 := _vertex(verts, vmap, Vector3(x0 + float(ix) * cell, 0.06, z0 + float(iz) * cell))
			var v10 := _vertex(verts, vmap, Vector3(x0 + float(ix + 1) * cell, 0.06, z0 + float(iz) * cell))
			var v11 := _vertex(verts, vmap, Vector3(x0 + float(ix + 1) * cell, 0.06, z0 + float(iz + 1) * cell))
			var v01 := _vertex(verts, vmap, Vector3(x0 + float(ix) * cell, 0.06, z0 + float(iz + 1) * cell))
			quad = PackedInt32Array([v00, v10, v11, v01])
			polys.append_array(quad)

	var nm := NavigationMesh.new()
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	nm.agent_radius = 0.5
	nm.agent_height = 1.8
	nm.agent_max_climb = 0.4
	nm.set_vertices(verts)
	# poly_count берём из количества квадов
	var n_polys := int(polys.size() / 4)
	for pi in n_polys:
		var poly := PackedInt32Array([polys[pi * 4], polys[pi * 4 + 1], polys[pi * 4 + 2], polys[pi * 4 + 3]])
		nm.add_polygon(poly)

	var region := NavigationRegion3D.new()
	region.name = "NavigationRegion3D"
	region.navigation_mesh = nm
	parent.add_child(region)
	return {"region": region, "navmesh": nm, "spots": spots, "cell": cell, "vertices": verts.size(), "polygons": n_polys}


static func _block_landmark_obstacles(world: WorldBuilder, grid: PackedByteArray, nx: int, nz: int, x0: float, z0: float, cell: float) -> void:
	if world.landmarks.has("fountain"):
		var ft: Dictionary = world.landmarks["fountain"]
		_block_circle_cells(grid, nx, nz, x0, z0, cell, float(ft["x"]), float(ft["z"]), 3.6)
	if world.landmarks.has("square"):
		var sq: Dictionary = world.landmarks["square"]
		var bs = sq.get("bandstand", [-188.0, 314.5])
		if bs is Array and bs.size() >= 2:
			_block_circle_cells(grid, nx, nz, x0, z0, cell, float(bs[0]), float(bs[1]), 3.0)
		var mon = sq.get("monument", [-222.0, 307.0])
		if mon is Array and mon.size() >= 2:
			_block_circle_cells(grid, nx, nz, x0, z0, cell, float(mon[0]), float(mon[1]), 2.6)
	if world.landmarks.has("war_memorial"):
		var wm: Dictionary = world.landmarks["war_memorial"]
		_block_circle_cells(grid, nx, nz, x0, z0, cell, float(wm["x"]), float(wm["z"]), 3.0)
	if world.landmarks.has("stele"):
		var st: Dictionary = world.landmarks["stele"]
		_block_circle_cells(grid, nx, nz, x0, z0, cell, float(st["x"]), float(st["z"]), 2.6)
	if world.landmarks.has("park_zone"):
		var pz: Dictionary = world.landmarks["park_zone"]
		for b in pz.get("blocks", []):
			_block_circle_cells(grid, nx, nz, x0, z0, cell, float(b[0]), float(b[1]), float(b[2]))


static func _block_circle_cells(grid: PackedByteArray, nx: int, nz: int, x0: float, z0: float, cell: float, cx: float, cz: float, radius: float) -> void:
	var ix0 := clampi(int(floor((cx - radius - x0) / cell)), 0, nx - 1)
	var ix1 := clampi(int(floor((cx + radius - x0) / cell)), 0, nx - 1)
	var iz0 := clampi(int(floor((cz - radius - z0) / cell)), 0, nz - 1)
	var iz1 := clampi(int(floor((cz + radius - z0) / cell)), 0, nz - 1)
	for iz in range(iz0, iz1 + 1):
		var qz0 := z0 + float(iz) * cell
		var qz1 := qz0 + cell
		for ix in range(ix0, ix1 + 1):
			if grid[iz * nx + ix] == 0:
				continue
			var qx0 := x0 + float(ix) * cell
			var qx1 := qx0 + cell
			var nx_ := clampf(cx, qx0, qx1)
			var nz_ := clampf(cz, qz0, qz1)
			var ddx := nx_ - cx
			var ddz := nz_ - cz
			if ddx * ddx + ddz * ddz <= radius * radius:
				grid[iz * nx + ix] = 0


static func _vertex(verts: PackedVector3Array, vmap: Dictionary, p: Vector3) -> int:
	var key := "%d_%d" % [int(round(p.x * 10.0)), int(round(p.z * 10.0))]
	if vmap.has(key):
		return int(vmap[key])
	var idx := verts.size()
	verts.append(p)
	vmap[key] = idx
	return idx


static func _mark_segment(grid: PackedByteArray, nx: int, nz: int, x0: float, z0: float, cell: float, a: Vector2, b: Vector2, half: float) -> void:
	var minx := minf(a.x, b.x) - half
	var maxx := maxf(a.x, b.x) + half
	var minz := minf(a.y, b.y) - half
	var maxz := maxf(a.y, b.y) + half
	var ix0 := clampi(int(floor((minx - x0) / cell)), 0, nx - 1)
	var ix1 := clampi(int(floor((maxx - x0) / cell)), 0, nx - 1)
	var iz0 := clampi(int(floor((minz - z0) / cell)), 0, nz - 1)
	var iz1 := clampi(int(floor((maxz - z0) / cell)), 0, nz - 1)
	var ab := b - a
	var l2 := ab.length_squared()
	for iz in range(iz0, iz1 + 1):
		var cz := z0 + (float(iz) + 0.5) * cell
		for ix in range(ix0, ix1 + 1):
			var cx := x0 + (float(ix) + 0.5) * cell
			var t := 0.0
			if l2 > 0.001:
				t = clampf(((cx - a.x) * ab.x + (cz - a.y) * ab.y) / l2, 0.0, 1.0)
			var px := a.x + ab.x * t
			var pz := a.y + ab.y * t
			var d2 := (cx - px) * (cx - px) + (cz - pz) * (cz - pz)
			if d2 <= half * half:
				grid[iz * nx + ix] = 1


static func _mark_rect(grid: PackedByteArray, nx: int, nz: int, x0: float, z0: float, cell: float, rx0: float, rx1: float, rz0: float, rz1: float) -> void:
	var ix0 := clampi(int(floor((rx0 - x0) / cell)), 0, nx - 1)
	var ix1 := clampi(int(floor((rx1 - x0) / cell)), 0, nx - 1)
	var iz0 := clampi(int(floor((rz0 - z0) / cell)), 0, nz - 1)
	var iz1 := clampi(int(floor((rz1 - z0) / cell)), 0, nz - 1)
	for iz in range(iz0, iz1 + 1):
		var cz := z0 + (float(iz) + 0.5) * cell
		for ix in range(ix0, ix1 + 1):
			var cx := x0 + (float(ix) + 0.5) * cell
			if cx >= rx0 and cx <= rx1 and cz >= rz0 and cz <= rz1:
				grid[iz * nx + ix] = 1


static func _mark_polygon_cells(grid: PackedByteArray, nx: int, nz: int, x0: float, z0: float, cell: float, pv: PackedVector2Array, _margin: float) -> void:
	var minx := 1.0e9
	var minz := 1.0e9
	var maxx := -1.0e9
	var maxz := -1.0e9
	for p in pv:
		minx = minf(minx, p.x)
		maxx = maxf(maxx, p.x)
		minz = minf(minz, p.y)
		maxz = maxf(maxz, p.y)
	var ix0 := clampi(int(floor((minx - x0) / cell)), 0, nx - 1)
	var ix1 := clampi(int(floor((maxx - x0) / cell)), 0, nx - 1)
	var iz0 := clampi(int(floor((minz - z0) / cell)), 0, nz - 1)
	var iz1 := clampi(int(floor((maxz - z0) / cell)), 0, nz - 1)
	for iz in range(iz0, iz1 + 1):
		var cz := z0 + (float(iz) + 0.5) * cell
		for ix in range(ix0, ix1 + 1):
			var cx := x0 + (float(ix) + 0.5) * cell
			if Geometry2D.is_point_in_polygon(Vector2(cx, cz), pv):
				grid[iz * nx + ix] = 1


static func _block_polygon_cells(grid: PackedByteArray, nx: int, nz: int, x0: float, z0: float, cell: float, pv: PackedVector2Array, margin: float) -> void:
	var minx := 1.0e9
	var minz := 1.0e9
	var maxx := -1.0e9
	var maxz := -1.0e9
	for p in pv:
		minx = minf(minx, p.x)
		maxx = maxf(maxx, p.x)
		minz = minf(minz, p.y)
		maxz = maxf(maxz, p.y)
	var ix0 := clampi(int(floor((minx - margin - x0) / cell)), 0, nx - 1)
	var ix1 := clampi(int(floor((maxx + margin - x0) / cell)), 0, nx - 1)
	var iz0 := clampi(int(floor((minz - margin - z0) / cell)), 0, nz - 1)
	var iz1 := clampi(int(floor((maxz + margin - z0) / cell)), 0, nz - 1)
	var n := pv.size()
	for iz in range(iz0, iz1 + 1):
		var cz := z0 + (float(iz) + 0.5) * cell
		for ix in range(ix0, ix1 + 1):
			if grid[iz * nx + ix] == 0:
				continue
			var c := Vector2(x0 + (float(ix) + 0.5) * cell, cz)
			if Geometry2D.is_point_in_polygon(c, pv):
				grid[iz * nx + ix] = 0
				continue
			for i in n:
				var a := pv[i]
				var b := pv[(i + 1) % n]
				if _dist_point_seg(c, a, b) < margin:
					grid[iz * nx + ix] = 0
					break


static func _dist_point_seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	var t := 0.0
	if l2 > 0.0001:
		t = clampf(((p.x - a.x) * ab.x + (p.y - a.y) * ab.y) / l2, 0.0, 1.0)
	var q := a + ab * t
	return p.distance_to(q)


static func nearest_spot(spots: Array, pos: Vector3, radius: float, rng: RandomNumberGenerator) -> Vector3:
	var best := Vector3.ZERO
	var found := false
	var best_d := 1.0e12
	for i in 14:
		var idx := rng.randi_range(0, spots.size() - 1)
		var p: Vector3 = spots[idx]
		var d := Vector2(p.x - pos.x, p.z - pos.z).length()
		if d <= radius and d < best_d:
			best_d = d
			best = p
			found = true
	if found:
		return best
	# детерминированный запасной вариант — ближайшая точка
	for i in spots.size():
		var p2: Vector3 = spots[i]
		var d2 := Vector2(p2.x - pos.x, p2.z - pos.z).length()
		if d2 <= radius * 1.8 and d2 < best_d:
			best_d = d2
			best = p2
			found = true
	if found:
		return best
	var mid: Vector3 = spots[spots.size() / 2]
	return mid
