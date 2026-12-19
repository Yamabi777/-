class_name WorldHomeLife
extends RefCounted
## Оживляет дома в центральной зоне: наличники, ставни, цветники, козырьки, фонари, антенны,
## тарелки, кондиционеры, водосточные трубы, поленницы, бельё, будки, лавочки, грядки и фруктовые деревья.

const X0 := -360.0
const X1 := 290.0
const Z0 := -120.0
const Z1 := 520.0


static func build(world: WorldBuilder) -> void:
	var rng := RandomNumberGenerator.new()
	var batches: Dictionary = {}
	var dress_groups: Dictionary = {}

	# ---------- оконные украшения (MultiMesh по чанкам) ----------
	for m in world.window_meta:
		var meta: Dictionary = m
		var xf: Transform3D = meta["xf"]
		var wx := xf.origin.x
		var wz := xf.origin.z
		if wx < X0 or wx > X1 or wz < Z0 or wz > Z1:
			continue
		var id := int(meta["id"])
		var facade := String(meta["facade"])
		var ck := String(meta["chunk"])
		var q := id + int(round(absf(wx) * 3.0 + absf(wz) * 5.0))
		var nkind := "white"
		if facade == "wood" or facade == "brick_red":
			nkind = "wood" if q % 3 == 0 else "white"
		if q % 6 != 5:
			_add_dress(dress_groups, ck, "Frame_" + nkind, xf)
		if (facade == "wood" and q % 2 == 0) or (facade != "wood" and q % 9 == 3):
			_add_dress(dress_groups, ck, "Shutters_" + ("green" if q % 2 == 0 else "blue"), xf)
		if q % 100 < 44:
			_add_dress(dress_groups, ck, "Flowers_%d" % (id % 2), xf)

	var dress_meshes := {
		"Frame_white": _frame_mesh(Color(0.93, 0.92, 0.87), 0.72),
		"Frame_wood": _frame_mesh(Color(0.63, 0.45, 0.28), 0.82),
		"Shutters_green": _shutters_mesh(Color(0.16, 0.32, 0.24)),
		"Shutters_blue": _shutters_mesh(Color(0.18, 0.30, 0.46)),
		"Flowers_0": _flowerbox_mesh(Color(0.84, 0.18, 0.16), Color(0.96, 0.82, 0.30)),
		"Flowers_1": _flowerbox_mesh(Color(0.92, 0.42, 0.62), Color(0.93, 0.93, 0.95)),
	}
	for key in dress_groups.keys():
		var parts: PackedStringArray = String(key).split("|")
		var ck2: String = parts[0]
		var kind: String = parts[1]
		var arr: Array = dress_groups[key]
		if arr.is_empty() or not dress_meshes.has(kind):
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = dress_meshes[kind]
		mm.instance_count = arr.size()
		for i in arr.size():
			mm.set_instance_transform(i, arr[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "HomeDress_%s_%s" % [kind, ck2]
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 250.0
		mmi.visibility_range_end_margin = 30.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		var coords: PackedStringArray = ck2.split("_")
		world.get_chunk(int(coords[0]), int(coords[1])).add_child(mmi)

	# ---------- контекст для быстрой проверки свободных мест во дворах ----------
	var ctx := _make_context(world)

	# ---------- дома: козырьки, фонари, техника на стенах, дворы ----------
	for bd in world.data["buildings"]:
		if String(bd["kind"]) != "house" or bool(bd["small"]) or float(bd["fill"]) < 0.8:
			continue
		var id := int(bd["id"])
		if world.ENTERABLES.has(id):
			continue
		var cx := float(bd["cx"])
		var cz := float(bd["cz"])
		if cx < X0 or cx > X1 or cz < Z0 or cz > Z1:
			continue
		if WorldBuildings.is_cleared_zone(cx, cz):
			continue
		rng.seed = id * 9301 + 49297
		var basis := Basis(Vector3.UP, float(bd["rot_y"]))
		var center := Vector3(cx, 0.0, cz)
		var w := float(bd["w"])
		var d := float(bd["d"])
		var wall_h := float(bd["wall_h"])
		var roof_h := float(bd["roof_h"])
		var roof_kind := String(bd["roof_kind"])
		var front := String(bd["front"])
		var key := world.chunk_key(cx, cz)
		var mb: MeshBatch = _batch(batches, key)
		var front_len := w if front in ["nz", "pz"] else d
		var half_front := front_len * 0.5

		var trim_flat: Material = MatLib.flat_material(Color(0.90, 0.89, 0.84), 0.72)
		var wood_flat: Material = MatLib.flat_material(Color(0.50, 0.36, 0.24), 0.85)
		var metal_dark: Material = world.extra_mats["metal_dark"]
		var concrete: Material = world.extra_mats["concrete"]
		var white_paint: Material = MatLib.flat_material(Color(0.90, 0.90, 0.88), 0.55)
		var post_mat: Material = trim_flat if String(bd["facade"]) not in ["wood"] else wood_flat

		# --- козырёк над крыльцом на столбах ---
		var roofm: Material = world.roof_mats[["metal_blue", "metal_green", "metal_brown", "metal_red"][id % 4]]
		_fbox(mb, center, basis, front, half_front + 0.56, 0.0, 2.64, 2.05, 0.09, 1.24, roofm)
		_fbox(mb, center, basis, front, half_front + 1.16, 0.0, 2.575, 2.10, 0.055, 0.06, trim_flat)
		for sx in [-1.0, 1.0]:
			_fbox(mb, center, basis, front, half_front + 1.11, float(sx) * 0.90, 1.32, 0.09, 2.44, 0.09, post_mat)
		# табличка с номером дома у двери
		var plate_along := -0.95 if id % 2 == 0 else 0.95
		_fbox(mb, center, basis, front, half_front + 0.028, plate_along, 1.82, 0.33, 0.24, 0.035, trim_flat)
		_fbox(mb, center, basis, front, half_front + 0.042, plate_along, 1.82, 0.28, 0.19, 0.030, MatLib.flat_material(Color(0.10, 0.22, 0.42), 0.5))
		# фонарь над дверью
		_fbox(mb, center, basis, front, half_front + 0.16, 0.82, 2.42, 0.06, 0.06, 0.30, metal_dark)
		_fbox(mb, center, basis, front, half_front + 0.30, 0.82, 2.29, 0.15, 0.21, 0.15, MatLib.flat_material(Color(1.0, 0.86, 0.55), 0.4, 0.0, Color(1.0, 0.72, 0.36), 1.9))

		# --- телевизионная антенна на крыше ---
		if id % 3 != 0 and roof_kind != "flat":
			var ridge_half := w * 0.32
			if roof_kind == "hip":
				ridge_half = maxf(0.4, (w - d) * 42.0 * 0.01 * 0.8)
			var alx := rng.randf_range(-0.45, 0.45) * ridge_half
			var alz := 0.0
			var abase := wall_h + roof_h - 0.06
			if roof_kind == "shed":
				alx = rng.randf_range(-0.2, 0.2) * w
				alz = d * 0.26
				abase = wall_h + roof_h - 0.10
			var ap := center + basis * Vector3(alx, 0.0, alz)
			mb.add_prism(Vector2(ap.x, ap.z), Vector2(0.032, 0.032), abase, abase + 1.85, 6, metal_dark, 0.85, 0.0, true, false)
			for k in 3:
				var by := abase + 1.08 + float(k) * 0.25
				_fbox(mb, center, basis, "pz", 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, metal_dark) if false else null
				mb.add_box_basis(center + basis * Vector3(alx + (float(k) - 1.0) * 0.10, by, alz), Vector3(0.92 - float(k) * 0.18, 0.028, 0.028), basis, metal_dark)
			mb.add_box_basis(center + basis * Vector3(alx, abase + 1.4, alz), Vector3(0.03, 0.44, 0.03), basis, metal_dark)
		# --- вентиляционная труба ---
		if id % 5 == 0:
			var vlx := rng.randf_range(-0.22, 0.22) * w
			var vlz := rng.randf_range(-0.15, 0.15) * d
			var vb := wall_h + roof_h * 0.78
			var vp := center + basis * Vector3(vlx, 0.0, vlz)
			mb.add_prism(Vector2(vp.x, vp.z), Vector2(0.065, 0.065), vb, vb + 1.0, 8, metal_dark, 0.9, 0.0, true, true)
			mb.add_box_basis(center + basis * Vector3(vlx, vb + 1.03, vlz), Vector3(0.26, 0.045, 0.26), basis, metal_dark)
		# --- водосточные трубы ---
		if id % 3 == 1:
			for sx in [-1.0, 1.0]:
				var da := float(sx) * (front_len * 0.5 - 0.26)
				_fbox(mb, center, basis, front, half_front + 0.10, da, wall_h * 0.5, 0.07, wall_h, 0.07, metal_dark)
				_fbox(mb, center, basis, front, half_front + 0.19, da, 0.17, 0.07, 0.08, 0.26, metal_dark)
		# --- спутниковая тарелка на боковой стене ---
		if id % 6 == 2:
			var ss := 1.0 if id % 2 == 0 else -1.0
			var dlx := ss * (w * 0.5 + 0.11)
			var dly := wall_h * 0.72
			var dlz := rng.randf_range(-0.22, 0.22) * d
			var dish_c := center + basis * Vector3(dlx, dly, dlz)
			var dish_b := basis * Basis(Vector3.RIGHT, -0.36) * Basis(Vector3.UP, 0.5 * ss)
			mb.add_box_basis(dish_c, Vector3(0.64, 0.58, 0.05), dish_b, MatLib.flat_material(Color(0.78, 0.78, 0.76), 0.5, 0.25))
			mb.add_box_basis(dish_c + basis * Vector3(-ss * 0.08, -0.26, 0.0), Vector3(0.05, 0.52, 0.07), basis, metal_dark)
		# --- кондиционер на боковой стене ---
		if id % 4 == 1 and wall_h >= 2.95:
			var acs := -1.0 if id % 2 == 0 else 1.0
			var acy := minf(2.62, wall_h - 0.55)
			var acz := rng.randf_range(-0.2, 0.2) * d
			var ac_c := center + basis * Vector3(acs * (w * 0.5 + 0.21), acy, acz)
			mb.add_beveled_box(ac_c, Vector3(0.34, 0.54, 0.86), white_paint, 0.0, 0.025)
			mb.add_box_basis(ac_c + basis * Vector3(acs * 0.175, 0.0, 0.0), Vector3(0.018, 0.34, 0.54), basis, MatLib.flat_material(Color(0.16, 0.17, 0.18), 0.6))
			mb.add_box_basis(center + basis * Vector3(acs * (w * 0.5 + 0.18), acy - 0.31, acz), Vector3(0.36, 0.05, 0.72), basis, metal_dark)

		# --- уют во дворе: до двух предметов на дом ---
		var placed: Array = []
		var candidates: Array = []
		if rng.randf() < 0.34:
			candidates.append("laundry")
		if rng.randf() < 0.38:
			candidates.append("woodpile")
		if rng.randf() < 0.24:
			candidates.append("doghouse")
		if rng.randf() < 0.42:
			candidates.append("bench")
		if rng.randf() < 0.36:
			candidates.append("garden")
		if rng.randf() < 0.36:
			candidates.append("tree")
		if candidates.is_empty():
			candidates.append("bench")
		var start_i := id % candidates.size()
		var done := 0
		for ci in candidates.size():
			if done >= 2:
				break
			var item: String = candidates[(start_i + ci) % candidates.size()]
			if _place_yard_item(world, ctx, mb, item, center, basis, w, d, rng, placed):
				done += 1

		# --- забор вокруг частного дома (профнастил / штакетник + столбы + калитка) ---
		_add_yard_fence(world, mb, center, basis, front, w, d, id, wall_h)

	# ---------- коммит батчей ----------
	for key in batches.keys():
		var coords2: PackedStringArray = String(key).split("_")
		var chunk := world.get_chunk(int(coords2[0]), int(coords2[1]))
		batches[key].commit(chunk, "HomeLife_" + String(key), true)


# ==================== ОКОННЫЕ УКРАШЕНИЯ ====================

static func _add_dress(groups: Dictionary, chunk: String, kind: String, xf: Transform3D) -> void:
	var key := chunk + "|" + kind
	if not groups.has(key):
		groups[key] = []
	groups[key].append(xf)


static func _frame_mesh(col: Color, rough: float) -> ArrayMesh:
	var mb := MeshBatch.new()
	var mat: Material = MatLib.flat_material(col, rough)
	# боковые доски
	mb.add_box(Vector3(-0.685, 0.02, 0.035), Vector3(0.155, 1.72, 0.065), mat)
	mb.add_box(Vector3(0.685, 0.02, 0.035), Vector3(0.155, 1.72, 0.065), mat)
	# очелье и резные элементы
	mb.add_box(Vector3(0.0, 0.855, 0.045), Vector3(1.66, 0.15, 0.075), mat)
	mb.add_box(Vector3(-0.63, 0.975, 0.045), Vector3(0.20, 0.11, 0.065), mat)
	mb.add_box(Vector3(0.63, 0.975, 0.045), Vector3(0.20, 0.11, 0.065), mat)
	mb.add_box(Vector3(0.0, 0.978, 0.045), Vector3(0.42, 0.085, 0.065), mat)
	mb.add_box(Vector3(-0.26, 0.935, 0.05), Vector3(0.09, 0.055, 0.05), mat)
	mb.add_box(Vector3(0.26, 0.935, 0.05), Vector3(0.09, 0.055, 0.05), mat)
	# подоконная доска
	mb.add_box(Vector3(0.0, -0.81, 0.07), Vector3(1.48, 0.075, 0.16), mat)
	return mb.commit_mesh()


static func _shutters_mesh(col: Color) -> ArrayMesh:
	var mb := MeshBatch.new()
	var mat: Material = MatLib.flat_material(col, 0.78)
	var mat_dk: Material = MatLib.flat_material(col.darkened(0.20), 0.82)
	for sx in [-1.0, 1.0]:
		var sxf := float(sx)
		mb.add_box(Vector3(sxf * 0.945, 0.0, 0.055), Vector3(0.34, 1.46, 0.045), mat)
		for sy in [-0.45, 0.0, 0.45]:
			mb.add_box(Vector3(sxf * 0.945, float(sy), 0.084), Vector3(0.28, 0.045, 0.022), mat_dk)
		mb.add_box(Vector3(sxf * 0.775, 0.0, 0.07), Vector3(0.035, 1.42, 0.04), mat_dk)
	return mb.commit_mesh()


static func _flowerbox_mesh(c1: Color, c2: Color) -> ArrayMesh:
	var mb := MeshBatch.new()
	var planter: Material = MatLib.flat_material(Color(0.38, 0.26, 0.16), 0.86)
	var leaf: Material = MatLib.flat_material(Color(0.20, 0.38, 0.16), 0.86)
	var f1: Material = MatLib.flat_material(c1, 0.75)
	var f2: Material = MatLib.flat_material(c2, 0.75)
	mb.add_box(Vector3(0.0, -0.885, 0.165), Vector3(0.98, 0.17, 0.22), planter)
	mb.add_box(Vector3(0.0, -0.775, 0.165), Vector3(0.92, 0.09, 0.18), leaf)
	for i in 4:
		var fx := -0.36 + float(i) * 0.24
		mb.add_box(Vector3(fx, -0.70, 0.175), Vector3(0.13, 0.15, 0.12), leaf)
		mb.add_box(Vector3(fx, -0.63, 0.18), Vector3(0.12, 0.12, 0.11), f1 if i % 2 == 0 else f2)
	return mb.commit_mesh()


# ==================== КОНТЕКСТ И ПРОВЕРКИ ====================

static func _make_context(world: WorldBuilder) -> Dictionary:
	var buildings: Array = []
	for bd in world.data["buildings"]:
		var cx := float(bd["cx"])
		var cz := float(bd["cz"])
		if cx < X0 - 35.0 or cx > X1 + 35.0 or cz < Z0 - 35.0 or cz > Z1 + 35.0:
			continue
		var ang := -float(bd["rot_y"])
		buildings.append({
			"cx": cx, "cz": cz, "w": float(bd["w"]) * 0.5, "d": float(bd["d"]) * 0.5,
			"ca": cos(ang), "sa": sin(ang),
		})
	var waters: Array = []
	for wp in world.data["water_polygons"]:
		var pv := PackedVector2Array()
		var mn := Vector2(1e9, 1e9)
		var mx := Vector2(-1e9, -1e9)
		for p in wp["pts"]:
			var v := Vector2(float(p[0]), float(p[1]))
			pv.append(v)
			mn = mn.min(v)
			mx = mx.max(v)
		if pv.size() >= 3:
			waters.append({"pv": pv, "mn": mn, "mx": mx})
	var roads: Array = []
	for r in world.data["roads"]:
		if String(r["type"]) in ["steps"]:
			continue
		var pts: Array = r["pts"]
		var half := float(r["width"]) * 0.5
		for i in range(pts.size() - 1):
			var ax := float(pts[i][0])
			var az := float(pts[i][1])
			var bx := float(pts[i + 1][0])
			var bz := float(pts[i + 1][1])
			if maxf(ax, bx) < X0 - 20.0 or minf(ax, bx) > X1 + 20.0 or maxf(az, bz) < Z0 - 20.0 or minf(az, bz) > Z1 + 20.0:
				continue
			roads.append({"a": Vector2(ax, az), "b": Vector2(bx, bz), "half": half})
	return {"buildings": buildings, "waters": waters, "roads": roads}


static func _yard_ok(ctx: Dictionary, x: float, z: float, radius: float) -> bool:
	if x < X0 - 18.0 or x > X1 + 18.0 or z < Z0 - 18.0 or z > Z1 + 18.0:
		return false
	if WorldBuildings.is_cleared_zone(x, z):
		return false
	var blist: Array = ctx["buildings"]
	for b in blist:
		var bd: Dictionary = b
		var dx := x - float(bd["cx"])
		var dz := z - float(bd["cz"])
		var ca := float(bd["ca"])
		var sa := float(bd["sa"])
		var lx := dx * ca - dz * sa
		var lz := dx * sa + dz * ca
		if absf(lx) < float(bd["w"]) + radius and absf(lz) < float(bd["d"]) + radius:
			return false
	var wlist: Array = ctx["waters"]
	var p2 := Vector2(x, z)
	for wi in wlist:
		var wd: Dictionary = wi
		var mn: Vector2 = wd["mn"]
		var mx: Vector2 = wd["mx"]
		if x < mn.x or x > mx.x or z < mn.y or z > mx.y:
			continue
		if Geometry2D.is_point_in_polygon(p2, wd["pv"]):
			return false
	var rlist: Array = ctx["roads"]
	for ri in rlist:
		var rd: Dictionary = ri
		var a: Vector2 = rd["a"]
		var b: Vector2 = rd["b"]
		var ab := b - a
		var l2 := ab.length_squared()
		var t := 0.0
		if l2 > 0.0001:
			t = clampf(((x - a.x) * ab.x + (z - a.y) * ab.y) / l2, 0.0, 1.0)
		var qx := a.x + ab.x * t
		var qz := a.y + ab.y * t
		var limit := float(rd["half"]) + 1.15
		if (x - qx) * (x - qx) + (z - qz) * (z - qz) < limit * limit:
			return false
	return true


static func _find_yard_spot(world: WorldBuilder, ctx: Dictionary, center: Vector3, basis: Basis, w: float, d: float, rng: RandomNumberGenerator, placed: Array, extra_radius: float = 0.0) -> Vector3:
	var reach := maxf(w, d) * 0.5
	for attempt in 10:
		var ang := rng.randf_range(0.0, TAU)
		var dist := rng.randf_range(reach + 2.2 + extra_radius, reach + 5.8 + extra_radius)
		var lx := cos(ang) * dist
		var lz := sin(ang) * dist
		if absf(lx) < w * 0.5 + 1.8 + extra_radius and absf(lz) < d * 0.5 + 1.8 + extra_radius:
			continue
		var wp := center + basis * Vector3(lx, 0.0, lz)
		if not _yard_ok(ctx, wp.x, wp.z, 0.75 + extra_radius):
			continue
		var ok := true
		for pl in placed:
			var pv: Vector3 = pl
			if Vector2(pv.x - wp.x, pv.z - wp.z).length() < 2.3:
				ok = false
				break
		if ok:
			return wp
	return Vector3.ZERO


# ==================== ПРЕДМЕТЫ ДВОРА ====================

static func _place_yard_item(world: WorldBuilder, ctx: Dictionary, mb: MeshBatch, item: String, center: Vector3, basis: Basis, w: float, d: float, rng: RandomNumberGenerator, placed: Array) -> bool:
	match item:
		"laundry":
			var c := _find_yard_spot(world, ctx, center, basis, w, d, rng, placed, 1.6)
			if c == Vector3.ZERO:
				return false
			var ang := rng.randf_range(0.0, PI)
			var dir := Vector3(cos(ang), 0.0, sin(ang))
			var p1 := c - dir * 1.45
			var p2 := c + dir * 1.45
			if not _yard_ok(ctx, p1.x, p1.z, 0.4) or not _yard_ok(ctx, p2.x, p2.z, 0.4):
				return false
			_add_laundry(mb, p1, p2, dir, rng)
			placed.append(c)
			return true
		"woodpile":
			var c2 := _find_yard_spot(world, ctx, center, basis, w, d, rng, placed, 0.3)
			if c2 == Vector3.ZERO:
				return false
			_add_woodpile(mb, c2, float(basis.get_euler().y) + rng.randf_range(-0.3, 0.3))
			placed.append(c2)
			return true
		"doghouse":
			var c3 := _find_yard_spot(world, ctx, center, basis, w, d, rng, placed, 0.3)
			if c3 == Vector3.ZERO:
				return false
			_add_doghouse(mb, c3, float(basis.get_euler().y) + rng.randf_range(-0.5, 0.5))
			placed.append(c3)
			return true
		"bench":
			var c4 := _find_yard_spot(world, ctx, center, basis, w, d, rng, placed, 0.2)
			if c4 == Vector3.ZERO:
				return false
			_add_bench(mb, c4, float(basis.get_euler().y) + PI * 0.5)
			placed.append(c4)
			return true
		"garden":
			var c5 := _find_yard_spot(world, ctx, center, basis, w, d, rng, placed, 0.8)
			if c5 == Vector3.ZERO:
				return false
			_add_garden(mb, c5, float(basis.get_euler().y) + rng.randf_range(-0.15, 0.15))
			placed.append(c5)
			return true
		"tree":
			var c6 := _find_yard_spot(world, ctx, center, basis, w, d, rng, placed, 0.5)
			if c6 == Vector3.ZERO:
				return false
			_add_fruit_tree(mb, c6, rng)
			placed.append(c6)
			return true
	return false


static func _add_laundry(mb: MeshBatch, p1: Vector3, p2: Vector3, dir: Vector3, rng: RandomNumberGenerator) -> void:
	var wood: Material = MatLib.flat_material(Color(0.50, 0.36, 0.24), 0.86)
	var line_mat: Material = MatLib.flat_material(Color(0.12, 0.12, 0.13), 0.8)
	for p in [p1, p2]:
		var pv: Vector3 = p
		mb.add_prism(Vector2(pv.x, pv.z), Vector2(0.036, 0.036), 0.0, 1.95, 6, wood, 0.85, 0.0, true, false)
		mb.add_box_basis(pv + Vector3(0, 1.86, 0), Vector3(0.34, 0.045, 0.045), Basis(Vector3.UP, atan2(-dir.z, dir.x) + PI * 0.5), wood)
	mb.add_beam(p1 + Vector3(0, 1.82, 0), p2 + Vector3(0, 1.82, 0), 0.018, 0.018, line_mat)
	var yaw_cloth := atan2(-dir.z, dir.x)
	var colors := [
		Color(0.92, 0.92, 0.90), Color(0.62, 0.78, 0.90), Color(0.90, 0.60, 0.68),
		Color(0.93, 0.86, 0.52), Color(0.62, 0.82, 0.68), Color(0.78, 0.72, 0.86),
	]
	var n := 5
	for i in n:
		var t := 0.13 + 0.74 * (float(i) + 0.5) / float(n)
		var p := p1.lerp(p2, t) + Vector3(0.0, 1.53 - (0.07 if i % 2 == 0 else 0.0), 0.0)
		var col: Color = colors[(i + int(absf(p1.x * 7.0))) % colors.size()]
		mb.add_box_basis(p, Vector3(0.40 + rng.randf() * 0.08, 0.48 + rng.randf() * 0.12, 0.028), Basis(Vector3.UP, yaw_cloth), MatLib.flat_material(col, 0.92))


static func _add_woodpile(mb: MeshBatch, pos: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var dark: Material = MatLib.flat_material(Color(0.36, 0.25, 0.16), 0.9)
	var light: Material = MatLib.flat_material(Color(0.55, 0.40, 0.26), 0.88)
	var metal: Material = MatLib.flat_material(Color(0.20, 0.21, 0.23), 0.6, 0.5)
	for row in 3:
		for col in 4:
			var lc := pos + b * Vector3(float((row % 2)) * 0.07, 0.095 + float(row) * 0.165, (float(col) - 1.5) * 0.185)
			var a := lc + b * Vector3(-0.62, 0.0, 0.0)
			var bb := lc + b * Vector3(0.62, 0.0, 0.0)
			mb.add_beam(a, bb, 0.155, 0.155, dark if (row + col) % 2 == 0 else light)
	for sx in [-1.0, 1.0]:
		var sp := pos + b * Vector3(float(sx) * 0.68, 0.0, 0.0)
		mb.add_prism(Vector2(sp.x, sp.z), Vector2(0.035, 0.035), 0.0, 0.72, 6, metal, 0.9, 0.0, true, false)


static func _add_doghouse(mb: MeshBatch, pos: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var wood: Material = MatLib.flat_material(Color(0.55, 0.42, 0.28), 0.88)
	var roofm: Material = MatLib.flat_material(Color(0.36, 0.30, 0.27), 0.82)
	var dark: Material = MatLib.flat_material(Color(0.045, 0.045, 0.05), 0.9)
	mb.add_box_basis(pos + b * Vector3(0.0, 0.36, 0.0), Vector3(0.78, 0.70, 0.92), b, wood)
	mb.add_box_basis(pos + b * Vector3(-0.235, 0.79, 0.0), Vector3(0.52, 0.06, 1.02), b * Basis(Vector3.BACK, -0.62), roofm)
	mb.add_box_basis(pos + b * Vector3(0.235, 0.79, 0.0), Vector3(0.52, 0.06, 1.02), b * Basis(Vector3.BACK, 0.62), roofm)
	mb.add_box_basis(pos + b * Vector3(0.0, 0.935, 0.0), Vector3(0.07, 0.055, 1.04), b, roofm)
	mb.add_box_basis(pos + b * Vector3(0.0, 0.37, -0.468), Vector3(0.34, 0.38, 0.035), b, dark)
	mb.add_box_basis(pos + b * Vector3(0.42, 0.74, 0.22), Vector3(0.07, 0.07, 0.07), b, MatLib.flat_material(Color(0.80, 0.78, 0.74), 0.7, 0.5))


static func _add_bench(mb: MeshBatch, pos: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var wood: Material = MatLib.flat_material(Color(0.46, 0.33, 0.21), 0.86)
	var metal: Material = MatLib.flat_material(Color(0.17, 0.18, 0.19), 0.55, 0.5)
	mb.add_box_basis(pos + b * Vector3(0.0, 0.45, 0.0), Vector3(1.36, 0.06, 0.40), b, wood)
	mb.add_box_basis(pos + b * Vector3(0.0, 0.73, 0.20), Vector3(1.36, 0.36, 0.055), b * Basis(Vector3.RIGHT, -0.12), wood)
	for sx in [-1.0, 1.0]:
		mb.add_box_basis(pos + b * Vector3(float(sx) * 0.54, 0.225, 0.0), Vector3(0.055, 0.45, 0.38), b, metal)
		mb.add_box_basis(pos + b * Vector3(float(sx) * 0.54, 0.64, 0.17), Vector3(0.05, 0.44, 0.055), b * Basis(Vector3.RIGHT, -0.12), metal)


static func _add_garden(mb: MeshBatch, pos: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var soil: Material = MatLib.flat_material(Color(0.20, 0.15, 0.10), 0.95)
	var green: Material = MatLib.flat_material(Color(0.24, 0.44, 0.18), 0.86)
	var bright: Material = MatLib.flat_material(Color(0.36, 0.56, 0.22), 0.86)
	var orange: Material = MatLib.flat_material(Color(0.86, 0.46, 0.08), 0.72)
	var red: Material = MatLib.flat_material(Color(0.80, 0.20, 0.16), 0.75)
	mb.add_box_basis(pos + b * Vector3(0.0, 0.075, 0.0), Vector3(2.25, 0.15, 1.05), b, soil)
	for iz in 2:
		for ix in 4:
			var lp := pos + b * Vector3(-0.78 + float(ix) * 0.52, 0.20, -0.23 + float(iz) * 0.46)
			mb.add_sphere_low(lp, Vector3(0.17, 0.16, 0.17), 4, 7, green if (ix + iz) % 2 == 0 else bright)
			if (ix * 3 + iz) % 5 == 0:
				mb.add_box_basis(lp + Vector3(0, 0.17, 0), Vector3(0.11, 0.07, 0.11), Basis.IDENTITY, red)
	mb.add_sphere_low(pos + b * Vector3(0.62, 0.24, 0.16), Vector3(0.30, 0.26, 0.30), 5, 9, orange)
	mb.add_sphere_low(pos + b * Vector3(-0.42, 0.22, -0.18), Vector3(0.24, 0.21, 0.24), 5, 8, orange)


static func _add_fruit_tree(mb: MeshBatch, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var trunk: Material = MatLib.flat_material(Color(0.33, 0.25, 0.18), 0.9)
	var leaf: Material = MatLib.flat_material(Color(0.21, 0.38, 0.17), 0.9)
	var leaf2: Material = MatLib.flat_material(Color(0.27, 0.44, 0.20), 0.9)
	var apple: Material = MatLib.flat_material(Color(0.76, 0.13, 0.10), 0.65)
	var h := rng.randf_range(1.7, 2.2)
	mb.add_prism(Vector2(pos.x, pos.z), Vector2(0.085, 0.085), 0.0, h, 7, trunk, 0.72, 0.0, true, false)
	mb.add_sphere_low(pos + Vector3(0.0, h + 0.22, 0.0), Vector3(1.55, 1.40, 1.55), 5, 8, leaf)
	mb.add_sphere_low(pos + Vector3(0.52, h + 0.05, 0.22), Vector3(1.05, 0.95, 1.05), 4, 7, leaf2)
	mb.add_sphere_low(pos + Vector3(-0.48, h + 0.10, -0.20), Vector3(1.00, 0.92, 1.00), 4, 7, leaf)
	for k in 6:
		var a := TAU * float(k) / 6.0 + rng.randf_range(-0.3, 0.3)
		var rr := rng.randf_range(0.55, 0.80)
		var fp := pos + Vector3(cos(a) * rr, h + 0.05 + sin(a * 2.3) * 0.45, sin(a) * rr)
		mb.add_sphere_low(fp, Vector3(0.12, 0.12, 0.12), 3, 6, apple)


# ==================== ВСПОМОГАТЕЛЬНОЕ ====================

static func _batch(batches: Dictionary, key: String) -> MeshBatch:
	if not batches.has(key):
		batches[key] = MeshBatch.new()
	return batches[key]


static func _add_yard_fence(world: WorldBuilder, mb: MeshBatch, center: Vector3, basis: Basis, front: String, w: float, d: float, id: int, wall_h: float) -> void:
	# Не ставим заборы на многоквартирных домах или слишком узких постройках
	if wall_h > 7.2 or w < 5.0 or d < 5.0 or w > 24.0 or d > 24.0:
		return
	var style := id % 4
	var panel_mat: Material
	var post_mat: Material = world.extra_mats["metal_dark"]
	var cap_mat: Material = world.extra_mats["concrete"]
	var fence_h := 1.68
	match style:
		0:
			panel_mat = MatLib.flat_material(Color(0.18, 0.36, 0.25), 0.52, 0.35) # зелёный профнастил
		1:
			panel_mat = MatLib.flat_material(Color(0.32, 0.20, 0.14), 0.54, 0.32) # шоколадный профнастил
			post_mat = world.facade_mats["brick_red"]
		2:
			panel_mat = MatLib.flat_material(Color(0.58, 0.41, 0.25), 0.85)       # деревянный штакетник
			post_mat = world.extra_mats["concrete"]
			fence_h = 1.42
		_:
			panel_mat = MatLib.flat_material(Color(0.40, 0.18, 0.18) if id % 8 == 3 else Color(0.18, 0.28, 0.42), 0.52, 0.35)
			post_mat = world.facade_mats["brick_light"]
	var front_len := w if front in ["nz", "pz"] else d
	var side_len := d if front in ["nz", "pz"] else w
	var pad_f := 2.85
	var pad_s := 2.15
	var dist_f := side_len * 0.5 + pad_f
	var half_span := front_len * 0.5 + pad_s
	var gate_half := 1.25
	# проверяем что линия переднего забора не вылезает на проезжую часть
	var out_l := _front_vec(front)
	var gate_w := center + basis * (out_l * dist_f)
	var nr := world.nearest_road_point(gate_w.x, gate_w.z)
	if float(nr.get("dist", 99.0)) < float(nr.get("width", 6.0)) * 0.5 + 1.3:
		dist_f = side_len * 0.5 + 1.55
		gate_w = center + basis * (out_l * dist_f)
		nr = world.nearest_road_point(gate_w.x, gate_w.z)
		if float(nr.get("dist", 99.0)) < float(nr.get("width", 6.0)) * 0.5 + 0.9:
			return
	# --- передний забор с проёмом для калитки/ворот ---
	for sgn in [-1.0, 1.0]:
		var seg_len := half_span - gate_half
		if seg_len < 0.8:
			continue
		var seg_mid := float(sgn) * (gate_half + seg_len * 0.5)
		_fbox(mb, center, basis, front, dist_f, seg_mid, fence_h * 0.5 + 0.08, seg_len, fence_h - 0.14, 0.07, panel_mat)
		_fbox(mb, center, basis, front, dist_f, seg_mid, 0.09, seg_len, 0.18, 0.14, world.extra_mats["concrete"])
		# крайние и воротные столбы
		for px in [float(sgn) * gate_half, float(sgn) * half_span]:
			_fbox(mb, center, basis, front, dist_f, px, fence_h * 0.5 + 0.08, 0.24, fence_h + 0.12, 0.24, post_mat)
			_fbox(mb, center, basis, front, dist_f, px, fence_h + 0.17, 0.30, 0.08, 0.30, cap_mat)
	# декоративная поперечина калитки (низкая открытая створка для узнаваемости)
	_fbox(mb, center, basis, front, dist_f, -gate_half + 0.45, fence_h * 0.46, 0.86, fence_h * 0.82, 0.05, world.extra_mats["metal_dark"])
	# --- короткие боковые крылья забора (не перекрывая соседние дворы) ---
	var wing_len := minf(side_len * 0.65 + pad_f, 7.5)
	for sgn in [-1.0, 1.0]:
		var wing_mid_dist := dist_f - wing_len * 0.5
		_fbox(mb, center, basis, front, wing_mid_dist, float(sgn) * half_span, fence_h * 0.5 + 0.08, 0.07, fence_h - 0.14, wing_len, panel_mat)
		_fbox(mb, center, basis, front, dist_f - wing_len, float(sgn) * half_span, fence_h * 0.5 + 0.08, 0.22, fence_h + 0.08, 0.22, post_mat)


static func _front_vec(front: String) -> Vector3:
	match front:
		"nz": return Vector3(0, 0, -1)
		"pz": return Vector3(0, 0, 1)
		"nx": return Vector3(-1, 0, 0)
		_: return Vector3(1, 0, 0)


static func _fbox(mb: MeshBatch, center: Vector3, basis: Basis, front: String, dist: float, along: float, y: float, width_along: float, height: float, depth_out: float, mat: Material) -> void:
	var lc := Vector3.ZERO
	var sz := Vector3.ZERO
	match front:
		"nz":
			lc = Vector3(along, y, -dist)
			sz = Vector3(width_along, height, depth_out)
		"pz":
			lc = Vector3(along, y, dist)
			sz = Vector3(width_along, height, depth_out)
		"nx":
			lc = Vector3(-dist, y, along)
			sz = Vector3(depth_out, height, width_along)
		_:
			lc = Vector3(dist, y, along)
			sz = Vector3(depth_out, height, width_along)
	mb.add_box_basis(center + basis * lc, sz, basis, mat)
