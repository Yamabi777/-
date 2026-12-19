class_name WorldBillboards
extends RefCounted
## Баннеры и билборды по всей Отрадной: «СЛАВА ГЕРОЯМ РОССИИ!» (растяжка на стойках)
## и «ФРАБРИКА» (щит на центральной опоре). Расставляются вдоль улиц станицы.

const HEROES_TEX := "res://assets/textures/billboards/banner_heroes.png"
const FABRIKA_TEX := "res://assets/textures/billboards/billboard_fabrika.png"
const HERO_W := 3.8
const HERO_H := 1.52
const FAB_W := 5.6
const FAB_H := 2.45
const MAX_BOARDS := 32


static func build(world: WorldBuilder) -> void:
	var spots := _pick_spots(world)
	var batches: Dictionary = {}
	var panels: Array = []
	var mat_hero := _tex_mat(HEROES_TEX)
	var mat_fab := _tex_mat(FABRIKA_TEX)
	var metal: Material = world.extra_mats["metal_dark"]
	for s in spots:
		var x := float(s["x"])
		var z := float(s["z"])
		var yaw := float(s["yaw"])
		var kind := String(s["kind"])
		var mb := _batch(batches, world, x, z)
		var b := Basis(Vector3.UP, yaw)
		if kind == "heroes":
			var w := HERO_W
			var h := HERO_H
			var cy := 2.85
			for sx in [-1.0, 1.0]:
				var off: Vector3 = b * Vector3(float(sx) * (w * 0.5 + 0.06), 0.0, 0.0)
				var px := x + off.x
				var pz := z + off.z
				mb.add_prism(Vector2(px, pz), Vector2(0.075, 0.075), 0.0, cy + h * 0.5 + 0.16, 8, metal, 0.85, 0.0, true, false)
				mb.add_prism(Vector2(px, pz), Vector2(0.14, 0.14), 0.0, 0.4, 8, metal, 0.9, 0.0, true, false)
			mb.add_box_basis(Vector3(x, cy + h * 0.5 + 0.05, z), Vector3(w + 0.24, 0.07, 0.07), b, metal)
			mb.add_box_basis(Vector3(x, cy - h * 0.5 - 0.05, z), Vector3(w + 0.24, 0.07, 0.07), b, metal)
			mb.add_box_basis(Vector3(x, cy, z) - b * Vector3(0.0, 0.0, 0.045), Vector3(w + 0.08, h + 0.08, 0.05), b, metal)
			panels.append({"x": x, "z": z, "yaw": yaw, "cy": cy, "w": w, "h": h, "kind": kind})
		else:
			var w2 := FAB_W
			var h2 := FAB_H
			var cy2 := 2.95
			mb.add_prism(Vector2(x, z), Vector2(0.16, 0.16), 0.0, cy2 + h2 * 0.5 - 0.1, 10, metal, 0.8, 0.0, true, false)
			mb.add_prism(Vector2(x, z), Vector2(0.34, 0.34), 0.0, 0.35, 8, metal, 0.85, 0.0, true, false)
			mb.add_box_basis(Vector3(x, cy2, z) - b * Vector3(0.0, 0.0, 0.07), Vector3(w2 + 0.12, h2 + 0.12, 0.10), b, metal)
			mb.add_box_basis(Vector3(x, cy2 + 0.25, z) - b * Vector3(0.0, 0.0, 0.17), Vector3(0.12, 0.5, 0.22), b, metal)
			panels.append({"x": x, "z": z, "yaw": yaw, "cy": cy2, "w": w2, "h": h2, "kind": kind})
	for key in batches.keys():
		var coords := String(key).split("_")
		var chunk := world.get_chunk(int(coords[0]), int(coords[1]))
		(batches[key] as MeshBatch).commit(chunk, "Billboards_" + String(key), true)
	for p in panels:
		var chunk2 := world.get_chunk_at(float(p["x"]), float(p["z"]))
		var mi := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(float(p["w"]), float(p["h"]))
		mi.mesh = qm
		mi.name = "BillboardPanel_%s" % String(p["kind"])
		mi.material_override = mat_hero if String(p["kind"]) == "heroes" else mat_fab
		var b2 := Basis(Vector3.UP, float(p["yaw"]))
		mi.transform = Transform3D(b2, Vector3(float(p["x"]), float(p["cy"]), float(p["z"])) + b2 * Vector3(0.0, 0.0, 0.02))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chunk2.add_child(mi)
	world.landmarks["billboard_count"] = panels.size()
	world.landmarks["billboards"] = panels


static func _pick_spots(world: WorldBuilder) -> Array:
	var out: Array = []
	var used: Array = []
	var roads: Array = []
	for r in world.data["roads"]:
		var tp := String(r["type"])
		if tp in ["tertiary", "secondary", "primary", "trunk", "residential"] and not bool(r["bridge"]):
			roads.append(r)
	for r in roads:
		if out.size() >= MAX_BOARDS:
			break
		var pts: Array = r["pts"]
		if pts.size() < 2:
			continue
		var width := float(r["width"])
		var total := 0.0
		for i in range(pts.size() - 1):
			total += Vector2(float(pts[i][0]), float(pts[i][1])).distance_to(Vector2(float(pts[i + 1][0]), float(pts[i + 1][1])))
		if total < 55.0:
			continue
		for frac in [0.28, 0.72]:
			if out.size() >= MAX_BOARDS:
				break
			var dist := total * float(frac)
			var acc := 0.0
			for i in range(pts.size() - 1):
				var a := Vector2(float(pts[i][0]), float(pts[i][1]))
				var bb := Vector2(float(pts[i + 1][0]), float(pts[i + 1][1]))
				var L := a.distance_to(bb)
				if acc + L >= dist:
					var t := (dist - acc) / maxf(L, 0.001)
					var p := a.lerp(bb, t)
					var dir := (bb - a) / maxf(L, 0.001)
					var normal := Vector2(-dir.y, dir.x)
					for s in [1.0, -1.0]:
						var q := p + normal * ((width * 0.5 + 2.9) * float(s))
						if _spot_ok(world, q, used):
							var to_road := Vector2(p.x - q.x, p.y - q.y).normalized()
							var yaw := atan2(to_road.x, to_road.y)
							var kind := "heroes" if out.size() % 2 == 0 else "fabrika"
							out.append({"x": q.x, "z": q.y, "yaw": yaw, "kind": kind})
							used.append(q)
							break
					break
				acc += L
	return out


static func _spot_ok(world: WorldBuilder, q: Vector2, used: Array) -> bool:
	var margin := 26.0
	if q.x < float(world.bounds["min_x"]) + margin or q.x > float(world.bounds["max_x"]) - margin or q.y < float(world.bounds["min_z"]) + margin or q.y > float(world.bounds["max_z"]) - margin:
		return false
	for u in used:
		if q.distance_to(u) < 42.0:
			return false
	var nr := world.nearest_road_point(q.x, q.y)
	if float(nr["dist"]) < float(nr["width"]) * 0.5 + 1.5:
		return false
	if not world.is_clear_of_buildings(q.x, q.y, 1.8):
		return false
	if _in_water(world, q) or _in_water(world, q + Vector2(5, 0)) or _in_water(world, q - Vector2(5, 0)) or _in_water(world, q + Vector2(0, 5)) or _in_water(world, q - Vector2(0, 5)):
		return false
	return true


static func _in_water(world: WorldBuilder, q: Vector2) -> bool:
	for wp in world.data["water_polygons"]:
		var pts: Array = wp["pts"]
		if pts.size() < 3:
			continue
		var mnx := 1e9
		var mxx := -1e9
		var mnz := 1e9
		var mxz := -1e9
		for p in pts:
			var x := float(p[0])
			var z := float(p[1])
			if x < mnx:
				mnx = x
			if x > mxx:
				mxx = x
			if z < mnz:
				mnz = z
			if z > mxz:
				mxz = z
		if q.x < mnx or q.x > mxx or q.y < mnz or q.y > mxz:
			continue
		var pv := PackedVector2Array()
		for p in pts:
			pv.append(Vector2(float(p[0]), float(p[1])))
		if Geometry2D.is_point_in_polygon(q, pv):
			return true
	return false


static func _batch(batches: Dictionary, world: WorldBuilder, x: float, z: float) -> MeshBatch:
	var key := world.chunk_key(x, z)
	if not batches.has(key):
		batches[key] = MeshBatch.new()
	return batches[key]


static func _tex_mat(path: String) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(path) as Texture2D
	mat.roughness = 0.55
	mat.metallic = 0.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat