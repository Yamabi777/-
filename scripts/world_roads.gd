class_name WorldRoads
extends RefCounted
## Р”РѕСЂРѕРіРё, С‚СЂРѕС‚СѓР°СЂС‹, СЂР°Р·РјРµС‚РєР°, Р»СЋРєРё, СЏРјС‹, РјРѕСЃС‚С‹ Рё РЅРµРІРёРґРёРјС‹Рµ РѕРіСЂР°Р¶РґРµРЅРёСЏ Сѓ РІРѕРґС‹.

const ROAD_Y := 0.006
const WALK_Y := 0.046
const SEG_LEN := 28.0


static func build(world: WorldBuilder) -> void:
	_build_roads(world)
	_build_bridges(world)
	_build_water_barriers(world)


static func _chunk_batch(batches: Dictionary, x: float, z: float) -> MeshBatch:
	var key := world_key(x, z)
	if not batches.has(key):
		batches[key] = []
	return batches[key]


static func world_key(x: float, z: float) -> String:
	# РІС‹Р·С‹РІР°РµС‚СЃСЏ С‚РѕР»СЊРєРѕ РёР· СЃС‚Р°С‚РёС‡РµСЃРєРёС… С„СѓРЅРєС†РёР№, РіРґРµ РїРµСЂРµРґР°РЅ world; СЃРј. РЅРёР¶Рµ РїРµСЂРµРіСЂСѓР·РєСѓ СЃ world
	return "%0.1f_%0.1f" % [x, z]


static func _batch_for(world: WorldBuilder, batches: Dictionary, x: float, z: float) -> MeshBatch:
	var key := world.chunk_key(x, z)
	if not batches.has(key):
		batches[key] = MeshBatch.new()
	return batches[key]


static func _add_ribbon_chunked(world: WorldBuilder, batches: Dictionary, pts: Array, width: float, y: float, mat: Material) -> void:
	if pts.size() < 2:
		return
	for i in range(pts.size() - 1):
		var a := Vector2(float(pts[i][0]), float(pts[i][1]))
		var b := Vector2(float(pts[i + 1][0]), float(pts[i + 1][1]))
		var seg_len := a.distance_to(b)
		if seg_len < 0.05:
			continue
		var parts := maxi(1, int(ceil(seg_len / SEG_LEN)))
		for k in parts:
			var p0 := a.lerp(b, float(k) / float(parts))
			var p1 := a.lerp(b, float(k + 1) / float(parts))
			var mid := (p0 + p1) * 0.5
			var mb := _batch_for(world, batches, mid.x, mid.y)
			WorldGround.add_ribbon(mb, [[p0.x, p0.y], [p1.x, p1.y]], width, y, mat)


static func _offset(pts: Array, dist: float) -> Array:
	return WorldGround._offset_polyline(pts, dist)


static func _road_material(world: WorldBuilder, r: Dictionary) -> Material:
	var hw: String = r["type"]
	if hw in ["footway", "steps", "cycleway"]:
		return world.extra_mats["paving"]
	if hw == "path":
		return world.extra_mats["ground"]
	if hw == "pedestrian":
		return world.extra_mats["paving"]
	if hw == "track":
		return world.extra_mats["ground"]
	if hw == "service":
		return world.extra_mats["asphalt_patch"] if int(r["id"]) % 3 == 0 else world.extra_mats["asphalt"]
	if r.get("surface", "asphalt") in ["asphalt", "paved", "concrete"]:
		return world.extra_mats["asphalt"]
	return world.extra_mats["ground"]


static func _in_core(x: float, z: float) -> bool:
	return x > -640.0 and x < 560.0 and z > -760.0 and z < 760.0


static func _build_roads(world: WorldBuilder) -> void:
	var batches: Dictionary = {}
	var bridge_ids := {}
	for br in world.data["bridges"]:
		bridge_ids[int(br["id"])] = true
	var line_batches: Dictionary = {}
	for r in world.data["roads"]:
		var hw: String = r["type"]
		var pts: Array = r["pts"]
		if pts.size() < 2:
			continue
		var width: float = float(r["width"])
		var mat := _road_material(world, r)
		var is_bridge := bool(r["bridge"])
		var y := ROAD_Y
		if is_bridge:
			# РјРѕСЃС‚ РїРѕР»СѓС‡Р°РµС‚ СЃРѕР±СЃС‚РІРµРЅРЅСѓСЋ РїР»РёС‚Сѓ Рё РѕРіСЂР°Р¶РґРµРЅРёСЏ; РїРѕР»РѕС‚РЅРѕ РєР»Р°РґС‘Рј С‡СѓС‚СЊ РІС‹С€Рµ
			y = 0.018
		_add_ribbon_chunked(world, batches, pts, width, y, mat)
		# С‚СЂРѕС‚СѓР°СЂС‹ РІРґРѕР»СЊ СѓР»РёС† РІ С†РµРЅС‚СЂР°Р»СЊРЅРѕР№ С‡Р°СЃС‚Рё (РєСЂРѕРјРµ РјРѕСЃС‚РѕРІ Рё РїРµС€РµС…РѕРґРЅС‹С… РґРѕСЂРѕР¶РµРє)
		if not is_bridge and hw in ["tertiary", "tertiary_link", "residential", "unclassified"]:
			for s in [1.0, -1.0]:
				# РїСЂРѕРІРµСЂСЏРµРј, С‡С‚Рѕ Р±РѕР»СЊС€Р°СЏ С‡Р°СЃС‚СЊ Р»РёРЅРёРё РІ РїСЂРµРґРµР»Р°С… РѕР±Р¶РёС‚РѕР№ Р·РѕРЅС‹
				var inside := 0
				for p in pts:
					if _in_core(float(p[0]), float(p[1])):
						inside += 1
				if inside * 2 < pts.size():
					continue
				var sw := 2.0 if hw.begins_with("tertiary") else 1.35
				var curb_off: float = (width * 0.5 + 0.08) * s
				var walk_off: float = (width * 0.5 + 0.16 + sw * 0.5) * s
				var walk_pts := _offset(pts, walk_off)
				_add_ribbon_chunked(world, batches, walk_pts, sw, WALK_Y, world.extra_mats["paving"])
				var curb_pts := _offset(pts, curb_off)
				_add_ribbon_chunked(world, batches, curb_pts, 0.17, WALK_Y + 0.004, world.extra_mats["curb"])
		# СЂР°Р·РјРµС‚РєР°: РѕСЃРµРІР°СЏ РїСЂРµСЂС‹РІРёСЃС‚Р°СЏ РЅР° РѕСЃРЅРѕРІРЅС‹С… СѓР»РёС†Р°С…
		if hw == "tertiary":
			for i in range(pts.size() - 1):
				var a := Vector2(float(pts[i][0]), float(pts[i][1]))
				var b := Vector2(float(pts[i + 1][0]), float(pts[i + 1][1]))
				var L := a.distance_to(b)
				if L < 8.0:
					continue
				var dir := (b - a) / L
				var normal := Vector2(-dir.y, dir.x)
				var t := 4.0
				while t + 2.4 < L - 2.0:
					var p0 := a + dir * t
					var p1 := a + dir * (t + 2.4)
					var mid := (p0 + p1) * 0.5
					var mb := _batch_for(world, line_batches, mid.x, mid.y)
					var w2 := 0.065
					var q0 := p0 + normal * w2
					var q1 := p0 - normal * w2
					var q2 := p1 - normal * w2
					var q3 := p1 + normal * w2
					mb.add_quad(Vector3(q0.x, y + 0.004, q0.y), Vector3(q1.x, y + 0.004, q1.y), Vector3(q2.x, y + 0.004, q2.y), Vector3(q3.x, y + 0.004, q3.y),
						MatLib.flat_material(Color(0.86, 0.84, 0.76), 0.82), Vector3.UP)
					t += 7.8
		# Р»СЋРєРё Рё Р·Р°РїР»Р°С‚С‹ РЅР° Р°СЃС„Р°Р»СЊС‚Рµ
		if hw in ["tertiary", "residential", "unclassified"] and not is_bridge:
			for i in range(pts.size() - 1):
				var a := Vector2(float(pts[i][0]), float(pts[i][1]))
				var b := Vector2(float(pts[i + 1][0]), float(pts[i + 1][1]))
				var L := a.distance_to(b)
				if L < 12.0:
					continue
				var dir := (b - a) / L
				var normal := Vector2(-dir.y, dir.x)
				var h := int(r["id"]) * 31 + i * 17
				var n := maxi(1, int(L / 34.0))
				for k in n:
					var t := L * (float(k) + 0.5) / float(n) + float((h + k * 7) % 9) - 4.0
					if t < 1.0 or t > L - 1.0:
						continue
					var p := a + dir * t + normal * (float((h + k * 13) % 5) - 2.0) * 0.6
					var mb := _batch_for(world, line_batches, p.x, p.y)
					if (h + k) % 3 == 0:
						# Р»СЋРє (РґРµСЃСЏС‚РёСѓРіРѕР»СЊРЅР°СЏ РєСЂС‹С€РєР°)
						mb.add_prism(p, Vector2(0.40, 0.40), y + 0.001, y + 0.008, 10, world.extra_mats["metal_dark"], 1.0, 0.0, true, false)
						mb.add_prism(p, Vector2(0.25, 0.25), y + 0.008, y + 0.011, 10, world.extra_mats["metal_gray"], 1.0, 0.0, true, false)
					else:
						# С‚С‘РјРЅР°СЏ Р·Р°РїР»Р°С‚Р°/СЏРјР°
						var ang := atan2(dir.y, dir.x)
						mb.add_box(Vector3(p.x, y + 0.002, p.y), Vector3(0.95 + float(k % 3) * 0.3, 0.006, 0.55 + float((h + k) % 2) * 0.25),
							world.extra_mats["asphalt_patch"], -ang + float((h + k) % 7) * 0.2)
	# Р·РµР±СЂС‹ Сѓ РєР»СЋС‡РµРІС‹С… РїРµСЂРµС…РѕРґРѕРІ
	var crossings := [
		Vector2(-90.0, 395.0), Vector2(70.0, 380.0), Vector2(-150.0, 250.0), Vector2(60.0, 120.0),
		Vector2(-170.0, 450.0), Vector2(200.0, 330.0), Vector2(-40.0, 150.0), Vector2(-390.0, 730.0),
	]
	for c in crossings:
		var nr := world.nearest_road_point(c.x, c.y)
		if float(nr.get("dist", 99.0)) > 8.0:
			continue
		var dir: Vector2 = nr["dir"]
		var normal := Vector2(-dir.y, dir.x)
		var center := Vector2(float(nr["x"]), float(nr["z"]))
		var w := float(nr["width"])
		var mb := _batch_for(world, line_batches, center.x, center.y)
		for k in 6:
			var off := -2.0 + float(k) * 0.8
			var p0 := center + dir * off - normal * (w * 0.5 - 0.8)
			var p1 := center + dir * off + normal * (w * 0.5 - 0.8)
			var w2 := 0.20
			var q0 := p0 - dir * w2
			var q1 := p0 + dir * w2
			var q2 := p1 + dir * w2
			var q3 := p1 - dir * w2
			mb.add_quad(Vector3(q0.x, ROAD_Y + 0.006, q0.y), Vector3(q1.x, ROAD_Y + 0.006, q1.y), Vector3(q2.x, ROAD_Y + 0.006, q2.y), Vector3(q3.x, ROAD_Y + 0.006, q3.y),
				MatLib.flat_material(Color(0.88, 0.86, 0.78), 0.82), Vector3.UP)
	# СЃРѕР±РёСЂР°РµРј С‡Р°РЅРєРѕРІС‹Рµ РјРµС€Рё
	var root := Node3D.new()
	root.name = "Roads"
	world.add_child(root)
	for key in batches.keys():
		var coords: PackedStringArray = String(key).split("_")
		var chunk := world.get_chunk(int(coords[0]), int(coords[1]))
		var mb: MeshBatch = batches[key]
		var lm: MeshBatch = line_batches.get(key, MeshBatch.new())
		for mat in lm.surfaces.keys():
			var src = lm.surfaces[mat]
			var dst = mb._surface(mat)
			var base: int = dst.v.size()
			dst.v.append_array(src.v)
			dst.n.append_array(src.n)
			for ii in src.idx:
				dst.idx.append(ii + base)
		mb.commit(chunk, "Roads_" + key, false)


static func _build_bridges(world: WorldBuilder) -> void:
	var root := Node3D.new()
	root.name = "Bridges"
	world.add_child(root)
	var concrete: Material = world.extra_mats["concrete"]
	var concrete_dark: Material = world.extra_mats["concrete_dark"]
	var metal: Material = world.extra_mats["metal_dark"]
	var rail_mat: Material = MatLib.flat_material(Color(0.36, 0.42, 0.40), 0.55, 0.45)
	var lamp_mat: Material = MatLib.lamp_lens_material()
	for br in world.data["bridges"]:
		var pts: Array = br["pts"]
		var hw: String = br["type"]
		var w := float(br["width"]) + 1.2
		if hw in ["footway", "path", "steps"]:
			w = float(br["width"]) + 0.4
		for i in range(pts.size() - 1):
			var a := Vector3(float(pts[i][0]), 0.0, float(pts[i][1]))
			var b := Vector3(float(pts[i + 1][0]), 0.0, float(pts[i + 1][1]))
			var dir := b - a
			var L := dir.length()
			if L < 1.0:
				continue
			dir = dir / L
			var right := dir.cross(Vector3.UP).normalized()
			if right.length() < 0.1:
				right = Vector3.RIGHT
			var yaw := atan2(dir.x, dir.z)
			var mid := (a + b) * 0.5
			var chunk := world.get_chunk_at(mid.x, mid.z)
			var mb := MeshBatch.new()
			# РїР»РёС‚Р° РјРѕСЃС‚Р°
			mb.add_box(mid + Vector3(0, -0.22, 0), Vector3(w, 0.38, L + 1.0), concrete, yaw)
			# РїСЂРѕРґРѕР»СЊРЅС‹Рµ Р±Р°Р»РєРё
			for s in [-0.3, 0.3]:
				mb.add_box(mid + right * (w * s) + Vector3(0, -0.62, 0), Vector3(0.55, 0.62, L), concrete_dark, yaw)
			# РѕРїРѕСЂС‹
			var piers := maxi(2, int(L / 24.0) + 1)
			for k in piers:
				if k == 0 or k == piers - 1:
					continue
				var t := float(k) / float(piers - 1)
				var pp: Vector3 = a.lerp(b, t)
				for s in [-0.32, 0.32]:
					var ppos: Vector3 = pp + right * (w * float(s))
					mb.add_prism(Vector2(ppos.x, ppos.z), Vector2(0.75, 0.55), -4.5, -0.85, 8, concrete, 1.0, 0.0, true, false)
				mb.add_box(pp + Vector3(0, -1.25, 0), Vector3(w * 0.86, 0.55, 1.2), concrete, yaw)
			# РѕРіСЂР°Р¶РґРµРЅРёСЏ / РїР°СЂР°РїРµС‚С‹ РїРѕ РєСЂР°СЏРј
			for s in [1.0, -1.0]:
				var side: Vector3 = mid + right * (w * 0.5 - 0.18) * float(s)
				mb.add_box(side + Vector3(0, 0.45, 0), Vector3(0.34, 0.90, L + 0.5), concrete, yaw)
				mb.add_box(side + Vector3(0, 0.94, 0), Vector3(0.22, 0.10, L + 0.5), concrete_dark, yaw)
				# РјРµС‚Р°Р»Р»РёС‡РµСЃРєРѕРµ РїРѕСЂСѓС‡РµРЅРёРµ РґР»СЏ РїРµС€РµС…РѕРґРЅС‹С… РјРѕСЃС‚РѕРІ
				if hw in ["footway", "path"]:
					mb.add_beam(side + right * 0.55 * s + Vector3(0, 0.95, 0) - dir * (L * 0.5), side + right * 0.55 * s + Vector3(0, 0.95, 0) + dir * (L * 0.5), 0.07, 0.07, rail_mat)
					var posts := maxi(2, int(L / 2.5))
					for k in posts + 1:
						var pp: Vector3 = a.lerp(b, float(k) / float(posts)) + right * 0.55 * float(s) + Vector3(0, 0.50, 0)
						mb.add_box(pp, Vector3(0.06, 1.0, 0.06), rail_mat, yaw)
			# С„РѕРЅР°СЂРЅС‹Рµ СЃС‚РѕР»Р±С‹ РЅР° РјРѕСЃС‚Сѓ (РІРёР·СѓР°Р»СЊРЅС‹Рµ) вЂ” СЃРІРµС‚ РґРѕР±Р°РІРёС‚ WorldProps
			if hw == "tertiary":
				for k in [0.25, 0.75]:
					var pp: Vector3 = a.lerp(b, k)
					for s in [1.0, -1.0]:
						var base: Vector3 = pp + right * (w * 0.5 - 0.55) * float(s)
						mb.add_prism(Vector2(base.x, base.z), Vector2(0.09, 0.09), 0.9, 5.4, 6, metal, 0.7, 0.0, true, false)
						mb.add_beam(base + Vector3(0, 5.35, 0), base + Vector3(0, 5.65, 0) - right * 1.2 * s, 0.07, 0.07, metal)
						var lamp: Vector3 = base + Vector3(0, 5.60, 0) - right * 1.25 * float(s)
						mb.add_box(lamp, Vector3(0.30, 0.12, 0.52), metal, yaw)
						mb.add_box(lamp + Vector3(0, -0.07, 0), Vector3(0.22, 0.04, 0.40), lamp_mat, yaw)
			mb.commit(chunk, "Bridge_%d" % int(br["id"]), true)
			# РєРѕР»Р»РёР·РёРё РїР°СЂР°РїРµС‚РѕРІ
			var body := StaticBody3D.new()
			body.name = "BridgeColliders_%d" % int(br["id"])
			body.collision_layer = 1
			body.collision_mask = 0
			chunk.add_child(body)
			for s in [1.0, -1.0]:
				var cs := CollisionShape3D.new()
				var bs := BoxShape3D.new()
				bs.size = Vector3(0.40, 2.6, L + 1.0)
				cs.shape = bs
				var basis := Basis(Vector3.UP, yaw)
				cs.transform = Transform3D(basis, mid + right * (w * 0.5 - 0.05) * s + Vector3(0, 1.3, 0))
				body.add_child(cs)
			# РїРѕРґСЉРµР·РґРЅС‹Рµ РѕРїРѕСЂС‹/С€РІС‹ (РІРёР·СѓР°Р»СЊРЅРѕ РЅРµ РЅСѓР¶РЅС‹, РЅРѕ РєРѕР»Р»РёР·РёСЏ Р·РµРјР»Рё СѓР¶Рµ РµСЃС‚СЊ)


static func _build_water_barriers(world: WorldBuilder) -> void:
	var body := StaticBody3D.new()
	body.name = "WaterBarriers"
	body.collision_layer = 1
	body.collision_mask = 0
	world.add_child(body)
	var bridge_segs: Array = []
	for br in world.data["bridges"]:
		var bp: Array = br["pts"]
		for i in range(bp.size() - 1):
			bridge_segs.append({"a": Vector2(float(bp[i][0]), float(bp[i][1])), "b": Vector2(float(bp[i + 1][0]), float(bp[i + 1][1])),
				"half": float(br["width"]) * 0.5 + 3.0})
	var shapes_added := 0
	# РіСЂР°РЅРёС†С‹ РїРѕР»РёРіРѕРЅРѕРІ РІРѕРґС‹
	for wp in world.data["water_polygons"]:
		var pts: Array = wp["pts"]
		for i in pts.size():
			var a := Vector2(float(pts[i][0]), float(pts[i][1]))
			var b := Vector2(float(pts[(i + 1) % pts.size()][0]), float(pts[(i + 1) % pts.size()][1]))
			var L := a.distance_to(b)
			if L < 1.2:
				continue
			var mid := (a + b) * 0.5
			# РЅРµ СЃС‚Р°РІРёРј Р·Р°СЃР»РѕРЅ Сѓ РјРѕСЃС‚РѕРІ Рё Сѓ СЃР°РјРѕР№ РєСЂРѕРјРєРё РєР°СЂС‚С‹
			var skip := false
			for bs in bridge_segs:
				if _dist_point_seg(mid, bs["a"], bs["b"]) < float(bs["half"]):
					skip = true
					break
			if skip:
				continue
			if mid.x < float(world.bounds["min_x"]) + 25.0 or mid.x > float(world.bounds["max_x"]) - 25.0 or mid.y < float(world.bounds["min_z"]) + 25.0 or mid.y > float(world.bounds["max_z"]) - 25.0:
				continue
			var seg_len := minf(L, 14.0)
			var pieces := maxi(1, int(ceil(L / seg_len)))
			for k in pieces:
				var m2 := a.lerp(b, (float(k) + 0.5) / float(pieces))
				var half_len := L / float(pieces) * 0.5 + 0.15
				var dir2 := (b - a).normalized()
				var cs := CollisionShape3D.new()
				var bs2 := BoxShape3D.new()
				bs2.size = Vector3(0.5, 6.0, half_len * 2.0)
				cs.shape = bs2
				var yaw := atan2(dir2.x, dir2.y)
				cs.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(m2.x, 3.0, m2.y))
				body.add_child(cs)
				shapes_added += 1
	# РіСЂР°РЅРёС†С‹ СЂСѓС‡СЊС‘РІ (Р»РµРЅС‚)
	for r in world.data["rivers"]:
		if r["name"] == "РЈСЂСѓРї":
			continue
		var pts: Array = r["pts"]
		var w := maxf(5.0, float(r["width"]))
		for s in [1.0, -1.0]:
			var edge := _offset(pts, (w * 0.5 + 0.4) * s)
			for i in range(edge.size() - 1):
				var a := Vector2(float(edge[i][0]), float(edge[i][1]))
				var b := Vector2(float(edge[i + 1][0]), float(edge[i + 1][1]))
				var L := a.distance_to(b)
				if L < 1.0:
					continue
				var pieces := maxi(1, int(ceil(L / 10.0)))
				for k in pieces:
					var m2 := a.lerp(b, (float(k) + 0.5) / float(pieces))
					var skip := false
					for bs in bridge_segs:
						if _dist_point_seg(m2, bs["a"], bs["b"]) < float(bs["half"]):
							skip = true
							break
					if skip:
						continue
					var cs := CollisionShape3D.new()
					var bs2 := BoxShape3D.new()
					bs2.size = Vector3(0.45, 5.0, L / float(pieces) + 0.15)
					cs.shape = bs2
					var yaw := atan2((b - a).x, (b - a).y)
					cs.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(m2.x, 2.5, m2.y))
					body.add_child(cs)
					shapes_added += 1


static func _dist_point_seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)

