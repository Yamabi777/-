class_name CarGranta
extends RefCounted
## Импортная модель Lada Granta (Sketchfab, автор Ilya, лицензия CC BY 4.0, https://sketchfab.com/3d-models/lada-granta-922d4ffb8a4647728830be45d846cca5).
## Адаптирует GLB под соглашения VehicleBody3D: перед модели (+Z в GLB) разворачивается на -Z,
## колёса вынимаются в собственные узлы-пивоты (поворот руля + вращение), материалы фар/стопов/краски — свои на машину.

const MODEL_PATH := "res://assets/models/cars/lada_granta.glb"
const Z_OFFSET := 0.110
const Y_OFFSET := -0.008
const WHEEL_RADIUS := 0.298


static func available() -> bool:
	return ResourceLoader.exists(MODEL_PATH)


static func build(parent: Node3D, paint_col: Color) -> Dictionary:
	var ps: PackedScene = load(MODEL_PATH) as PackedScene
	if ps == null:
		return {}
	var inst := ps.instantiate() as Node3D
	if inst == null:
		return {}
	var holder := Node3D.new()
	holder.name = "GrantaModel"
	parent.add_child(holder)
	holder.position = Vector3(0.0, Y_OFFSET, Z_OFFSET)
	holder.rotation.y = PI
	holder.add_child(inst)

	var meshes: Array = []
	_gather_meshes(inst, meshes)
	var wheel_nodes: Array = []
	_gather_wheels(inst, wheel_nodes)

	var mats: Dictionary = {}
	_setup_materials(meshes, paint_col, mats)
	var wheels: Array = _setup_wheels(holder, inst, meshes, wheel_nodes)
	return {
		"head_mat": mats.get("head_mat"),
		"tail_mat": mats.get("tail_mat"),
		"paint_mat": mats.get("paint_mat"),
		"steering_wheel": null,
		"wheels": wheels,
		"holder": holder,
		"model_inst": inst,
	}


static func _gather_meshes(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_gather_meshes(c, out)


static func _gather_wheels(n: Node, out: Array) -> void:
	if n is Node3D and String(n.name).begins_with("Wheel"):
		out.append(n)
	for c in n.get_children():
		_gather_wheels(c, out)


static func _clear_owners(n: Node) -> void:
	n.owner = null
	for c in n.get_children():
		_clear_owners(c)


static func _rel_xform(anc: Node3D, n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != anc:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t


static func _setup_materials(meshes: Array, paint_col: Color, out: Dictionary) -> void:
	var paint: StandardMaterial3D = null
	var head: StandardMaterial3D = null
	var tail: StandardMaterial3D = null
	for m in meshes:
		var mi := m as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for si in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(si) as StandardMaterial3D
			if mat == null:
				continue
			var nm := mat.resource_name
			var ov: StandardMaterial3D = null
			if nm == "Granta_Main_Color":
				if paint == null:
					paint = mat.duplicate() as StandardMaterial3D
					paint.resource_name = "GrantaPaint"
					paint.albedo_color = paint_col
					paint.metallic = 0.55
					paint.roughness = 0.30
					paint.metallic_specular = 0.55
					paint.clearcoat_enabled = true
					paint.clearcoat = 0.55
					paint.clearcoat_roughness = 0.12
				ov = paint
			elif nm == "Granta_Headlights" or nm == "Granta_Main_Lights" or nm == "Granta_Under_Lights":
				if head == null:
					head = mat.duplicate() as StandardMaterial3D
					head.resource_name = "GrantaHeadlights"
					head.albedo_color = Color(0.72, 0.74, 0.77)
					head.metallic = 0.1
					head.roughness = 0.25
					head.emission_enabled = true
					head.emission = Color(1.0, 0.93, 0.80)
					head.emission_energy_multiplier = 0.10
				ov = head
			elif nm == "Granta_Brake__Gab_Lights":
				if tail == null:
					tail = mat.duplicate() as StandardMaterial3D
					tail.resource_name = "GrantaBrakeLights"
					tail.emission_enabled = true
					tail.emission = Color(1.0, 0.07, 0.03)
					tail.emission_energy_multiplier = 0.22
				ov = tail
			if ov != null:
				mi.set_surface_override_material(si, ov)
	out["head_mat"] = head
	out["tail_mat"] = tail
	out["paint_mat"] = paint


static func _setup_wheels(holder: Node3D, inst: Node3D, meshes: Array, wheel_nodes: Array) -> Array:
	var result: Array = []
	# базис ровного колеса из модели: локальный X — поперечная ось (ось вращения)
	var wheel_basis := Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0))
	for w in wheel_nodes:
		var wn := w as Node3D
		if wn == null:
			continue
		# геометрический центр колеса в его локальных координатах (меши-дети смещены вдоль оси X)
		var lo := Vector3(1e9, 1e9, 1e9)
		var hi := Vector3(-1e9, -1e9, -1e9)
		var found := false
		for m in meshes:
			var mi := m as MeshInstance3D
			if mi == null:
				continue
			var is_child := false
			var q: Node = mi
			while q != null:
				if q == wn:
					is_child = true
					break
				q = q.get_parent()
			if not is_child:
				continue
			var box: AABB = _rel_xform(wn, mi) * mi.get_aabb()
			lo = lo.min(box.position)
			hi = hi.max(box.end)
			found = true
		if not found:
			continue
		var c_local := (lo + hi) * 0.5
		var t_w := _rel_xform(holder, wn)
		var center := t_w * c_local
		var is_front := center.z > 0.0
		var steer := Node3D.new()
		steer.name = "WheelSteer_%s" % String(wn.name).replace(" ", "_")
		holder.add_child(steer)
		steer.position = center
		var spin := Node3D.new()
		spin.name = "WheelSpin"
		steer.add_child(spin)
		_clear_owners(wn)
		var old_parent := wn.get_parent()
		if old_parent != null:
			old_parent.remove_child(wn)
		spin.add_child(wn)
		wn.transform = Transform3D(wheel_basis, -(wheel_basis * c_local))
		result.append({"steer": steer, "spin": spin, "front": is_front, "center": center})
	return result
