extends SceneTree
## Экспорт собранного мира «Отрадная — Центр» для Unity-порта.
## Запуск: Godot --headless --path <godot_root> --script res://tools/export_unity_world.gd
## Пишет в res://OtradnayaUnity/Assets/StreamingAssets/world/: nodes.json, info.json, world.bin, текстуры.

const OUT_DIR := "res://OtradnayaUnity/Assets/StreamingAssets/world"

var bin := PackedByteArray()
var materials: Dictionary = {}
var material_objs: Array = []
var material_list: Array = []
var tex_paths: Dictionary = {}
var nodes_out: Array = []
var colliders_out: Array = []
var labels_out: Array = []
var lights_out: Array = []
var fx_out: Array = []
var doors_out: Array = []
var rings_out: Array = []
var lamp_energy: Dictionary = {}
var stats := {"nodes": 0, "mm": 0, "verts": 0, "tris": 0, "surfaces": 0, "colliders": 0, "labels": 0, "lights": 0, "doors": 0, "rings": 0, "fx": 0}
var _skip_nodes: Dictionary = {}
var _nav_spots: Array = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	var world := WorldBuilder.new()
	root.add_child(world)
	await process_frame
	world.build_all()
	await process_frame
	var nav: Dictionary = NavBuilder.build(world, world)
	_nav_spots = nav.get("spots", [])
	print("export: world built ms=", Time.get_ticks_msec() - t0, " nav_spots=", _nav_spots.size())
	for entry in world.lamps:
		var l: Variant = entry.get("light")
		if l != null and is_instance_valid(l):
			lamp_energy[l.get_instance_id()] = float(entry.get("energy", 1.0))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	# особые узлы: двери и кольца-качели
	for d in get_nodes_in_group("doors"):
		export_door(d)
		_skip_nodes[d.get_instance_id()] = true
	for r in get_nodes_in_group("ring_seats"):
		export_ring(r)
		_skip_nodes[r.get_instance_id()] = true
	_traverse(world)
	var info := _collect_info(world)
	_write_json(OUT_DIR + "/nodes.json", {"materials": material_list, "nodes": nodes_out})
	_write_json(OUT_DIR + "/scene.json", {"colliders": colliders_out, "labels": labels_out, "lights": lights_out, "fx": fx_out, "doors": doors_out, "rings": rings_out})
	_write_json(OUT_DIR + "/info.json", info)
	var f := FileAccess.open(OUT_DIR + "/world.bin", FileAccess.WRITE)
	f.store_buffer(bin)
	f.close()
	# текстуры
	for rel in tex_paths.keys():
		var src := "res://assets/textures/" + String(rel)
		if not FileAccess.file_exists(src):
			continue
		var dst := OUT_DIR + "/textures/" + String(rel)
		var dir := dst.get_base_dir()
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
		DirAccess.copy_absolute(ProjectSettings.globalize_path(src), ProjectSettings.globalize_path(dst))
	# копия world_data.json для геймплея
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR + "/../data"))
	DirAccess.copy_absolute(ProjectSettings.globalize_path("res://data/world_data.json"), ProjectSettings.globalize_path(OUT_DIR + "/../data/world_data.json"))
	print("export: done ms=", Time.get_ticks_msec() - t0, " stats=", stats, " bin_bytes=", bin.size(), " materials=", material_list.size(), " textures=", tex_paths.size())
	quit()


static func sanitize(v: Variant) -> Variant:
	if v is Vector3:
		return [v.x, v.y, v.z]
	if v is Vector2:
		return [v.x, v.y]
	if v is Color:
		return [v.r, v.g, v.b, v.a]
	if v is Quaternion:
		return [v.x, v.y, v.z, v.w]
	if v is Basis:
		var e: Vector3 = (v as Basis).get_euler()
		return [e.x, e.y, e.z]
	if v is Transform3D:
		return {"p": [v.origin.x, v.origin.y, v.origin.z], "e": sanitize(v.basis)}
	if v is Dictionary:
		var out := {}
		for k in v.keys():
			var ks := str(k)
			if v[k] is Object:
				continue
			out[ks] = sanitize(v[k])
		return out
	if v is Array:
		var arr: Array = []
		for e in v:
			if e is Object:
				arr.append(null)
			else:
				arr.append(sanitize(e))
		return arr
	return v


func _write_json(path: String, data: Variant) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()


func _material_id(mat: Material) -> int:
	if mat == null:
		return 0
	var key := mat.get_instance_id()
	if materials.has(key):
		return int(materials[key])
	var id := material_list.size()
	materials[key] = id
	material_objs.append(mat)
	var d := {
		"id": id, "name": mat.resource_name, "class": mat.get_class(),
		"albedo": [1, 1, 1, 1], "texture": "", "roughness": 0.8, "metallic": 0.0,
		"emission": [0, 0, 0], "emission_energy": 0.0, "transparency": 0, "scissor": 0.0,
		"cull_mode": 0, "unshaded": false, "vertex_color": false, "triplanar": false,
		"uv_scale": [1, 1, 1], "is_water": false, "is_lamp_lens": false, "is_glass": false,
	}
	if mat is ShaderMaterial and (mat as ShaderMaterial).shader != null and (mat as ShaderMaterial).shader.resource_path.ends_with("water.gdshader"):
		d["is_water"] = true
		d["albedo"] = [0.05, 0.30, 0.42, 0.82]
		d["roughness"] = 0.08
	elif mat is StandardMaterial3D:
		var m := mat as StandardMaterial3D
		d["albedo"] = [m.albedo_color.r, m.albedo_color.g, m.albedo_color.b, m.albedo_color.a]
		if m.albedo_texture != null and m.albedo_texture.resource_path != "":
			var rp := m.albedo_texture.resource_path
			var idx := rp.find("assets/textures/")
			if idx >= 0:
				var rel := rp.substr(idx + "assets/textures/".length())
				d["texture"] = rel
				tex_paths[rel] = true
		d["roughness"] = m.roughness
		d["metallic"] = m.metallic
		d["emission"] = [m.emission.r, m.emission.g, m.emission.b]
		d["emission_energy"] = m.emission_energy_multiplier if m.emission_enabled else 0.0
		d["transparency"] = int(m.transparency)
		d["scissor"] = m.alpha_scissor_threshold if m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else 0.0
		d["cull_mode"] = int(m.cull_mode)
		d["unshaded"] = m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
		d["vertex_color"] = m.vertex_color_use_as_albedo
		d["triplanar"] = m.uv1_triplanar
		d["uv_scale"] = [m.uv1_scale.x, m.uv1_scale.y, m.uv1_scale.z]
		if m.resource_name == "WindowGlass":
			d["is_glass"] = true
		if m.resource_name == "LampLens":
			d["is_lamp_lens"] = true
	material_list.append(d)
	return id


func _append_part(mesh: Mesh, si: int, mat: Material, xf: Transform3D, local_space: bool = false) -> Dictionary:
	var arrays := mesh.surface_get_arrays(si)
	if arrays.size() < Mesh.ARRAY_MAX or arrays[Mesh.ARRAY_VERTEX] == null:
		return {}
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var vcount := verts.size()
	if vcount == 0:
		return {}
	var norms: PackedVector3Array = PackedVector3Array()
	if arrays[Mesh.ARRAY_NORMAL] != null:
		norms = arrays[Mesh.ARRAY_NORMAL]
	var cols: PackedColorArray = PackedColorArray()
	var has_color: bool = arrays[Mesh.ARRAY_COLOR] != null and (arrays[Mesh.ARRAY_COLOR] as PackedColorArray).size() == vcount
	if has_color:
		cols = arrays[Mesh.ARRAY_COLOR]
	var uvs: PackedVector2Array = PackedVector2Array()
	var has_uv: bool = arrays[Mesh.ARRAY_TEX_UV] != null and (arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array).size() == vcount
	if has_uv:
		uvs = arrays[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = PackedInt32Array()
	if arrays[Mesh.ARRAY_INDEX] != null and (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() > 0:
		idx = arrays[Mesh.ARRAY_INDEX]
	if idx.is_empty():
		idx.resize(vcount)
		for i in vcount:
			idx[i] = i
	var basis := xf.basis.orthonormalized()
	var off := bin.size()
	# количество и флаги пишем в JSON; бинарно: вершины, затем uint32 индексы
	var stride_floats := 6 + (4 if has_color else 0) + (2 if has_uv else 0)
	bin.resize(off + vcount * stride_floats * 4 + idx.size() * 4)
	var p := off
	for i in vcount:
		var v := verts[i]
		var n := norms[i] if norms.size() == vcount else Vector3.UP
		if not local_space:
			v = xf * v
			n = (basis * n).normalized()
		bin.encode_float(p, v.x); p += 4
		bin.encode_float(p, v.y); p += 4
		bin.encode_float(p, v.z); p += 4
		bin.encode_float(p, n.x); p += 4
		bin.encode_float(p, n.y); p += 4
		bin.encode_float(p, n.z); p += 4
		if has_color:
			var c := cols[i]
			bin.encode_float(p, c.r); p += 4
			bin.encode_float(p, c.g); p += 4
			bin.encode_float(p, c.b); p += 4
			bin.encode_float(p, c.a); p += 4
		if has_uv:
			var uv := uvs[i]
			bin.encode_float(p, uv.x); p += 4
			bin.encode_float(p, uv.y); p += 4
	for i in idx.size():
		bin.encode_u32(p, idx[i]); p += 4
	stats["verts"] += vcount
	stats["tris"] += idx.size() / 3
	stats["surfaces"] += 1
	return {"mat": _material_id(mat), "vcount": vcount, "icount": idx.size(), "has_color": has_color, "has_uv": has_uv, "off": off}


func _export_mi_parts(mi: MeshInstance3D, xf: Transform3D, local_space: bool = false) -> Array:
	var parts: Array = []
	var mesh: Mesh = mi.mesh
	if mesh == null:
		return parts
	for si in mesh.get_surface_count():
		var mat: Material = mi.get_active_material(si)
		if mat == null:
			mat = mesh.surface_get_material(si)
		var part := _append_part(mesh, si, mat, xf, local_space)
		if not part.is_empty():
			parts.append(part)
	return parts


func _export_mm_parts(mmi: MultiMeshInstance3D, xf: Transform3D, local_space: bool = true) -> Array:
	var parts: Array = []
	var mesh: Mesh = mmi.multimesh.mesh if mmi.multimesh != null else null
	if mesh == null:
		return parts
	for si in mesh.get_surface_count():
		var mat: Material = mmi.material_override
		if mat == null:
			mat = mesh.surface_get_material(si)
		var part := _append_part(mesh, si, mat, xf, local_space)
		if not part.is_empty():
			parts.append(part)
	return parts


func _chunk_of(n: Node, world: Node) -> String:
	var c := n
	while c != null and c != world:
		var nm := String(c.name)
		if nm.begins_with("Chunk_"):
			return nm
		c = c.get_parent()
	return "root"


func _traverse(n: Node, world: Node = null) -> void:
	if n == null:
		return
	if _skip_nodes.has(n.get_instance_id()):
		return
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh != null and mi.is_visible_in_tree() or (mi.mesh != null and not mi.is_visible_in_tree() and not (mi.name in ["Ring", "Rods"])):
			var parts := _export_mi_parts(mi, mi.global_transform)
			if not parts.is_empty():
				nodes_out.append({"name": String(mi.name), "parent": String(mi.get_parent().name), "chunk": _chunk_of(mi, world), "parts": parts})
				stats["nodes"] += 1
	elif n is MultiMeshInstance3D:
		var mmi := n as MultiMeshInstance3D
		var mm := mmi.multimesh
		if mm != null and mm.mesh != null:
			var parts2 := _export_mm_parts(mmi, Transform3D.IDENTITY, true)
			if not parts2.is_empty():
				var xfs := PackedFloat32Array()
				xfs.resize(mm.instance_count * 16)
				for i in mm.instance_count:
					var t: Transform3D = mmi.global_transform * mm.get_instance_transform(i)
					var k := i * 16
					xfs[k] = t.basis.x.x; xfs[k + 1] = t.basis.y.x; xfs[k + 2] = t.basis.z.x; xfs[k + 3] = t.origin.x
					xfs[k + 4] = t.basis.x.y; xfs[k + 5] = t.basis.y.y; xfs[k + 6] = t.basis.z.y; xfs[k + 7] = t.origin.y
					xfs[k + 8] = t.basis.x.z; xfs[k + 9] = t.basis.y.z; xfs[k + 10] = t.basis.z.z; xfs[k + 11] = t.origin.z
					xfs[k + 12] = 0.0; xfs[k + 13] = 0.0; xfs[k + 14] = 0.0; xfs[k + 15] = 1.0
				nodes_out.append({"name": String(mmi.name), "parent": String(mmi.get_parent().name), "chunk": _chunk_of(mmi, world), "mm": true, "parts": parts2, "count": mm.instance_count, "vis_end": mmi.visibility_range_end, "xforms": Array(xfs)})
				stats["mm"] += 1
				stats["nodes"] += 1
	elif n is StaticBody3D:
		var body := n as StaticBody3D
		for c in body.get_children():
			if c is CollisionShape3D:
				_export_shape(c as CollisionShape3D)
	elif n is Label3D:
		var lb := n as Label3D
		labels_out.append({
			"text": lb.text, "pos": sanitize(lb.global_position), "euler": sanitize(lb.global_transform.basis.orthonormalized()),
			"font_size": lb.font_size, "pixel_size": lb.pixel_size, "modulate": sanitize(lb.modulate),
			"outline": lb.outline_size, "outline_color": sanitize(lb.outline_modulate),
			"billboard": lb.billboard, "no_depth": lb.no_depth_test, "shaded": lb.shaded, "double_sided": lb.double_sided,
		})
		stats["labels"] += 1
	elif n is OmniLight3D:
		var ol := n as OmniLight3D
		lights_out.append({
			"pos": sanitize(ol.global_position), "color": sanitize(ol.light_color), "energy": ol.light_energy,
			"range": ol.omni_range, "lamp": lamp_energy.has(ol.get_instance_id()), "lamp_energy": float(lamp_energy.get(ol.get_instance_id(), ol.light_energy)),
			"name": String(ol.name), "shadow": ol.shadow_enabled,
		})
		stats["lights"] += 1
	elif n is SpotLight3D:
		var sl := n as SpotLight3D
		lights_out.append({
			"pos": sanitize(sl.global_position), "color": sanitize(sl.light_color), "energy": sl.light_energy,
			"range": sl.spot_range, "angle": sl.spot_angle, "lamp": false, "name": String(sl.name), "spot": true,
		})
		stats["lights"] += 1
	elif n is GPUParticles3D or n is CPUParticles3D:
		fx_out.append({"name": String(n.name), "pos": sanitize(n.global_position), "kind": String(n.name), "amount": int(n.get("amount")) if n.get("amount") != null else 0})
		stats["fx"] += 1
	for c in n.get_children():
		if c.get_parent() == n:
			_traverse(c, world)


func _export_shape(cs: CollisionShape3D) -> void:
	if cs.disabled or cs.shape == null:
		return
	var xf := cs.global_transform
	var sh := cs.shape
	if sh is BoxShape3D:
		var s: Vector3 = (sh as BoxShape3D).size
		colliders_out.append({"type": "box", "size": [s.x, s.y, s.z], "pos": sanitize(xf.origin), "euler": sanitize(xf.basis.orthonormalized())})
		stats["colliders"] += 1
	elif sh is CylinderShape3D:
		var cy := sh as CylinderShape3D
		colliders_out.append({"type": "cylinder", "radius": cy.radius, "height": cy.height, "pos": sanitize(xf.origin), "euler": sanitize(xf.basis.orthonormalized())})
		stats["colliders"] += 1


func export_door(d: Node) -> void:
	if not (d is HouseDoor):
		return
	var dr := d as HouseDoor
	var width := 1.0
	var height := 2.1
	var center := Vector3(0.5, 1.06, 0.0)
	for c in dr.get_children():
		if String(c.name) == "Swing":
			for cc in c.get_children():
				if cc is CollisionShape3D and (cc as CollisionShape3D).shape is BoxShape3D:
					var bs := (cc as CollisionShape3D).shape as BoxShape3D
					width = bs.size.x
					height = bs.size.y
					center = (cc as CollisionShape3D).position
	var leaf: MeshInstance3D = null
	for c in dr.get_children():
		if String(c.name) == "Swing":
			for cc in c.get_children():
				if cc is MeshInstance3D:
					leaf = cc as MeshInstance3D
	var parts: Array = []
	if leaf != null and leaf.mesh != null:
		parts = _export_mi_parts(leaf, Transform3D.IDENTITY, true)
	doors_out.append({"title": dr.title, "pos": sanitize(dr.global_position), "euler": sanitize(dr.global_transform.basis.orthonormalized()),
		"swing": dr.swing_angle, "width": width, "height": height, "center": [center.x, center.y, center.z], "parts": parts})
	stats["doors"] += 1


func export_ring(r: Node) -> void:
	if not (r is RingSwing):
		return
	var rs := r as RingSwing
	var parts: Array = []
	var ring_col := [0.2, 0.6, 0.3, 1.0]
	for c in rs.get_children():
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			if String(mi.name) == "Rods":
				var lp := _export_mi_parts(mi, mi.transform, true)
				parts.append_array(lp)
			elif String(mi.name) == "Ring" and mi.material_override != null and mi.material_override is StandardMaterial3D:
				var mc := (mi.material_override as StandardMaterial3D).albedo_color
				ring_col = [mc.r, mc.g, mc.b, mc.a]
	rings_out.append({"pos": sanitize(rs.global_position), "yaw": rs.global_rotation.y, "facing": rs.facing, "hang": rs.hang_len, "parts": parts, "ring_color": ring_col})
	stats["rings"] += 1


func _collect_info(world: WorldBuilder) -> Dictionary:
	var buildings: Array = []
	for id in world.building_by_id.keys():
		var bd: Dictionary = world.building_by_id[id]
		var item: Dictionary = sanitize(bd)
		item["enterable"] = WorldBuilder.ENTERABLES.has(int(id))
		buildings.append(item)
	var enterables := {}
	for id in WorldBuilder.ENTERABLES.keys():
		enterables[str(id)] = sanitize(WorldBuilder.ENTERABLES[id])
	var spots: Array = []
	for sp in world.parked_spots:
		spots.append(sanitize(sp))
	var nav: Array = []
	for p in _nav_spots:
		var v: Vector3 = p
		nav.append([v.x, v.y, v.z])
	var labels_all: Array = []
	for lb in world.sign_labels:
		if lb != null and is_instance_valid(lb) and lb is Label3D:
			labels_all.append((lb as Label3D).text)
	return {
		"bounds": sanitize(world.bounds),
		"world_min": sanitize(world.world_min), "world_max": sanitize(world.world_max),
		"chunk_size": WorldBuilder.CHUNK_SIZE,
		"landmarks": sanitize(world.landmarks),
		"park_info": sanitize(world.park_info),
		"parked_spots": spots, "nav_spots": nav,
		"enterables": enterables, "buildings": buildings,
		"sign_texts": labels_all,
		"built": world.built,
	}
