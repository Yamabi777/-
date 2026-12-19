class_name WorldProps
extends RefCounted
## Уличная инфраструктура: фонари (со светом), заборы, ворота, калитки и коллизии к ним.


const MAX_LIGHTS := 280


static func build(world: WorldBuilder) -> void:
	var batches: Dictionary = {}
	var bodies: Dictionary = {}
	_build_lights(world, batches, bodies)
	_build_fences(world, batches, bodies)
	for key in batches.keys():
		var coords := String(key).split("_")
		var chunk := world.get_chunk(int(coords[0]), int(coords[1]))
		var mb: MeshBatch = batches[key]
		mb.commit(chunk, "StreetProps_" + String(key), true)
	for key in bodies.keys():
		if bodies[key].is_empty():
			continue
		var coords := String(key).split("_")
		var chunk := world.get_chunk(int(coords[0]), int(coords[1]))
		var body := StaticBody3D.new()
		body.name = "PropColliders_" + String(key)
		body.collision_layer = 1
		body.collision_mask = 0
		chunk.add_child(body)
		for sd in bodies[key]:
			var cs := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = sd["size"]
			cs.shape = box
			cs.transform = Transform3D(sd["basis"], sd["pos"])
			body.add_child(cs)
	WorldStreetLife.build(world)


static func _batch(batches: Dictionary, world: WorldBuilder, x: float, z: float) -> MeshBatch:
	var key := world.chunk_key(x, z)
	if not batches.has(key):
		batches[key] = MeshBatch.new()
	return batches[key]


static func _add_body_shape(bodies: Dictionary, world: WorldBuilder, x: float, z: float, pos: Vector3, size: Vector3, basis: Basis = Basis.IDENTITY) -> void:
	var key := world.chunk_key(x, z)
	if not bodies.has(key):
		bodies[key] = []
	bodies[key].append({"pos": pos, "size": size, "basis": basis})


static func _in_core(x: float, z: float, mx: float = 560.0, mz: float = 650.0) -> bool:
	return absf(x + 40.0) < mx and absf(z - 300.0) < mz


static func _build_lights(world: WorldBuilder, batches: Dictionary, bodies: Dictionary) -> void:
	var cands: Array = []
	var used: Array = []
	# заранее заданные фонари (площадь, парк, храм, рынок)
	for lp in world.street_lights_positions:
		var x := float(lp["x"])
		var z := float(lp["z"])
		var arm_yaw := float(lp.get("arm_yaw", 0.0))
		var arm := Vector2(cos(arm_yaw), sin(arm_yaw))
		# если ориентация не задана, направляем кронштейн к ближайшей дороге
		var nr := world.nearest_road_point(x, z)
		if float(lp.get("arm_yaw", 999.0)) == 0.0 and float(nr["dist"]) < 18.0 and String(lp.get("kind", "")) in ["square", "market", "church", "park"]:
			var to_road := Vector2(float(nr["x"]) - x, float(nr["z"]) - z)
			if to_road.length() > 0.5:
				arm = to_road.normalized()
		cands.append({"x": x, "z": z, "h": float(lp.get("height", 5.6)), "arm": arm, "kind": String(lp.get("kind", "park"))})
		used.append(Vector2(x, z))
	# автоматические фонари вдоль улиц
	for r in world.data["roads"]:
		var hw: String = r["type"]
		if hw not in ["tertiary", "residential", "unclassified"] or bool(r["bridge"]):
			continue
		var pts: Array = r["pts"]
		var width := float(r["width"])
		var step := 40.0 if hw == "tertiary" else 46.0
		var side := 1.0
		var accum := 6.0
		for i in range(pts.size() - 1):
			var a := Vector2(float(pts[i][0]), float(pts[i][1]))
			var b := Vector2(float(pts[i + 1][0]), float(pts[i + 1][1]))
			var L := a.distance_to(b)
			if L < 4.0:
				continue
			var dir := (b - a) / L
			var normal := Vector2(-dir.y, dir.x)
			var t := maxf(0.0, step - accum)
			while t < L:
				var p := a + dir * t
				if _in_core(p.x, p.y, 640.0, 720.0) and not WorldNature._in_cleared_zone(p.x, p.y):
					var off := width * 0.5 + 1.35
					var lx := p.x + normal.x * off * side
					var lz := p.y + normal.y * off * side
					if _lamp_spot_ok(world, lx, lz, used):
						var arm := Vector2(p.x - lx, p.y - lz).normalized()
						cands.append({"x": lx, "z": lz, "h": 6.6 if hw == "tertiary" else 5.9, "arm": arm, "kind": "street"})
						used.append(Vector2(lx, lz))
				side = -side
				t += step
			accum = fmod(accum + L, step)
	# геометрия и источники света
	var light_count := 0
	for c in cands:
		var x: float = c["x"]
		var z: float = c["z"]
		var h: float = c["h"]
		var arm: Vector2 = c["arm"]
		if arm.length_squared() < 0.01:
			arm = Vector2(1, 0)
		arm = arm.normalized()
		var mb := _batch(batches, world, x, z)
		var metal: Material = world.extra_mats["metal_dark"]
		mb.add_prism(Vector2(x, z), Vector2(0.14, 0.14), 0.0, 0.55, 8, metal, 0.85, 0.0, true, false)
		mb.add_prism(Vector2(x, z), Vector2(0.085, 0.085), 0.55, h, 8, metal, 0.64, 0.0, true, false)
		var head := Vector3(x + arm.x * 1.05, h + 0.20, z + arm.y * 1.05)
		mb.add_beam(Vector3(x, h - 0.08, z), head, 0.075, 0.075, metal)
		var yaw := -atan2(arm.y, arm.x)
		mb.add_box(head, Vector3(0.58, 0.16, 0.32), metal, yaw)
		mb.add_box(head + Vector3(0, -0.085, 0), Vector3(0.42, 0.045, 0.23), MatLib.lamp_lens_material(), yaw)
		_add_body_shape(bodies, world, x, z, Vector3(x, (h + 0.5) * 0.5, z), Vector3(0.32, h + 0.5, 0.32))
		var wants_light := light_count < MAX_LIGHTS and (_in_core(x, z, 660.0, 760.0) or String(c["kind"]) in ["church", "market", "square", "park"])
		if wants_light:
			var light := OmniLight3D.new()
			light.name = "StreetLight_%d" % light_count
			light.position = Vector3(head.x, head.y - 0.22, head.z)
			light.light_color = Color(1.0, 0.74, 0.46)
			light.light_energy = 0.0
			light.omni_range = 15.5 if String(c["kind"]) == "street" else 11.0
			light.omni_attenuation = 1.25
			light.shadow_enabled = false
			light.light_specular = 0.3
			light.distance_fade_enabled = true
			light.distance_fade_begin = 95.0
			light.distance_fade_length = 35.0
			world.get_chunk_at(x, z).add_child(light)
			world.lamps.append({"light": light, "energy": 2.1 if String(c["kind"]) == "street" else 1.65, "color": light.light_color})
			light_count += 1
	world.landmarks["street_light_count"] = light_count


static func _lamp_spot_ok(world: WorldBuilder, x: float, z: float, used: Array) -> bool:
	if x < float(world.bounds["min_x"]) + 6.0 or x > float(world.bounds["max_x"]) - 6.0 or z < float(world.bounds["min_z"]) + 6.0 or z > float(world.bounds["max_z"]) - 6.0:
		return false
	for u in used:
		if Vector2(x, z).distance_to(u) < 11.0:
			return false
	var nr := world.nearest_road_point(x, z)
	if float(nr["dist"]) < float(nr["width"]) * 0.5 + 0.8:
		return false
	if not world.is_clear_of_buildings(x, z, 0.9):
		return false
	return true


# ==================== Заборы и ворота ====================

static func _build_fences(world: WorldBuilder, batches: Dictionary, bodies: Dictionary) -> void:
	for bd in world.data["buildings"]:
		var id := int(bd["id"])
		if world.ENTERABLES.has(id) or WorldBuildings.is_cleared_zone(float(bd["cx"]), float(bd["cz"])):
			continue
		if String(bd["kind"]) != "house" or bool(bd["small"]) or float(bd["wall_h"]) > 3.5 or float(bd["fill"]) < 0.82:
			continue
		var cx := float(bd["cx"])
		var cz := float(bd["cz"])
		if not _in_core(cx, cz, 530.0, 590.0):
			continue
		var front: String = bd["front"]
		var out_l := InteriorBuilder._front_out(front)
		var tan_l := Vector3.UP.cross(out_l).normalized()
		var b := Basis(Vector3.UP, float(bd["rot_y"]))
		var out_w := (b * out_l).normalized()
		var tan_w := (b * tan_l).normalized()
		var face := (float(bd["d"]) * 0.5) if front in ["nz", "pz"] else (float(bd["w"]) * 0.5)
		var side_len := (float(bd["w"]) if front in ["nz", "pz"] else float(bd["d"]))
		var fence_off := 3.4
		var gate_w := 3.0
		var half_len := minf(side_len * 0.5 + 1.1, 7.2)
		var center := Vector3(cx, 0.0, cz) + out_w * (face + fence_off)
		# проверяем площадку у ворот
		var nr_gate := world.nearest_road_point(center.x, center.z)
		if float(nr_gate["dist"]) < float(nr_gate["width"]) * 0.5 + 0.45:
			continue
		if not world.is_clear_of_buildings(center.x, center.z, 1.6):
			continue
		var style := id % 3
		var mb := _batch(batches, world, center.x, center.z)
		var gate_basis := Basis(tan_w, Vector3.UP, out_w)
		# столбы у ворот
		var post_mat: Material = world.trim_mats["cream"]
		for sg in [-1.0, 1.0]:
			var pp: Vector3 = center + tan_w * (gate_w * 0.5 + 0.16) * float(sg)
			mb.add_box_basis(pp + Vector3(0, 1.02, 0), Vector3(0.42, 2.04, 0.42), gate_basis, post_mat)
			mb.add_box_basis(pp + Vector3(0, 2.10, 0), Vector3(0.56, 0.14, 0.56), gate_basis, world.extra_mats["concrete_dark"])
		# секции забора слева и справа
		for side in [-1.0, 1.0]:
			var s0 := gate_w * 0.5 + 0.36
			var s1 := half_len
			var seg_len := s1 - s0
			if seg_len < 0.8:
				continue
			var panels := maxi(1, int(ceil(seg_len / 2.3)))
			for pi in panels:
				var a := s0 + seg_len * float(pi) / float(panels)
				var c := s0 + seg_len * float(pi + 1) / float(panels)
				var mid_s: float = (a + c) * 0.5 * float(side)
				var length := c - a
				var pc: Vector3 = center + tan_w * mid_s
				var nr := world.nearest_road_point(pc.x, pc.z)
				if float(nr["dist"]) < float(nr["width"]) * 0.5 + 0.35:
					continue
				if not world.is_clear_of_buildings(pc.x, pc.z, 0.55):
					continue
				# проверка воды
				if _near_water(world, pc.x, pc.z, 1.0):
					continue
				_panel(world, mb, bodies, pc, tan_w, gate_basis, length, style, id, 1.0)
		# створки ворот (закрыты)
		for sg in [-1.0, 1.0]:
			var leaf_len := gate_w * 0.5 - 0.06
			var lc: Vector3 = center + tan_w * float(sg) * (leaf_len * 0.5 + 0.02)
			_panel(world, mb, bodies, lc, tan_w, gate_basis, leaf_len, style, id, 1.12, true, sg)


static func _near_water(world: WorldBuilder, x: float, z: float, margin: float) -> bool:
	for wp in world.data["water_polygons"]:
		var pts: Array = wp["pts"]
		if pts.size() >= 3 and WorldNature._in_poly(x, z, pts):
			return true
	return false


static func _panel(world: WorldBuilder, mb: MeshBatch, bodies: Dictionary, pc: Vector3, tan_w: Vector3, basis: Basis, length: float, style: int, id: int, height_scale: float = 1.0, is_gate: bool = false, gate_sign: float = 1.0) -> void:
	# pc — центр панели, tan_w — направление вдоль забора, basis=(X=tan,Y=up,Z=outward)
	var metal: Material = world.extra_mats["metal_dark"]
	if style == 0:
		# профнастил
		var fm: Material = world.extra_mats["fence_green"] if (id + (1 if gate_sign > 0.0 else 0)) % 2 == 0 else world.extra_mats["fence_corrugated"]
		if id % 5 == 0:
			fm = world.extra_mats["fence_brown"]
		var h := 1.72 * height_scale
		mb.add_box_basis(pc + Vector3(0, h * 0.5 + 0.06, 0), Vector3(length - 0.04, h, 0.065), basis, fm)
		# прожилины и столбы
		for yy in [0.35, h - 0.08]:
			mb.add_box_basis(pc + Vector3(0, yy, -0.065), Vector3(length, 0.07, 0.055), basis, metal)
		for sx in [-1.0, 1.0]:
			var pp: Vector3 = pc + tan_w * (length * 0.5 - 0.05) * float(sx) - basis.z * 0.09
			mb.add_prism(Vector2(pp.x, pp.z), Vector2(0.055, 0.055), 0.0, h + 0.22, 6, metal, 0.8, 0.0, true, true)
		_add_body_shape(bodies, world, pc.x, pc.z, Vector3(pc.x, h * 0.5 + 0.06, pc.z), Vector3(length, h + 0.2, 0.18), basis)
	elif style == 1:
		# штакетник
		var wood: Material = world.extra_mats["wood_fence"]
		var wdark: Material = world.extra_mats["wood_dark"]
		var h := 1.42 * height_scale
		for yy in [0.42, 1.12]:
			mb.add_box_basis(pc + Vector3(0, yy, -0.03), Vector3(length, 0.075, 0.06), basis, wdark)
		var pickets := maxi(2, int(length / 0.21))
		for k in pickets:
			var s := -length * 0.5 + (float(k) + 0.5) * length / float(pickets)
			var pp := pc + tan_w * s
			mb.add_box_basis(pp + Vector3(0, h * 0.5 + 0.04, 0.025), Vector3(0.105, h, 0.032), basis, wood)
		for sx in [-1.0, 1.0]:
			var pp2: Vector3 = pc + tan_w * (length * 0.5 - 0.04) * float(sx) - basis.z * 0.05
			mb.add_box_basis(pp2 + Vector3(0, (h + 0.25) * 0.5, 0), Vector3(0.10, h + 0.25, 0.10), basis, wdark)
		_add_body_shape(bodies, world, pc.x, pc.z, Vector3(pc.x, h * 0.5 + 0.06, pc.z), Vector3(length, h + 0.2, 0.16), basis)
	else:
		# сетчатый забор (рабица): рама + диагональная сетка
		var h := 1.56 * height_scale
		var post_mat: Material = world.extra_mats["metal_gray"]
		for sx in [-1.0, 1.0]:
			var pp: Vector3 = pc + tan_w * (length * 0.5 - 0.04) * float(sx)
			mb.add_prism(Vector2(pp.x, pp.z), Vector2(0.065, 0.065), 0.0, h + 0.22, 6, metal, 0.8, 0.0, true, true)
		mb.add_box_basis(pc + Vector3(0, h + 0.05, 0), Vector3(length, 0.055, 0.055), basis, post_mat)
		mb.add_box_basis(pc + Vector3(0, 0.28, 0), Vector3(length, 0.045, 0.045), basis, post_mat)
		var cell := 0.33
		var n := int(length / cell) + 1
		for dirn in [-1.0, 1.0]:
			for k in range(-int(h / cell) - 1, n + 1):
				var s0 := -length * 0.5 + float(k) * cell
				var a := Vector3(s0, 0.28, 0.0)
				var bb := Vector3(s0 + dirn * h, h + 0.04, 0.0)
				# обрезаем диагональ по границам панели
				var tmax := 1.0
				if dirn > 0:
					if s0 + h > length * 0.5:
						tmax = (length * 0.5 - s0) / h
					if s0 < -length * 0.5:
						continue
				else:
					if s0 - h < -length * 0.5:
						tmax = (s0 + length * 0.5) / h
					if s0 > length * 0.5:
						continue
				if tmax <= 0.05:
					continue
				var p0 := pc + tan_w * a.x + Vector3(0, a.y, 0.0)
				var p1: Vector3 = pc + tan_w * (a.x + float(dirn) * h * tmax) + Vector3(0, a.y + (h + 0.04 - 0.28) * tmax, 0.0)
				mb.add_beam(p0, p1, 0.022, 0.022, metal)
		_add_body_shape(bodies, world, pc.x, pc.z, Vector3(pc.x, h * 0.5 + 0.08, pc.z), Vector3(length, h + 0.16, 0.12), basis)
