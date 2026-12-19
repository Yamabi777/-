class_name WorldFields
extends RefCounted
## Трава (MultiMesh), поля подсолнухов и пшеницы, дальние холмы и предгорья.


static func build(world: WorldBuilder, grids: Dictionary) -> void:
	_build_grass(world, grids)
	_build_crops(world, grids)
	_build_hills(world)


static func _grass_mesh() -> ArrayMesh:
	var mat: Material = MatLib.foliage_material("grass_tuft", Color(0.90, 1.0, 0.82), 0.28, true)
	return ProcMesh.cross_quads(0.62, 0.52, 2, mat, 0.4)


static func _add_grass(dict: Dictionary, world: WorldBuilder, x: float, z: float, rng: RandomNumberGenerator, scl: float = 1.0) -> void:
	var key := world.chunk_key(x, z)
	if not dict.has(key):
		dict[key] = []
	var s := scl * rng.randf_range(0.72, 1.3)
	dict[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.25), s)), Vector3(x, 0.0, z)))


static func _build_grass(world: WorldBuilder, grids: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var grass: Dictionary = {}
	# густая трава в парке
	for pk in world.data["parks"]:
		var pts: Array = pk["pts"]
		var area := absf(WorldNature._poly_area(pts))
		var n := clampi(int(area / 7.2), 100, 4200)
		var bbox := WorldNature._poly_bbox(pts)
		var placed := 0
		var tries := 0
		while placed < n and tries < n * 7:
			tries += 1
			var x := rng.randf_range(bbox[0], bbox[2])
			var z := rng.randf_range(bbox[1], bbox[3])
			if not WorldNature._in_poly(x, z, pts):
				continue
			if WorldNature._blocked(grids, "hard", x, z):
				continue
			if WorldNature._near_landmark(x, z, 3.0):
				continue
			_add_grass(grass, world, x, z, rng, 0.95)
			placed += 1
	# трава вдоль улиц и на газонах
	for r in world.data["roads"]:
		var hw: String = r["type"]
		if hw not in ["residential", "unclassified", "tertiary", "pedestrian", "service"]:
			continue
		if bool(r["bridge"]):
			continue
		var pts: Array = r["pts"]
		var width := float(r["width"])
		for i in range(pts.size() - 1):
			var a := Vector2(float(pts[i][0]), float(pts[i][1]))
			var b := Vector2(float(pts[i + 1][0]), float(pts[i + 1][1]))
			var L := a.distance_to(b)
			if L < 6.0:
				continue
			var dir := (b - a) / L
			var normal := Vector2(-dir.y, dir.x)
			var s := 0.5
			while s < L - 0.5:
				for side in [-1.0, 1.0]:
					var off := width * 0.5 + rng.randf_range(1.35, 2.05)
					var x: float = a.x + dir.x * s + normal.x * off * float(side)
					var z: float = a.y + dir.y * s + normal.y * off * float(side)
					if x < float(world.bounds["min_x"]) + 3.0 or x > float(world.bounds["max_x"]) - 3.0 or z < float(world.bounds["min_z"]) + 3.0 or z > float(world.bounds["max_z"]) - 3.0:
						continue
					if WorldNature._blocked(grids, "hard", x, z):
						continue
					if WorldNature._in_cleared_zone(x, z):
						continue
					_add_grass(grass, world, x, z, rng, 0.82)
				s += rng.randf_range(1.6, 3.0)
	var mesh := _grass_mesh()
	for key in grass.keys():
		var coords := String(key).split("_")
		var chunk := world.get_chunk(int(coords[0]), int(coords[1]))
		var arr: Array = grass[key]
		if arr.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = arr.size()
		for i in arr.size():
			mm.set_instance_transform(i, arr[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Grass_" + String(key)
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 150.0
		mmi.visibility_range_end_margin = 25.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		chunk.add_child(mmi)


static func _build_crops(world: WorldBuilder, grids: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1857
	var sun_mesh := ProcMesh.cross_quads(1.05, 1.85, 2, MatLib.foliage_material("sunflower", Color(1.0, 0.98, 0.9), 0.30, true), 0.3)
	var wheat_mesh := ProcMesh.cross_quads(0.95, 1.05, 2, MatLib.foliage_material("wheat", Color(1.0, 0.96, 0.84), 0.28, true), 0.7)
	for fld in WorldGround.FIELD_RECTS:
		var rr: Array = fld["rect"]
		var crop: String = fld["crop"]
		var sx := 1.25 if crop == "sunflower" else 1.38
		var sz := 1.36 if crop == "sunflower" else 1.52
		var mesh: ArrayMesh = sun_mesh if crop == "sunflower" else wheat_mesh
		var by_chunk: Dictionary = {}
		var x := float(rr[0]) + 0.7
		while x < float(rr[2]) - 0.5:
			var z := float(rr[1]) + 0.7
			while z < float(rr[3]) - 0.5:
				var px := x + rng.randf_range(-0.22, 0.22)
				var pz := z + rng.randf_range(-0.22, 0.22)
				if not WorldNature._blocked(grids, "hard", px, pz):
					var key := world.chunk_key(px, pz)
					if not by_chunk.has(key):
						by_chunk[key] = []
					var s := rng.randf_range(0.86, 1.18)
					var s2 := s * rng.randf_range(0.92, 1.1)
					by_chunk[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s2, s)), Vector3(px, -0.005, pz)))
				z += sz
			x += sx
		for key in by_chunk.keys():
			var coords := String(key).split("_")
			var chunk := world.get_chunk(int(coords[0]), int(coords[1]))
			var arr: Array = by_chunk[key]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mesh
			mm.instance_count = arr.size()
			for i in arr.size():
				mm.set_instance_transform(i, arr[i])
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "Crop_%s_%s" % [crop, key]
			mmi.multimesh = mm
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.visibility_range_end = 420.0
			mmi.visibility_range_end_margin = 40.0
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			chunk.add_child(mmi)


static func _build_hills(world: WorldBuilder) -> void:
	var root := Node3D.new()
	root.name = "BackdropHills"
	world.add_child(root)
	var mb_near := MeshBatch.new()
	var mb_far := MeshBatch.new()
	var mat_near: Material = MatLib.world_material("grass", Color(0.42, 0.58, 0.42), 0.018, 1.0)
	var mat_far: Material = MatLib.flat_material(Color(0.25, 0.36, 0.40), 0.98, 0.0, Color.BLACK, 0.0, true)
	var mat_mid: Material = MatLib.flat_material(Color(0.20, 0.31, 0.28), 0.98, 0.0, Color.BLACK, 0.0, true)
	# Ближние лесистые холмы
	_add_ridge(mb_near, 1480.0, 190.0, 22.0, 62.0, 72, 0.6, mat_near, 0.3)
	# Средние предгорья
	_add_ridge(mb_far, 1900.0, 230.0, 42.0, 108.0, 64, 1.4, mat_mid, 1.1)
	# Дальние хребты Кавказа
	_add_ridge(mb_far, 2380.0, 280.0, 78.0, 185.0, 56, 2.2, mat_far, 2.4)
	mb_near.commit(root, "NearHills", false)
	mb_far.commit(root, "FarMountains", false)


static func _add_ridge(mb: MeshBatch, radius: float, depth: float, h_min: float, h_max: float, segs: int, phase: float, mat: Material, phase2: float) -> void:
	var tops: Array = []
	var bases: Array = []
	for k in segs:
		var a := TAU * float(k) / float(segs)
		var h := h_min + (h_max - h_min) * (0.5 + 0.30 * sin(float(k) * 0.73 + phase) + 0.14 * sin(float(k) * 1.91 + phase2) + 0.06 * sin(float(k) * 3.3 + phase * 2.0))
		h = maxf(h_min * 0.6, h)
		var r := radius + 70.0 * sin(float(k) * 0.41 + phase2 * 1.7)
		var rb := r - depth
		tops.append(Vector3(cos(a) * r, h, sin(a) * r))
		bases.append(Vector3(cos(a) * rb, -6.0, sin(a) * rb))
	for k in segs:
		var k2 := (k + 1) % segs
		var bt0: Vector3 = bases[k]
		var bt1: Vector3 = bases[k2]
		var tp0: Vector3 = tops[k]
		var tp1: Vector3 = tops[k2]
		var mid := (bt0 + bt1 + tp0 + tp1) * 0.25
		var n := Vector3(-mid.x, 0.0, -mid.z).normalized() + Vector3(0, 0.55, 0)
		mb.add_quad(bt0, bt1, tp1, tp0, mat, n.normalized())
		# дополнительный гребень для силуэта
		var a0 := TAU * float(k) / float(segs)
		var a1 := TAU * float(k + 1) / float(segs)
		var peak_h := 14.0 + 18.0 * absf(sin(float(k) * 1.37 + phase2))
		var p0 := Vector3(cos(a0) * (radius - 25.0), float(tp0.y), sin(a0) * (radius - 25.0))
		var p1 := Vector3(cos(a1) * (radius - 25.0), float(tp1.y), sin(a1) * (radius - 25.0))
		var pk := Vector3(cos((a0 + a1) * 0.5) * (radius - 90.0), float((tp0.y + tp1.y) * 0.5) + peak_h, sin((a0 + a1) * 0.5) * (radius - 90.0))
		mb.add_triangle(p0, p1, pk, mat, n.normalized())
