class_name WorldStreetLife
extends RefCounted
## Указатели улиц, столбы ЛЭП с проводами, остановки, киоски и места парковки автомобилей.


static func build(world: WorldBuilder) -> void:
	_street_signs(world)
	_power_poles(world)
	_bus_stops(world)
	_kiosks(world)
	_perimeter_details(world)
	_parked_spots(world)


static func _batch(batches: Dictionary, world: WorldBuilder, x: float, z: float) -> MeshBatch:
	var key := world.chunk_key(x, z)
	if not batches.has(key):
		batches[key] = MeshBatch.new()
	return batches[key]


static func _label(parent: Node, text: String, pos: Vector3, rot_y: float, font_size: int, pixel: float, color: Color = Color(0.98, 0.95, 0.86), width: float = 0.0) -> Label3D:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.font_size = font_size
	lbl.pixel_size = pixel
	lbl.outline_size = 10
	lbl.modulate = color
	lbl.outline_modulate = Color(0.04, 0.05, 0.07, 0.9)
	lbl.shaded = false
	lbl.double_sided = true
	lbl.position = pos
	lbl.rotation.y = rot_y
	if width > 0.0:
		lbl.width = width
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(lbl)
	return lbl


static func _street_signs(world: WorldBuilder) -> void:
	var targets := [
		Vector2(-132, 338), Vector2(-48, 388), Vector2(62, 120), Vector2(-170, 450),
		Vector2(70, 380), Vector2(-300, 450), Vector2(-390, 735), Vector2(195, -900),
		Vector2(200, 330), Vector2(-480, 520), Vector2(-610, 900), Vector2(-80, -86),
		Vector2(130, 350), Vector2(10, -27), Vector2(250, 450), Vector2(-250, 620),
		# Углы вокруг парка, больницы (ЦРБ / поликлиника) и ул. Первомайской / Красной / Фрунзе / Ленина
		Vector2(-194, 200), Vector2(4, 148), Vector2(194, 92), Vector2(96, 392),
		Vector2(-179, 428), Vector2(-224, 386), Vector2(-263, 218), Vector2(26, 116),
	]
	var batches: Dictionary = {}
	for ti in targets.size():
		var t: Vector2 = targets[ti]
		var nr := world.nearest_road_point(t.x, t.y)
		if float(nr["dist"]) > 25.0:
			continue
		var rname: String = nr["name"]
		if rname == "":
			# ищем ближайшую именованную дорогу в радиусе
			for r in world.data["roads"]:
				if String(r["name"]) == "" or r["type"] in ["footway", "path", "steps"]:
					continue
				for p in r["pts"]:
					if Vector2(float(p[0]), float(p[1])).distance_to(t) < 16.0:
						rname = r["name"]
						break
				if rname != "":
					break
		if rname == "":
			continue
		var dir: Vector2 = nr["dir"]
		if dir.length_squared() < 0.1:
			dir = Vector2(1, 0)
		var normal := Vector2(-dir.y, dir.x)
		var side := 1.0 if ti % 2 == 0 else -1.0
		var px := float(nr["x"]) + normal.x * (float(nr["width"]) * 0.5 + 1.4) * side
		var pz := float(nr["z"]) + normal.y * (float(nr["width"]) * 0.5 + 1.4) * side
		if not world.is_clear_of_buildings(px, pz, 0.7):
			continue
		var chunk := world.get_chunk_at(px, pz)
		var mb := _batch(batches, world, px, pz)
		var metal: Material = world.extra_mats["metal_dark"]
		mb.add_prism(Vector2(px, pz), Vector2(0.085, 0.085), 0.0, 2.95, 8, metal, 0.8, 0.0, true, false)
		mb.add_prism(Vector2(px, pz), Vector2(0.17, 0.17), 0.0, 0.22, 8, world.extra_mats["concrete"], 0.9, 0.0, true, false)
		var facing := Vector3(dir.x, 0.0, dir.y).normalized()
		var b_sign := Basis(Vector3.UP.cross(facing).normalized(), Vector3.UP, facing)
		var board_w := clampf(float(rname.length()) * 0.135 + 0.65, 1.75, 3.1)
		var c := Vector3(px, 2.72, pz)
		mb.add_box_basis(c, Vector3(board_w + 0.10, 0.44, 0.055), b_sign, world.trim_mats["white"])
		mb.add_box_basis(c, Vector3(board_w, 0.36, 0.075), b_sign, MatLib.flat_material(Color(0.08, 0.22, 0.44), 0.55))
		# табличка на обе стороны
		for sgn in [1.0, -1.0]:
			var nrm: Vector3 = facing * float(sgn)
			var lp: Vector3 = c + nrm * 0.045
			var name_lbl := _label(chunk, rname, lp, atan2(nrm.x, nrm.z), 64, clampf(board_w / maxf(1.0, float(rname.length())) * 0.115, 0.0026, 0.0044), Color(0.98, 0.96, 0.88))
			world.sign_labels.append(name_lbl)
		# указатель «центр» под названием улицы
		var b2 := Basis(b_sign.x, Vector3.UP, facing)
		mb.add_box_basis(c + Vector3(0, -0.33, 0), Vector3(minf(board_w, 2.2), 0.24, 0.04), b2, MatLib.flat_material(Color(0.85, 0.82, 0.74), 0.6))
	for key in batches.keys():
		var coords := String(key).split("_")
		batches[key].commit(world.get_chunk(int(coords[0]), int(coords[1])), "StreetSigns_" + String(key), true)


static func _power_poles(world: WorldBuilder) -> void:
	var wanted := ["улица Ленина", "Школьная улица", "Первомайская улица", "улица Горького", "улица Фрунзе"]
	var batches: Dictionary = {}
	var wires: Dictionary = {}
	var bodies: Dictionary = {}
	var seen := {}
	for r in world.data["roads"]:
		var nm: String = r["name"]
		if not wanted.has(nm) or bool(r["bridge"]) or String(r["type"]) in ["footway", "path", "steps"]:
			continue
		var pts: Array = r["pts"]
		var width := float(r["width"])
		var prev_top := Vector3.ZERO
		var has_prev := false
		var side := 1.0 if seen.get(nm, 0) % 2 == 0 else -1.0
		seen[nm] = int(seen.get(nm, 0)) + 1
		for i in range(pts.size() - 1):
			var a := Vector2(float(pts[i][0]), float(pts[i][1]))
			var b := Vector2(float(pts[i + 1][0]), float(pts[i + 1][1]))
			var L := a.distance_to(b)
			if L < 6.0:
				continue
			var dir := (b - a) / L
			var normal := Vector2(-dir.y, dir.x) * side
			var t := 4.0
			while t < L:
				var p := a + dir * t
				var px := p.x + normal.x * (width * 0.5 + 1.85)
				var pz := p.y + normal.y * (width * 0.5 + 1.85)
				if px < float(world.bounds["min_x"]) + 5.0 or px > float(world.bounds["max_x"]) - 5.0 or pz < float(world.bounds["min_z"]) + 5.0 or pz > float(world.bounds["max_z"]) - 5.0:
					t += 36.0
					continue
				if WorldNature._in_cleared_zone(px, pz) or not world.is_clear_of_buildings(px, pz, 0.75) or false:
					has_prev = false
					t += 36.0
					continue
				var chunk := world.get_chunk_at(px, pz)
				var mb := _batch(batches, world, px, pz)
				var concrete: Material = world.extra_mats["concrete"]
				var metal: Material = world.extra_mats["metal_dark"]
				mb.add_prism(Vector2(px, pz), Vector2(0.16, 0.16), 0.0, 8.3, 6, concrete, 0.62, 0.0, true, false)
				# траверсы поперёк улицы ( вдоль normal ), чтобы провода шли над улицей/обочиной
				var arm_yaw := atan2(-normal.y, normal.x)
				mb.add_box(Vector3(px, 7.75, pz), Vector3(2.2, 0.10, 0.10), metal, arm_yaw)
				mb.add_box(Vector3(px, 8.25, pz), Vector3(1.5, 0.09, 0.09), metal, arm_yaw)
				for off in [-0.95, 0.0, 0.95]:
					var ip := Vector3(px + normal.x * off, 7.86, pz + normal.y * off)
					mb.add_prism(Vector2(ip.x, ip.z), Vector2(0.065, 0.065), ip.y, ip.y + 0.17, 7, world.trim_mats["cream"], 0.7, 0.0, true, false)
				var top := Vector3(px, 8.02, pz)
				if has_prev and prev_top.distance_to(top) < 46.0:
					# три провода с лёгким провисанием (2 сегмента); выносятся в отдельный батч,
					# который скрывается вблизи камеры, чтобы тонкие провода не перекрывали обзор
					var wmb := _batch(wires, world, px, pz)
					for off in [-0.95, 0.0, 0.95]:
						var p0 := prev_top + Vector3(normal.x * off, 0.0, normal.y * off)
						var p1 := top + Vector3(normal.x * off, 0.0, normal.y * off)
						var mid := (p0 + p1) * 0.5 + Vector3(0, -0.55, 0)
						wmb.add_beam(p0, mid, 0.022, 0.022, metal)
						wmb.add_beam(mid, p1, 0.022, 0.022, metal)
				prev_top = top
				has_prev = true
				var key := world.chunk_key(px, pz)
				if not bodies.has(key):
					bodies[key] = []
				bodies[key].append({"pos": Vector3(px, 4.2, pz), "size": Vector3(0.36, 8.4, 0.36)})
				t += 35.0
	for key in batches.keys():
		var coords := String(key).split("_")
		batches[key].commit(world.get_chunk(int(coords[0]), int(coords[1])), "PowerPoles_" + String(key), true)
	for key in wires.keys():
		var wcoords := String(key).split("_")
		var wchunk := world.get_chunk(int(wcoords[0]), int(wcoords[1]))
		var wmi: MeshInstance3D = wires[key].commit(wchunk, "PowerWires_" + String(key), false)
		wmi.visibility_range_begin = 15.0
		wmi.visibility_range_begin_margin = 3.0
	for key in bodies.keys():
		var coords := String(key).split("_")
		var chunk := world.get_chunk(int(coords[0]), int(coords[1]))
		var body := StaticBody3D.new()
		body.name = "PoleColliders_" + String(key)
		body.collision_layer = 1
		body.collision_mask = 0
		chunk.add_child(body)
		for sd in bodies[key]:
			var cs := CollisionShape3D.new()
			var bx := BoxShape3D.new()
			bx.size = sd["size"]
			cs.shape = bx
			cs.position = sd["pos"]
			body.add_child(cs)


static func _find_free_spot(world: WorldBuilder, tx: float, tz: float, radius: float) -> Vector2:
	for ring in 9:
		for k in 12:
			var a := TAU * float(k) / 12.0
			var r := float(ring) * 3.2
			var x := tx + cos(a) * r
			var z := tz + sin(a) * r
			if x < float(world.bounds["min_x"]) + 12.0 or x > float(world.bounds["max_x"]) - 12.0 or z < float(world.bounds["min_z"]) + 12.0 or z > float(world.bounds["max_z"]) - 12.0:
				continue
			if WorldNature._in_cleared_zone(x, z) or _in_any_water(world, x, z):
				continue
			if not world.is_clear_of_buildings(x, z, radius):
				continue
			var nr := world.nearest_road_point(x, z)
			if float(nr["dist"]) < float(nr["width"]) * 0.5 + radius + 0.9:
				continue
			return Vector2(x, z)
	return Vector2(-99999, -99999)


static func _in_any_water(world: WorldBuilder, x: float, z: float) -> bool:
	for wp in world.data["water_polygons"]:
		var pts: Array = wp["pts"]
		if pts.size() >= 3 and WorldNature._in_poly(x, z, pts):
			return true
	return false


static func _bus_stops(world: WorldBuilder) -> void:
	var spots := []
	for target in [Vector2(-123, 403), Vector2(68, 112), Vector2(-620, 880), Vector2(105, 376), Vector2(174, 92)]:
		var nr := world.nearest_road_point(target.x, target.y)
		if float(nr["dist"]) > 22.0:
			continue
		var dir: Vector2 = nr["dir"]
		if dir.length_squared() < 0.1:
			continue
		var normal := Vector2(-dir.y, dir.x)
		var sign_side := 1.0
		for ss in [1.0, -1.0]:
			var sx: float = float(nr["x"]) + normal.x * (float(nr["width"]) * 0.5 + 2.2) * float(ss)
			var sz: float = float(nr["z"]) + normal.y * (float(nr["width"]) * 0.5 + 2.2) * float(ss)
			if world.is_clear_of_buildings(sx, sz, 1.8) and not WorldNature._in_cleared_zone(sx, sz) and not _in_any_water(world, sx, sz):
				sign_side = ss
				break
		var bx := float(nr["x"]) + normal.x * (float(nr["width"]) * 0.5 + 2.9) * sign_side
		var bz := float(nr["z"]) + normal.y * (float(nr["width"]) * 0.5 + 2.9) * sign_side
		if not world.is_clear_of_buildings(bx, bz, 2.0):
			continue
		var tan := Vector2(-normal.y, normal.x) * sign_side
		# лёгкий сдвиг вдоль улицы, чтобы не мешать переходам
		var along := Vector2(dir.x, dir.y) * 2.4
		bx += along.x
		bz += along.y
		spots.append({"x": bx, "z": bz, "tan": tan, "out": normal * sign_side})
	var batches: Dictionary = {}
	var colliders: Dictionary = {}
	for sp in spots:
		var bx: float = sp["x"]
		var bz: float = sp["z"]
		var tan2: Vector2 = sp["tan"]
		var outw: Vector2 = sp["out"]
		var chunk := world.get_chunk_at(bx, bz)
		var mb := _batch(batches, world, bx, bz)
		var steel: Material = world.extra_mats["metal_dark"]
		var paint: Material = MatLib.flat_material(Color(0.22, 0.36, 0.46), 0.6, 0.25)
		var tan3 := Vector3(tan2.x, 0.0, tan2.y).normalized()
		var out3 := Vector3(outw.x, 0.0, outw.y).normalized()
		var b := Basis(tan3, Vector3.UP, out3)
		var base := Vector3(bx, 0.0, bz)
		# площадка и рама
		mb.add_box_basis(base + Vector3(0, 0.06, -out3.z * 0.2), Vector3(4.4, 0.12, 2.2), b, world.extra_mats["paving"])
		for sx in [-2.0, 2.0]:
			for sz in [-0.75, 0.75]:
				var pp: Vector3 = base + tan3 * float(sx) + out3 * float(sz)
				mb.add_beam(pp + Vector3(0, 0.1, 0), pp + Vector3(0, 2.55, 0), 0.08, 0.08, steel)
		# задняя стенка из профлиста (полуоткрытая) и боковая
		mb.add_box_basis(base + Vector3(0, 1.35, 0) - out3 * 0.80, Vector3(4.05, 1.35, 0.055), b, paint)
		mb.add_box_basis(base + tan3 * 2.02 + Vector3(0, 1.35, 0), Vector3(0.055, 1.35, 1.55), b, paint)
		# рекламный щит на задней стенке
		mb.add_box_basis(base + Vector3(0, 1.42, 0) - out3 * 0.765, Vector3(2.25, 1.02, 0.035), b, MatLib.flat_material(Color(0.80, 0.76, 0.62), 0.72))
		mb.add_box_basis(base + Vector3(0, 1.42, 0) - out3 * 0.745, Vector3(1.92, 0.78, 0.03), b, MatLib.flat_material(Color(0.16, 0.28, 0.42), 0.72))
		mb.add_box_basis(base + Vector3(0, 1.42, 0) - out3 * 0.725, Vector3(1.55, 0.42, 0.03), b, MatLib.flat_material(Color(0.86, 0.84, 0.76), 0.7))
		# крыша
		mb.add_box_basis(base + Vector3(0, 2.62, 0), Vector3(4.55, 0.11, 2.25), Basis(tan3, Vector3.UP, out3) * Basis(Vector3.BACK, 0.045), MatLib.flat_material(Color(0.22, 0.42, 0.36), 0.55, 0.3))
		# скамья
		mb.add_box_basis(base + Vector3(0, 0.48, 0) - out3 * 0.48, Vector3(2.9, 0.075, 0.42), b, MatLib.flat_material(Color(0.42, 0.29, 0.18), 0.82))
		for sx in [-1.2, 1.2]:
			mb.add_box_basis(base + tan3 * sx + Vector3(0, 0.28, 0) - out3 * 0.48, Vector3(0.10, 0.42, 0.38), b, steel)
		# указатель остановки
		var post := base + tan3 * 2.55 + out3 * 0.1
		mb.add_prism(Vector2(post.x, post.z), Vector2(0.055, 0.055), 0.0, 3.0, 8, steel, 0.8, 0.0, true, true)
		mb.add_box_basis(post + Vector3(0, 2.72, 0), Vector3(1.0, 0.56, 0.06), b, MatLib.flat_material(Color(0.86, 0.86, 0.82), 0.55))
		mb.add_box_basis(post + Vector3(0, 2.72, 0), Vector3(0.84, 0.40, 0.075), b, MatLib.flat_material(Color(0.10, 0.26, 0.48), 0.55))
		for sgn in [1.0, -1.0]:
			var nrm: Vector3 = out3 * float(sgn)
			world.sign_labels.append(_label(chunk, "АВТОБУС", post + Vector3(0, 2.72, 0) + nrm * 0.05, atan2(nrm.x, nrm.z), 56, 0.0028, Color(0.98, 0.96, 0.88)))
			world.sign_labels.append(_label(chunk, "ОСТАНОВКА", base + Vector3(0, 2.25, 0) + out3 * 0.85 * float(sgn), atan2(out3.x * float(sgn), out3.z * float(sgn)), 58, 0.0032, Color(0.98, 0.94, 0.82)))
		var key := world.chunk_key(bx, bz)
		if not colliders.has(key):
			colliders[key] = []
		colliders[key].append({"pos": base + Vector3(0, 1.0, 0) - out3 * 0.82, "size": Vector3(4.15, 2.0, 0.25), "basis": b})
		colliders[key].append({"pos": base + tan3 * 2.04 + Vector3(0, 1.0, 0), "size": Vector3(0.25, 2.0, 1.7), "basis": b})
		colliders[key].append({"pos": base + Vector3(0, 1.5, 0) + out3 * 0.8, "size": Vector3(0.16, 3.0, 0.16), "basis": b})
	for key in batches.keys():
		var coords := String(key).split("_")
		batches[key].commit(world.get_chunk(int(coords[0]), int(coords[1])), "BusStops_" + String(key), true)
	for key in colliders.keys():
		var coords := String(key).split("_")
		var chunk := world.get_chunk(int(coords[0]), int(coords[1]))
		var body := StaticBody3D.new()
		body.name = "BusStopColliders_" + String(key)
		body.collision_layer = 1
		body.collision_mask = 0
		chunk.add_child(body)
		for sd in colliders[key]:
			var cs := CollisionShape3D.new()
			var bx2 := BoxShape3D.new()
			bx2.size = sd["size"]
			cs.shape = bx2
			cs.transform = Transform3D(sd["basis"], sd["pos"])
			body.add_child(cs)


static func _kiosks(world: WorldBuilder) -> void:
	var specs := [
		{"target": Vector2(-124, 176), "title": "ПРЕССА И СОФТ", "color": Color(0.16, 0.32, 0.52)},
		{"target": Vector2(-260, 430), "title": "МОРОЖЕНОЕ", "color": Color(0.62, 0.24, 0.30)},
	]
	for sp in specs:
		var pos := _find_free_spot(world, sp["target"].x, sp["target"].y, 2.3)
		if pos.x < -90000.0:
			continue
		var nr := world.nearest_road_point(pos.x, pos.y)
		var to_road := Vector2(float(nr["x"]) - pos.x, float(nr["z"]) - pos.y)
		if to_road.length() < 0.1:
			to_road = Vector2(1, 0)
		var outv := to_road.normalized()
		var tanv := Vector2(-outv.y, outv.x)
		var out3 := Vector3(outv.x, 0.0, outv.y)
		var tan3 := Vector3(tanv.x, 0.0, tanv.y)
		var b := Basis(tan3, Vector3.UP, out3)
		var base := Vector3(pos.x, 0.0, pos.y)
		var chunk := world.get_chunk_at(pos.x, pos.y)
		var batch := MeshBatch.new()
		var body_mat: Material = MatLib.flat_material(sp["color"], 0.6, 0.1)
		var white: Material = world.trim_mats["cream"]
		var steel: Material = world.extra_mats["metal_dark"]
		batch.add_box_basis(base + Vector3(0, 0.10, 0), Vector3(3.1, 0.20, 2.4), b, world.extra_mats["concrete"])
		batch.add_box_basis(base + Vector3(0, 1.38, 0), Vector3(2.75, 2.45, 2.0), b, body_mat)
		# окно и дверь с торговой стороны (+out)
		batch.add_box_basis(base + Vector3(0, 1.55, 0) + out3 * 1.015, Vector3(1.55, 1.25, 0.05), b, MatLib.flat_material(Color(0.10, 0.16, 0.20), 0.15, 0.25))
		batch.add_box_basis(base + Vector3(0, 1.55, 0) + out3 * 1.025 + tan3 * 0.0, Vector3(0.055, 1.25, 0.06), b, white)
		batch.add_box_basis(base - tan3 * 0.87 + Vector3(0, 1.22, 0) + out3 * 1.015, Vector3(0.78, 2.02, 0.05), b, MatLib.flat_material(Color(0.20, 0.24, 0.27), 0.55))
		batch.add_box_basis(base - tan3 * 0.62 + Vector3(0, 1.10, 0) + out3 * 1.055, Vector3(0.045, 0.18, 0.05), b, world.trim_mats["white"])
		# прилавок-витрина и навес
		batch.add_box_basis(base + tan3 * 0.34 + Vector3(0, 0.93, 0) + out3 * 1.26, Vector3(1.55, 0.08, 0.46), b, white)
		batch.add_box_basis(base + Vector3(0, 2.72, 0) + out3 * 0.10, Vector3(3.15, 0.11, 2.55), b, white)
		batch.add_box_basis(base + Vector3(0, 2.86, 0) + out3 * 0.10, Vector3(3.3, 0.08, 2.7), b * Basis(Vector3.RIGHT, 0.06), body_mat)
		# вывеска
		var sign_y := 2.36
		batch.add_box_basis(base + Vector3(0, sign_y, 0) + out3 * 1.05, Vector3(2.45, 0.46, 0.07), b, white)
		batch.add_box_basis(base + Vector3(0, sign_y, 0) + out3 * 1.08, Vector3(2.30, 0.36, 0.075), b, MatLib.flat_material(sp["color"].darkened(0.25), 0.55))
		batch.commit(chunk, "Kiosk_%s" % str(sp["title"]).substr(0, 6), true)
		var nrm := out3
		world.sign_labels.append(_label(chunk, sp["title"], base + Vector3(0, sign_y, 0) + nrm * 1.13, atan2(nrm.x, nrm.z), 64, 0.0030, Color(0.98, 0.95, 0.85)))
		var body := StaticBody3D.new()
		body.name = "KioskCollider"
		body.collision_layer = 1
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(2.85, 2.6, 2.1)
		cs.shape = bx
		cs.transform = Transform3D(b, base + Vector3(0, 1.4, 0))
		body.add_child(cs)
		chunk.add_child(body)
		world.landmarks["kiosk_" + str(sp["title"])] = {"x": pos.x, "z": pos.y}


static func _parked_spots(world: WorldBuilder) -> void:
	var spots: Array = []
	var models := ["sedan", "suv", "classic", "hatch", "van", "sedan", "classic", "suv", "hatch"]
	var colors := [0, 1, 2, 3, 4, 5, 6, 1, 2, 3]
	# --- доступные автомобили ---
	var acc_targets := [
		{"q": Vector2(-44, 391), "near": Vector2(-70, 368), "model": "rio", "color": 0, "name": "Kia Rio у парка"},
		{"q": Vector2(-130, 400), "near": Vector2(-60, 330), "model": "suv", "color": 3, "name": "Лада Гранта"},
		{"q": Vector2(-817, 486), "near": Vector2(-838, 480), "model": "classic", "color": 2, "name": "Лада Гранта"},
	]
	for at in acc_targets:
		var q: Vector2 = at["q"]
		var nr := world.nearest_road_point(q.x, q.y)
		if float(nr["dist"]) > 40.0:
			continue
		var dir: Vector2 = nr["dir"]
		if dir.length_squared() < 0.1:
			dir = Vector2(1, 0)
		var normal := Vector2(-dir.y, dir.x)
		var center := Vector2(float(nr["x"]), float(nr["z"]))
		var near_p: Vector2 = at["near"]
		var sgn := 1.0 if (near_p - center).dot(normal) >= 0.0 else -1.0
		var off := maxf(1.0, float(nr["width"]) * 0.5 - 1.25)
		var sx := center.x + normal.x * off * sgn
		var sz := center.y + normal.y * off * sgn
		var yaw := atan2(-dir.x, -dir.y)
		spots.append({"x": sx, "z": sz, "yaw": yaw, "model": at["model"], "color": at["color"], "accessible": true, "name": String(at.get("name", "Лада Гранта"))})
	# --- декоративные припаркованные машины вдоль улиц ---
	var deco_roads := ["улица Ленина", "Красная улица", "Первомайская улица", "улица Горького", "Школьная улица", "Пионерская улица", "Союзная улица", "улица Фрунзе", "Базарная улица", "Курортная улица"]
	var di := 0
	for rname in deco_roads:
		for r in world.data["roads"]:
			if String(r["name"]) != rname or bool(r["bridge"]) or String(r["type"]) in ["footway", "path", "steps", "pedestrian"]:
				continue
			var pts: Array = r["pts"]
			if pts.size() < 2:
				continue
			var best_i := 0
			var best_len := 0.0
			for i in range(pts.size() - 1):
				var l := Vector2(float(pts[i][0]), float(pts[i][1])).distance_to(Vector2(float(pts[i + 1][0]), float(pts[i + 1][1])))
				if l > best_len:
					best_len = l
					best_i = i
			if best_len < 14.0:
				continue
			var a := Vector2(float(pts[best_i][0]), float(pts[best_i][1]))
			var b := Vector2(float(pts[best_i + 1][0]), float(pts[best_i + 1][1]))
			var dir2 := (b - a) / best_len
			var normal2 := Vector2(-dir2.y, dir2.x)
			var side := 1.0 if di % 2 == 0 else -1.0
			var t := best_len * (0.35 + 0.15 * float(di % 3))
			var p := a + dir2 * t + normal2 * (float(r["width"]) * 0.5 - 1.05) * side
			if p.x < float(world.bounds["min_x"]) + 15.0 or p.x > float(world.bounds["max_x"]) - 15.0 or p.y < float(world.bounds["min_z"]) + 15.0 or p.y > float(world.bounds["max_z"]) - 15.0:
				continue
			if not world.is_clear_of_buildings(p.x, p.y, 1.4) or _in_any_water(world, p.x, p.y):
				continue
			var ok := true
			for s in spots:
				if Vector2(float(s["x"]), float(s["z"])).distance_to(p) < 13.0:
					ok = false
					break
			if not ok:
				continue
			var yaw2 := atan2(-dir2.x, -dir2.y)
			if di % 2 == 1:
				yaw2 = atan2(dir2.x, dir2.y)
			spots.append({"x": p.x, "z": p.y, "yaw": yaw2, "model": models[di % models.size()], "color": colors[di % colors.size()], "accessible": false, "name": "Гранта"})
			di += 1
			break
	world.parked_spots = spots
	if not spots.is_empty():
		world.landmarks["car_spot"] = spots[0]


static func _perimeter_details(world: WorldBuilder) -> void:
	var batches: Dictionary = {}
	var white_paint: Material = MatLib.flat_material(Color(0.92, 0.90, 0.84), 0.78)
	var sign_blue: Material = MatLib.flat_material(Color(0.08, 0.30, 0.62), 0.50)
	var pole_mat: Material = world.extra_mats["metal_dark"]
	var flower_mats: Array = [
		MatLib.flat_material(Color(0.86, 0.24, 0.28), 0.82),
		MatLib.flat_material(Color(0.94, 0.76, 0.18), 0.82),
		MatLib.flat_material(Color(0.88, 0.42, 0.62), 0.82),
	]
	# Зебры и знаки пешеходного перехода у основных зданий вокруг парка и больницы
	var crossings := [
		Vector2(-194, 200),  # Аптека Апрель (Первомайская)
		Vector2(4, 148),     # Виктория (Первомайская)
		Vector2(194, 92),    # Отрадненская ЦРБ (Первомайская)
		Vector2(96, 392),    # Центральная поликлиника (Фрунзе)
		Vector2(-179, 428),  # Универмаг (Ленина)
		Vector2(-224, 386),  # Сбербанк (Комарова)
		Vector2(-263, 218),  # Краеведческий музей (Первомайская)
		Vector2(26, 116),    # Социальная защита (Фрунзе)
	]
	for c in crossings:
		var nr := world.nearest_road_point(c.x, c.y)
		if float(nr.get("dist", 99.0)) > 16.0:
			continue
		var dir: Vector2 = nr["dir"]
		if dir.length_squared() < 0.1:
			continue
		var normal := Vector2(-dir.y, dir.x)
		var center := Vector2(float(nr["x"]), float(nr["z"]))
		var rw := float(nr["width"])
		var mb := _batch(batches, world, center.x, center.y)
		for k in 6:
			var off := -2.0 + float(k) * 0.8
			var p0 := center + dir * off - normal * (rw * 0.5 - 0.6)
			var p1 := center + dir * off + normal * (rw * 0.5 - 0.6)
			var w2 := 0.22
			var q0 := p0 - dir * w2
			var q1 := p0 + dir * w2
			var q2 := p1 + dir * w2
			var q3 := p1 - dir * w2
			mb.add_quad(Vector3(q0.x, 0.024, q0.y), Vector3(q1.x, 0.024, q1.y), Vector3(q2.x, 0.024, q2.y), Vector3(q3.x, 0.024, q3.y), white_paint, Vector3.UP)
		# стойка знака перехода на обочине
		var sp := center + normal * (rw * 0.5 + 1.15)
		if world.is_clear_of_buildings(sp.x, sp.y, 0.6):
			mb.add_prism(sp, Vector2(0.045, 0.045), 0.0, 2.75, 6, pole_mat, 0.85, 0.0, true, false)
			var b_s := Basis(Vector3(normal.x, 0.0, normal.y).normalized(), Vector3.UP, Vector3(dir.x, 0.0, dir.y).normalized())
			mb.add_box_basis(Vector3(sp.x, 2.48, sp.y), Vector3(0.68, 0.68, 0.05), b_s, white_paint)
			mb.add_box_basis(Vector3(sp.x, 2.48, sp.y), Vector3(0.56, 0.56, 0.065), b_s, sign_blue)
	# Благоустройство у Центральной поликлиники и Отрадненской ЦРБ: скамейки, клумбы, указатель
	var care_spots := [
		{"x": 91.5, "z": 399.5, "yaw": 1.32, "label": "ПОЛИКЛИНИКА"},
		{"x": 191.5, "z": 96.5, "yaw": 0.28, "label": "БОЛЬНИЦА · ЦРБ"},
	]
	for ci in care_spots.size():
		var cs: Dictionary = care_spots[ci]
		var bx := float(cs["x"])
		var bz := float(cs["z"])
		var chunk := world.get_chunk_at(bx, bz)
		var mb := _batch(batches, world, bx, bz)
		var yaw := float(cs["yaw"])
		var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
		var right := Vector3(cos(yaw), 0.0, -sin(yaw))
		# две клумбы по краям входа
		for sgn in [-1.0, 1.0]:
			var fp := Vector3(bx, 0.0, bz) + right * (float(sgn) * 4.4)
			if not world.is_clear_of_buildings(fp.x, fp.z, 0.6):
				continue
			mb.add_box(fp + Vector3(0, 0.16, 0), Vector3(1.9, 0.32, 1.15), world.extra_mats["concrete"], yaw)
			mb.add_box(fp + Vector3(0, 0.34, 0), Vector3(1.65, 0.08, 0.90), world.extra_mats["soil_field"], yaw)
			for fi in 4:
				var foff := fp + right * (float(fi) * 0.38 - 0.57) + Vector3(0, 0.44, 0)
				mb.add_box(foff, Vector3(0.24, 0.16, 0.24), flower_mats[(fi + ci) % flower_mats.size()], yaw)
		# указатель у дороги (сбоку от входа, не перекрывая проход)
		var sp2 := Vector3(bx, 0.0, bz) + fwd * 3.2 + right * 5.8
		if world.is_clear_of_buildings(sp2.x, sp2.z, 0.6):
			mb.add_prism(Vector2(sp2.x, sp2.z), Vector2(0.06, 0.06), 0.0, 2.85, 6, pole_mat, 0.85, 0.0, true, false)
			var bs := Basis(right, Vector3.UP, fwd)
			mb.add_box_basis(sp2 + Vector3(0, 2.62, 0), Vector3(2.5, 0.48, 0.07), bs, white_paint)
			mb.add_box_basis(sp2 + Vector3(0, 2.62, 0), Vector3(2.36, 0.38, 0.085), bs, sign_blue)
			for sgn in [1.0, -1.0]:
				var nrm := fwd * float(sgn)
				world.sign_labels.append(_label(chunk, String(cs["label"]), sp2 + Vector3(0, 2.62, 0) + nrm * 0.06, atan2(nrm.x, nrm.z), 56, 0.0030, Color(0.98, 0.96, 0.90)))
	for key in batches.keys():
		var coords := String(key).split("_")
		batches[key].commit(world.get_chunk(int(coords[0]), int(coords[1])), "PerimeterDetails_" + String(key), false)
