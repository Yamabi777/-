class_name WorldNature
extends RefCounted
## Деревья (MultiMeshInstance3D), кусты, многолетние насаждения, придорожные аллеи и лесополосы.
## Геометрия крон — карточки листвы с альфа-отсечением; стволы — гранёные лофты.


static func build(world: WorldBuilder) -> void:
	var grids := _build_grids(world)
	var tree_meshes := _make_tree_meshes()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1857
	var trees: Dictionary = {}
	var bush_meshes := _make_bush_meshes()
	var bushes: Dictionary = {}
	# ---------- леса из OSM ----------
	for f in world.data["forests"]:
		var pts: Array = f["pts"]
		if pts.size() < 3:
			continue
		var area := absf(_poly_area(pts))
		if area < 160.0:
			continue
		var n := clampi(int(area / 62.0), 2, 210)
		var bbox := _poly_bbox(pts)
		var placed := 0
		var tries := 0
		while placed < n and tries < n * 9:
			tries += 1
			var x := rng.randf_range(bbox[0], bbox[2])
			var z := rng.randf_range(bbox[1], bbox[3])
			if not _in_poly(x, z, pts):
				continue
			if _blocked(grids, "scatter", x, z):
				continue
			var sp := _pick_species(rng, true)
			_add_instance(trees, world, sp, x, z, rng.randf_range(0.82, 1.24), rng.randf() * TAU)
			placed += 1
	# ---------- парк ----------
	for pk in world.data["parks"]:
		var pts: Array = pk["pts"]
		var area := absf(_poly_area(pts))
		var bbox := _poly_bbox(pts)
		var n := clampi(int(area / 150.0), 40, 320)
		var placed := 0
		var tries := 0
		while placed < n and tries < n * 12:
			tries += 1
			var x := rng.randf_range(bbox[0], bbox[2])
			var z := rng.randf_range(bbox[1], bbox[3])
			if not _in_poly(x, z, pts) or _blocked(grids, "scatter", x, z):
				continue
			if _near_landmark(x, z, 11.0):
				continue
			var sp := _pick_species(rng, false, "park")
			# масштаб и поворот вытягиваются всегда, а дерево в поляне ёлки просто не ставится —
			# так раскладка остальных деревьев и придорожных посадок не зависит от расчистки поляны
			var scl := rng.randf_range(0.88, 1.28)
			var rot := rng.randf() * TAU
			if not _in_park_clearing(x, z):
				_add_instance(trees, world, sp, x, z, scl, rot)
			placed += 1
		# кусты в парке
		var nb := clampi(int(area / 320.0), 15, 260)
		placed = 0
		tries = 0
		while placed < nb and tries < nb * 12:
			tries += 1
			var x := rng.randf_range(bbox[0], bbox[2])
			var z := rng.randf_range(bbox[1], bbox[3])
			if not _in_poly(x, z, pts) or _blocked(grids, "hard", x, z) or _near_landmark(x, z, 7.0):
				continue
			var bscl := rng.randf_range(0.75, 1.3)
			var brot := rng.randf() * TAU
			if not _in_park_clearing(x, z):
				_add_bush(bushes, world, x, z, bscl, brot)
			placed += 1
	# ---------- придорожные деревья ----------
	for r in world.data["roads"]:
		var hw: String = r["type"]
		if hw not in ["tertiary", "residential", "unclassified", "pedestrian"]:
			continue
		if bool(r["bridge"]):
			continue
		var pts: Array = r["pts"]
		var width := float(r["width"])
		for i in range(pts.size() - 1):
			var a := Vector2(float(pts[i][0]), float(pts[i][1]))
			var b := Vector2(float(pts[i + 1][0]), float(pts[i + 1][1]))
			var L := a.distance_to(b)
			if L < 8.0:
				continue
			var dir := (b - a) / L
			var normal := Vector2(-dir.y, dir.x)
			var s := 10.0 + rng.randf_range(0.0, 5.0)
			while s < L - 5.0:
				var base := a + dir * s
				for side in [-1.0, 1.0]:
					if rng.randf() < 0.16:
						continue
					var off := width * 0.5 + 2.7 + (1.2 if hw == "tertiary" else 0.3)
					var x: float = base.x + normal.x * off * side
					var z: float = base.y + normal.y * off * side
					if x < float(world.bounds["min_x"]) + 8.0 or x > float(world.bounds["max_x"]) - 8.0 or z < float(world.bounds["min_z"]) + 8.0 or z > float(world.bounds["max_z"]) - 8.0:
						continue
					if _blocked(grids, "hard", x, z):
						continue
					if _in_cleared_zone(x, z):
						continue
					# не сажаем прямо перед входом в дом с интерьером
					if _near_door(world, x, z, 4.0):
						continue
					var sp := _pick_species(rng, false, "street")
					_add_instance(trees, world, sp, x, z, rng.randf_range(0.78, 1.12), rng.randf() * TAU)
				s += rng.randf_range(22.0, 32.0)
	# ---------- церковный двор ----------
	var church_trees := [
		[-23.0, 946.0, "acacia"], [-14.0, 945.0, "walnut"], [15.0, 946.0, "poplar"], [26.0, 948.0, "acacia"],
		[32.0, 958.0, "fir"], [32.0, 1008.0, "walnut"], [24.0, 1017.0, "poplar"], [-23.0, 1016.0, "walnut"],
		[-27.0, 1004.0, "fir"], [-27.0, 962.0, "poplar"], [-21.0, 986.0, "acacia"],
	]
	for ct in church_trees:
		_add_instance(trees, world, ct[2], float(ct[0]), float(ct[1]), 0.88 + rng.randf_range(0.0, 0.22), rng.randf() * TAU)
		if rng.randf() < 0.7:
			_add_bush(bushes, world, float(ct[0]) + rng.randf_range(1.5, 2.5), float(ct[1]) + rng.randf_range(-1.0, 1.0), rng.randf_range(0.7, 1.0), rng.randf() * TAU)
	# ---------- лесополоса по краю карты ----------
	var exits := _find_road_exits(world)
	var belt_meshes_mix := ["poplar", "poplar", "fir", "acacia", "walnut", "poplar"]
	var bx0 := float(world.bounds["min_x"])
	var bx1 := float(world.bounds["max_x"])
	var bz0 := float(world.bounds["min_z"])
	var bz1 := float(world.bounds["max_z"])
	# север и юг
	for side_z in [bz0, bz1]:
		var x := bx0 - 55.0
		while x < bx1 + 55.0:
			for depth in 2:
				var px := x + rng.randf_range(-2.5, 2.5) + float(depth) * 4.0
				var pz: float = side_z + (-1.0 if side_z == bz0 else 1.0) * rng.randf_range(7.0 + float(depth) * 14.0, 22.0 + float(depth) * 24.0)
				if _belt_ok(world, px, pz, exits):
					var sp: String = belt_meshes_mix[rng.randi() % belt_meshes_mix.size()]
					_add_instance(trees, world, sp, px, pz, rng.randf_range(1.05, 1.5), rng.randf() * TAU, -0.025)
			x += rng.randf_range(4.6, 7.0)
	# запад и восток
	for side_x in [bx0, bx1]:
		var z := bz0 - 30.0
		while z < bz1 + 30.0:
			for depth in 2:
				var px: float = side_x + (-1.0 if side_x == bx0 else 1.0) * rng.randf_range(7.0 + float(depth) * 14.0, 22.0 + float(depth) * 24.0)
				var pz := z + rng.randf_range(-2.5, 2.5) + float(depth) * 4.0
				if _belt_ok(world, px, pz, exits):
					var sp: String = belt_meshes_mix[rng.randi() % belt_meshes_mix.size()]
					_add_instance(trees, world, sp, px, pz, rng.randf_range(1.05, 1.5), rng.randf() * TAU, -0.025)
			z += rng.randf_range(4.6, 7.0)
	# ---------- коммит MultiMesh деревьев ----------
	_commit_multimeshes(world, trees, tree_meshes, "Trees", 0.0, true, false)
	_commit_multimeshes(world, bushes, bush_meshes, "Bushes", 0.0, true, true)
	# ---------- трава, поля и дальние холмы ----------
	WorldFields.build(world, grids)


static func _make_card_surface(mesh: ArrayMesh, cards: Array, mat: Material) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for c in cards:
		var center: Vector3 = c[0]
		var w: float = c[1]
		var h: float = c[2]
		var yaw: float = c[3]
		var tiltx: float = c[4]
		var tiltz: float = c[5]
		var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tiltx) * Basis(Vector3.BACK, tiltz)
		var hw := w * 0.5
		var hh := h * 0.5
		var base := v.size()
		v.append(center + b * Vector3(-hw, -hh, 0))
		v.append(center + b * Vector3(hw, -hh, 0))
		v.append(center + b * Vector3(hw, hh, 0))
		v.append(center + b * Vector3(-hw, hh, 0))
		var nn := (Vector3.UP * 0.72 + (b * Vector3(0, 0, 1)) * 0.35 + Vector3(center.x * 0.06, 0, center.z * 0.06)).normalized()
		for k in 4:
			n.append(nn)
		uv.append(Vector2(0, 1)); uv.append(Vector2(1, 1)); uv.append(Vector2(1, 0)); uv.append(Vector2(0, 0))
		idx.append(base); idx.append(base + 1); idx.append(base + 2)
		idx.append(base); idx.append(base + 2); idx.append(base + 3)
	ProcMesh._add_surface(mesh, v, n, uv, idx, mat)


static func _append_trunk(mesh: ArrayMesh, rings: Array, sides: int, mat: Material) -> void:
	var trunk := ProcMesh.loft(rings, sides, null, 1.0, false, false)
	if trunk.get_surface_count() == 0:
		return
	var arr := trunk.surface_get_arrays(0)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat)


static func _make_tree_meshes() -> Dictionary:
	var bark: Material = MatLib.local_material("bark", Color(0.80, 0.72, 0.62), 1.4, 0.98)
	var bark_dark: Material = MatLib.local_material("bark", Color(0.56, 0.50, 0.44), 1.4, 0.98)
	# Побелка нижних стволов — фирменная деталь улиц станицы Отрадной (по Google Street View)
	var whitewash: Material = MatLib.local_material("plaster", Color(0.92, 0.91, 0.87), 1.2, 0.96)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	var out: Dictionary = {}
	# --- Тополь пирамидальный ---
	var m := ArrayMesh.new()
	_append_trunk(m, [[0.0, 0.242, 0.242], [1.15, 0.222, 0.222]], 6, whitewash)
	_append_trunk(m, [[1.15, 0.22, 0.22], [2.2, 0.20, 0.20], [5.8, 0.13, 0.13], [9.0, 0.04, 0.04]], 6, bark)
	var cards: Array = []
	for i in 11:
		var t := float(i) / 10.0
		var yy := 3.2 + t * 6.6
		var rad := sin(t * PI) * 0.62 + 0.18
		var a := float(i) * 2.39996
		cards.append([Vector3(cos(a) * rad, yy, sin(a) * rad), 2.55 - t * 0.9, 3.2 - t * 0.7, a + PI * 0.5, rng.randf_range(-0.12, 0.12), rng.randf_range(-0.12, 0.12)])
	_make_card_surface(m, cards, MatLib.foliage_material("leaf_poplar", Color(0.96, 1.0, 0.9)))
	out["poplar"] = {"mesh": m, "height": 10.6}
	# --- Акация / софора ---
	m = ArrayMesh.new()
	_append_trunk(m, [[0.0, 0.282, 0.282], [1.15, 0.242, 0.242]], 6, whitewash)
	_append_trunk(m, [[1.15, 0.24, 0.24], [1.8, 0.22, 0.22], [4.2, 0.16, 0.16], [5.6, 0.07, 0.07]], 6, bark_dark)
	cards = []
	for i in 11:
		var a := float(i) * 2.39996 + 0.3
		var rad := 0.7 + float(i % 3) * 0.85
		var yy := 4.9 + float(i % 4) * 0.42 - (rad * 0.22)
		cards.append([Vector3(cos(a) * rad, yy, sin(a) * rad), 3.5 + rng.randf_range(-0.3, 0.4), 2.5 + rng.randf_range(-0.2, 0.3), a, rng.randf_range(-0.35, 0.35), rng.randf_range(-0.2, 0.2)])
	_make_card_surface(m, cards, MatLib.foliage_material("leaf_acacia", Color(0.94, 1.0, 0.86)))
	out["acacia"] = {"mesh": m, "height": 7.4}
	# --- Орех ---
	m = ArrayMesh.new()
	_append_trunk(m, [[0.0, 0.322, 0.322], [1.15, 0.282, 0.282]], 7, whitewash)
	_append_trunk(m, [[1.15, 0.28, 0.28], [1.6, 0.26, 0.26], [3.6, 0.20, 0.20], [5.2, 0.09, 0.09]], 7, bark)
	cards = []
	for i in 12:
		var a := float(i) * 2.39996 + 1.1
		var rad := 0.8 + float(i % 4) * 0.62
		var yy := 4.5 + float(i % 5) * 0.46
		cards.append([Vector3(cos(a) * rad, yy, sin(a) * rad), 3.1 + rng.randf_range(-0.3, 0.3), 2.9 + rng.randf_range(-0.3, 0.3), a, rng.randf_range(-0.3, 0.3), rng.randf_range(-0.22, 0.22)])
	_make_card_surface(m, cards, MatLib.foliage_material("leaf_walnut", Color(0.94, 1.0, 0.88)))
	out["walnut"] = {"mesh": m, "height": 7.9}
	# --- Ель / сосна ---
	m = ArrayMesh.new()
	_append_trunk(m, [[0.0, 0.20, 0.20], [2.5, 0.15, 0.15], [6.5, 0.07, 0.07], [8.9, 0.02, 0.02]], 6, bark_dark)
	cards = []
	for i in 9:
		var t := float(i) / 8.0
		var a := float(i) * 2.1
		var yy := 2.6 + t * 5.6
		var wdt := 3.1 * (1.0 - t * 0.78)
		var hgt := 3.4 * (1.0 - t * 0.55)
		cards.append([Vector3(cos(a) * 0.16, yy, sin(a) * 0.16), wdt, hgt, a, rng.randf_range(-0.08, 0.08), rng.randf_range(-0.08, 0.08)])
	_make_card_surface(m, cards, MatLib.foliage_material("leaf_fir", Color(0.92, 1.0, 0.95)))
	out["fir"] = {"mesh": m, "height": 9.8}
	return out


static func _make_bush_meshes() -> Dictionary:
	var m := ArrayMesh.new()
	var mat := MatLib.foliage_material("leaf_poplar", Color(0.80, 0.96, 0.72))
	var cards: Array = []
	for i in 3:
		var a := float(i) * PI / 3.0 + 0.2
		cards.append([Vector3(0, 0.62 + (0.1 if i == 1 else 0.0), 0), 1.55, 1.25, a, 0.10 * (1 if i % 2 == 0 else -1), 0.06 * (i - 1)])
	_make_card_surface(m, cards, mat)
	return {"bush": {"mesh": m}}


static func _pick_species(rng: RandomNumberGenerator, forest: bool, mode: String = "mixed") -> String:
	var r := rng.randf()
	if mode == "park":
		if r < 0.46: return "acacia"
		if r < 0.72: return "walnut"
		if r < 0.90: return "poplar"
		return "fir"
	if mode == "street":
		if r < 0.42: return "poplar"
		if r < 0.76: return "acacia"
		if r < 0.94: return "walnut"
		return "fir"
	if forest:
		if r < 0.30: return "poplar"
		if r < 0.55: return "acacia"
		if r < 0.82: return "walnut"
		return "fir"
	if r < 0.36: return "poplar"
	if r < 0.70: return "acacia"
	if r < 0.92: return "walnut"
	return "fir"


static func _add_instance(dict: Dictionary, world: WorldBuilder, species: String, x: float, z: float, scl: float, yaw: float, y_offset: float = 0.0) -> void:
	var key := world.chunk_key(clampf(x, float(world.bounds["min_x"]) + 1.0, float(world.bounds["max_x"]) - 1.0), clampf(z, float(world.bounds["min_z"]) + 1.0, float(world.bounds["max_z"]) - 1.0))
	if not dict.has(key):
		dict[key] = {}
	if not dict[key].has(species):
		dict[key][species] = []
	var b := Basis(Vector3.UP, yaw).scaled(Vector3(scl, scl, scl))
	dict[key][species].append(Transform3D(b, Vector3(x, y_offset, z)))


static func _add_bush(dict: Dictionary, world: WorldBuilder, x: float, z: float, scl: float, yaw: float) -> void:
	_add_instance(dict, world, "bush", x, z, scl, yaw, 0.0)


static func _commit_multimeshes(world: WorldBuilder, dict: Dictionary, meshes: Dictionary, prefix: String, y_offset: float, shadows: bool, cast: bool) -> void:
	for key in dict.keys():
		var coords := String(key).split("_")
		var chunk := world.get_chunk(int(coords[0]), int(coords[1]))
		for species in dict[key].keys():
			var arr: Array = dict[key][species]
			if arr.is_empty() or not meshes.has(species):
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = meshes[species]["mesh"]
			mm.instance_count = arr.size()
			for i in arr.size():
				mm.set_instance_transform(i, arr[i])
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "%s_%s_%s" % [prefix, key, species]
			mmi.multimesh = mm
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if prefix == "Bushes":
				mmi.visibility_range_end = 260.0
				mmi.visibility_range_end_margin = 40.0
				mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			elif prefix == "Trees":
				mmi.visibility_range_end = 640.0
				mmi.visibility_range_end_margin = 60.0
				mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			chunk.add_child(mmi)


# ==================== Сетки запретов ====================

static func _build_grids(world: WorldBuilder) -> Dictionary:
	var cell := 4.0
	var x0 := float(world.bounds["min_x"]) - 90.0
	var z0 := float(world.bounds["min_z"]) - 90.0
	var nx := int(ceil((float(world.bounds["width"]) + 180.0) / cell))
	var nz := int(ceil((float(world.bounds["height"]) + 180.0) / cell))
	var hard := PackedByteArray()
	hard.resize(nx * nz)
	var scatter := PackedByteArray()
	scatter.resize(nx * nz)
	var grids := {"cell": cell, "x0": x0, "z0": z0, "nx": nx, "nz": nz, "hard": hard, "scatter": scatter}
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	# --- вода ---
	for wp in world.data["water_polygons"]:
		var pts: Array = wp["pts"]
		if pts.size() < 3:
			continue
		var bb := _poly_bbox(pts)
		var i0 := maxi(0, int((bb[0] - 6.0 - x0) / cell))
		var i1 := mini(nx - 1, int((bb[2] + 6.0 - x0) / cell))
		var j0 := maxi(0, int((bb[1] - 6.0 - z0) / cell))
		var j1 := mini(nz - 1, int((bb[3] + 6.0 - z0) / cell))
		var pv := PackedVector2Array()
		for p in pts:
			pv.append(Vector2(float(p[0]), float(p[1])))
		for j in range(j0, j1 + 1):
			for i in range(i0, i1 + 1):
				var cx := x0 + (float(i) + 0.5) * cell
				var cz := z0 + (float(j) + 0.5) * cell
				if Geometry2D.is_point_in_polygon(Vector2(cx, cz), pv):
					for dj in range(-1, 2):
						for di in range(-1, 2):
							_mark(grids, "hard", i + di, j + dj)
							_mark(grids, "scatter", i + di, j + dj)
	# --- здания ---
	for id in world.building_by_id.keys():
		if not world.ENTERABLES.has(int(id)) and WorldBuildings.is_cleared_zone(float(world.building_by_id[id]["cx"]), float(world.building_by_id[id]["cz"])):
			continue
		var bd: Dictionary = world.building_by_id[id]
		var cx := float(bd["cx"])
		var cz := float(bd["cz"])
		var rot_y := float(bd["rot_y"])
		var ux := cos(rot_y)
		var uz := -sin(rot_y)
		var vx := sin(rot_y)
		var vz := cos(rot_y)
		var ex := absf(ux) * float(bd["w"]) * 0.5 + absf(vx) * float(bd["d"]) * 0.5
		var ez := absf(uz) * float(bd["w"]) * 0.5 + absf(vz) * float(bd["d"]) * 0.5
		for margin_name in ["hard", "scatter"]:
			var margin := 3.2 if margin_name == "hard" else 4.8
			var i0 := maxi(0, int((cx - ex - margin - x0) / cell))
			var i1 := mini(nx - 1, int((cx + ex + margin - x0) / cell))
			var j0 := maxi(0, int((cz - ez - margin - z0) / cell))
			var j1 := mini(nz - 1, int((cz + ez + margin - z0) / cell))
			for j in range(j0, j1 + 1):
				for i in range(i0, i1 + 1):
					var px := x0 + (float(i) + 0.5) * cell - cx
					var pz := z0 + (float(j) + 0.5) * cell - cz
					var lu := px * ux + pz * uz
					var lv := px * vx + pz * vz
					if absf(lu) < float(bd["w"]) * 0.5 + margin and absf(lv) < float(bd["d"]) * 0.5 + margin:
						_mark(grids, margin_name, i, j)
	# --- дороги ---
	for r in world.data["roads"]:
		var w := float(r["width"])
		var is_path: bool = r["type"] in ["footway", "path", "steps"]
		var rh := w * 0.5 + 1.4
		var rs := w * 0.5 + (2.8 if is_path else 4.6)
		var pts: Array = r["pts"]
		for i in range(pts.size() - 1):
			var a := Vector2(float(pts[i][0]), float(pts[i][1]))
			var b := Vector2(float(pts[i + 1][0]), float(pts[i + 1][1]))
			var L := a.distance_to(b)
			var steps := maxi(1, int(ceil(L / 2.4)))
			for k in steps + 1:
				var p := a.lerp(b, float(k) / float(steps))
				_mark_circle(grids, "hard", p.x, p.y, rh)
				_mark_circle(grids, "scatter", p.x, p.y, rs)
	# --- площади, рынок, церковный двор, поля ---
	for zone in [[-248.0, 280.0, -126.0, 338.0], [-899.0, 428.0, -830.0, 526.0], [-38.0, 932.0, 44.0, 1032.0], [101.0, 286.0, 143.0, 313.0]]:
		_mark_rect(grids, "hard", zone[0], zone[1], zone[2], zone[3])
		_mark_rect(grids, "scatter", zone[0], zone[1], zone[2], zone[3])
	for fld in WorldGround.FIELD_RECTS:
		var rr: Array = fld["rect"]
		_mark_rect(grids, "scatter", float(rr[0]) - 3.0, float(rr[1]) - 3.0, float(rr[2]) + 3.0, float(rr[3]) + 3.0)
	return grids


static func _mark(grids: Dictionary, which: String, i: int, j: int) -> void:
	if i < 0 or j < 0 or i >= int(grids["nx"]) or j >= int(grids["nz"]):
		return
	grids[which][j * int(grids["nx"]) + i] = 1


static func _mark_circle(grids: Dictionary, which: String, x: float, z: float, radius: float) -> void:
	var cell: float = grids["cell"]
	var x0: float = grids["x0"]
	var z0: float = grids["z0"]
	var i0 := int(floor((x - radius - x0) / cell))
	var i1 := int(ceil((x + radius - x0) / cell))
	var j0 := int(floor((z - radius - z0) / cell))
	var j1 := int(ceil((z + radius - z0) / cell))
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var px := x0 + (float(i) + 0.5) * cell
			var pz := z0 + (float(j) + 0.5) * cell
			if Vector2(px - x, pz - z).length() <= radius + cell * 0.45:
				_mark(grids, which, i, j)


static func _mark_rect(grids: Dictionary, which: String, xa: float, za: float, xb: float, zb: float) -> void:
	var cell: float = grids["cell"]
	var x0: float = grids["x0"]
	var z0: float = grids["z0"]
	var i0 := maxi(0, int((xa - x0) / cell))
	var i1 := mini(int(grids["nx"]) - 1, int((xb - x0) / cell))
	var j0 := maxi(0, int((za - z0) / cell))
	var j1 := mini(int(grids["nz"]) - 1, int((zb - z0) / cell))
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			_mark(grids, which, i, j)


static func _blocked(grids: Dictionary, which: String, x: float, z: float) -> bool:
	var cell: float = grids["cell"]
	var i := int(floor((x - float(grids["x0"])) / cell))
	var j := int(floor((z - float(grids["z0"])) / cell))
	if i < 0 or j < 0 or i >= int(grids["nx"]) or j >= int(grids["nz"]):
		return true
	return grids[which][j * int(grids["nx"]) + i] != 0


const PARK_CLEAR_RECTS := [
	# объекты парковой зоны (см. WorldParkZone): [x0, z0, x1, z1]
	[156.0, 288.0, 177.5, 304.5],
	[135.0, 249.0, 161.0, 271.0],
	[132.5, 278.5, 151.5, 293.5],
	[52.0, 218.5, 73.5, 231.0],
	[47.5, 303.5, 66.5, 318.0],
	[-46.5, 300.0, -35.0, 311.8],
	[-35.5, 265.2, -24.5, 273.2],
	[-28.0, 291.0, -13.5, 298.5],
	[101.0, 286.0, 144.0, 314.0],
	[8.0, 220.0, 30.0, 242.0],
	[-82.0, 335.0, -62.0, 349.0],
]


static func _in_park_clearing(x: float, z: float) -> bool:
	# поляна ёлки, площадки, памятники, арка «ПОЛЕ ЧУДЕС» и аллеи парка Японской софоры
	for r in PARK_CLEAR_RECTS:
		if x > float(r[0]) and x < float(r[2]) and z > float(r[1]) and z < float(r[3]):
			return true
	return _in_park_alley(x, z)


static func _in_park_alley(x: float, z: float) -> bool:
	var rx := x - WorldParkZone.PARK_TL.x
	var rz := z - WorldParkZone.PARK_TL.y
	var u := rx * WorldParkZone.PARK_U.x + rz * WorldParkZone.PARK_U.y
	var v := rx * WorldParkZone.PARK_V.x + rz * WorldParkZone.PARK_V.y
	for al in WorldParkZone.ALLEYS:
		var hw := float(al["hw"]) + 1.1
		var pts: Array = al["pts"]
		for i in range(pts.size() - 1):
			var a: Array = pts[i]
			var b: Array = pts[i + 1]
			var au := float(a[0])
			var av := float(a[1])
			var du := float(b[0]) - au
			var dv := float(b[1]) - av
			var l2 := du * du + dv * dv
			if l2 < 0.0001:
				continue
			var t := clampf(((u - au) * du + (v - av) * dv) / l2, 0.0, 1.0)
			var ddx := u - (au + du * t)
			var ddz := v - (av + dv * t)
			if ddx * ddx + ddz * ddz <= hw * hw:
				return true
	return false


static func _in_cleared_zone(x: float, z: float) -> bool:
	if x > -38.0 and x < 44.0 and z > 932.0 and z < 1032.0:
		return true
	if x > -248.0 and x < -126.0 and z > 280.0 and z < 338.0:
		return true
	if x > -899.0 and x < -830.0 and z > 428.0 and z < 526.0:
		return true
	if _in_park_clearing(x, z):
		return true
	for fld in WorldGround.FIELD_RECTS:
		var rr: Array = fld["rect"]
		if x > float(rr[0]) - 2.0 and x < float(rr[2]) + 2.0 and z > float(rr[1]) - 2.0 and z < float(rr[3]) + 2.0:
			return true
	return false


static func _near_landmark(x: float, z: float, dist: float) -> bool:
	for p in [[-169.54, 299.32], [176.7, 295.38], [113.14, 226.76], [-154.46, 203.43], [-188.0, 314.5], [-222.0, 307.0], [166.5, 296.0], [148.0, 260.0], [142.0, 286.0], [62.7, 224.8], [56.9, 310.7], [-29.9, 269.2], [-40.7, 305.9], [-20.9, 294.8], [0.95, 265.8]]:
		if Vector2(x - float(p[0]), z - float(p[1])).length() < dist:
			return true
	return false


static func _near_door(world: WorldBuilder, x: float, z: float, dist: float) -> bool:
	for id in world.ENTERABLES.keys():
		if not world.building_by_id.has(int(id)):
			continue
		var bd: Dictionary = world.building_by_id[int(id)]
		var front: String = bd["front"]
		var out_v: Vector3 = InteriorBuilder._front_out(front)
		var b := Basis(Vector3.UP, float(bd["rot_y"]))
		var p := Vector3(float(bd["cx"]), 0.0, float(bd["cz"])) + b * (out_v * ((float(bd["d"]) * 0.5) if front in ["nz", "pz"] else (float(bd["w"]) * 0.5)) + Vector3(0, 0, 0))
		if Vector2(x - p.x, z - p.z).length() < dist + 1.5:
			return true
	return false


static func _find_road_exits(world: WorldBuilder) -> Array:
	var exits: Array = []
	var m := 45.0
	for r in world.data["roads"]:
		if r["type"] in ["footway", "path", "steps", "service"]:
			continue
		for p in r["pts"]:
			var x := float(p[0])
			var z := float(p[1])
			if x < float(world.bounds["min_x"]) + m or x > float(world.bounds["max_x"]) - m or z < float(world.bounds["min_z"]) + m or z > float(world.bounds["max_z"]) - m:
				exits.append(Vector2(x, z))
	return exits


static func _belt_ok(world: WorldBuilder, x: float, z: float, exits: Array) -> bool:
	for e in exits:
		if Vector2(x, z).distance_to(e) < 14.0:
			return false
	for r in world.data["water_polygons"]:
		var pts: Array = r["pts"]
		if pts.size() >= 3 and x > _poly_bbox(pts)[0] and x < _poly_bbox(pts)[2] and z > _poly_bbox(pts)[1] and z < _poly_bbox(pts)[3]:
			if _in_poly(x, z, pts):
				return false
	# русло Урупа и Большого Тегиня
	for rv in world.data["rivers"]:
		var w := float(rv["width"]) * 0.5 + 6.0
		var pts: Array = rv["pts"]
		for i in range(pts.size() - 1):
			if _dist_point_seg(Vector2(x, z), Vector2(float(pts[i][0]), float(pts[i][1])), Vector2(float(pts[i + 1][0]), float(pts[i + 1][1]))) < w:
				return false
	return true


static func _dist_point_seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


static func _poly_area(pts: Array) -> float:
	var a := 0.0
	for i in pts.size():
		var p1: Array = pts[i]
		var p2: Array = pts[(i + 1) % pts.size()]
		a += float(p1[0]) * float(p2[1]) - float(p2[0]) * float(p1[1])
	return a * 0.5


static func _poly_bbox(pts: Array) -> Array:
	var mnx := 1e9
	var mnz := 1e9
	var mxx := -1e9
	var mxz := -1e9
	for p in pts:
		mnx = minf(mnx, float(p[0]))
		mxx = maxf(mxx, float(p[0]))
		mnz = minf(mnz, float(p[1]))
		mxz = maxf(mxz, float(p[1]))
	return [mnx, mnz, mxx, mxz]


static func _in_poly(x: float, z: float, pts: Array) -> bool:
	var pv := PackedVector2Array()
	for p in pts:
		pv.append(Vector2(float(p[0]), float(p[1])))
	return Geometry2D.is_point_in_polygon(Vector2(x, z), pv)
