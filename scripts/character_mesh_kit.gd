class_name CharacterMeshKit
extends RefCounted
## Набор помощников для сборки частей персонажа на BoneAttachment3D.

static var _mesh_cache: Dictionary = {}

var skeleton: Skeleton3D
var data: CharacterData
var attachments: Dictionary = {}
var mats: Dictionary = {}


func setup(skel: Skeleton3D, d: CharacterData) -> void:
	skeleton = skel
	data = d
	_make_materials()


func _make_materials() -> void:
	var skin: Color = data.skin_color
	mats["skin"] = MatLib.local_material("plaster", skin.lightened(0.06), 8.0, 0.9)
	mats["top"] = MatLib.local_material("plaster", data.top_color, 5.0, 1.0)
	mats["top_dark"] = MatLib.local_material("plaster", data.top_color.darkened(0.22), 5.0, 1.0)
	mats["bottom"] = MatLib.local_material("plaster", data.bottom_color, 4.5, 1.0)
	mats["bottom_dark"] = MatLib.local_material("plaster", data.bottom_color.darkened(0.22), 4.5, 1.0)
	mats["bottom_light"] = MatLib.local_material("plaster", data.bottom_color.lightened(0.24), 4.5, 1.0)
	mats["camo_dark"] = MatLib.local_material("plaster", data.bottom_color.darkened(0.20), 4.5, 1.0)
	mats["camo_mid"] = MatLib.local_material("plaster", data.bottom_color.lightened(0.10), 4.5, 1.0)
	mats["patch_red"] = MatLib.flat_material(Color(0.72, 0.13, 0.12), 0.70)
	mats["patch_blue"] = MatLib.flat_material(Color(0.14, 0.28, 0.60), 0.70)
	mats["tee_grey"] = MatLib.local_material("plaster", Color(0.56, 0.55, 0.49), 5.0, 1.0)
	mats["accent"] = MatLib.local_material("plaster", data.accent_color, 5.0, 1.0)
	mats["accent_dark"] = MatLib.local_material("plaster", data.accent_color.darkened(0.28), 5.0, 1.0)
	mats["hair"] = MatLib.flat_material(data.hair_color, 0.68)
	mats["hair_light"] = MatLib.flat_material(data.hair_color.lightened(0.16), 0.65)
	mats["shoe"] = MatLib.flat_material(data.shoe_color, 0.55)
	mats["sole"] = MatLib.flat_material(data.shoe_color.lightened(0.35), 0.7)
	mats["dark"] = MatLib.flat_material(Color(0.065, 0.065, 0.075), 0.72)
	mats["light"] = MatLib.flat_material(Color(0.88, 0.86, 0.80), 0.78)
	mats["leather"] = MatLib.flat_material(Color(0.24, 0.15, 0.10), 0.64)
	mats["brown"] = MatLib.flat_material(Color(0.36, 0.23, 0.14), 0.66)
	mats["bronze"] = MatLib.flat_material(Color(0.64, 0.45, 0.21), 0.34, 0.82)
	mats["bronze_dark"] = MatLib.flat_material(Color(0.35, 0.24, 0.12), 0.46, 0.70)
	mats["steel"] = MatLib.flat_material(Color(0.60, 0.64, 0.67), 0.28, 0.86)
	mats["fur"] = MatLib.local_material("plaster", Color(0.135, 0.12, 0.11), 7.0, 1.0)
	mats["bag"] = MatLib.flat_material(Color(0.16, 0.19, 0.23), 0.78)
	mats["bag_accent"] = MatLib.local_material("plaster", data.accent_color.darkened(0.35), 5.0, 1.0)
	mats["cloak"] = MatLib.flat_material(data.accent_color.darkened(0.12), 0.96, 0.0, Color.BLACK, 0.0, true)
	mats["cloak_lining"] = MatLib.flat_material(data.accent_color.darkened(0.38), 0.95, 0.0, Color.BLACK, 0.0, true)
	mats["white"] = MatLib.flat_material(Color(0.9, 0.9, 0.87), 0.8)
	mats["gold"] = MatLib.flat_material(Color(0.82, 0.62, 0.22), 0.32, 0.85)


func _att(bone: String) -> BoneAttachment3D:
	if attachments.has(bone):
		return attachments[bone]
	var a := BoneAttachment3D.new()
	a.name = "ATT_" + bone
	skeleton.add_child(a)
	a.bone_name = bone
	attachments[bone] = a
	return a


func _mat(m: Variant) -> Material:
	if m is Material:
		return m
	return mats.get(str(m), mats["top"])


func part(bone: String, node_name: String, mesh: Mesh, mat: Variant, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, sc: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var a := _att(bone)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = _mat(mat)
	mi.position = pos
	mi.rotation = rot
	mi.scale = sc
	a.add_child(mi)
	return mi


static func cached_loft(key: String, rings: Array, segs: int, exponent: float = 1.0, smooth: bool = true, caps: bool = true) -> ArrayMesh:
	if not _mesh_cache.has(key):
		_mesh_cache[key] = ProcMesh.loft(rings, segs, null, exponent, smooth, caps)
	return _mesh_cache[key]


func loft(bone: String, node_name: String, key: String, rings: Array, segs: int, mat: Variant, exponent: float = 1.0, smooth: bool = true, caps: bool = true, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := cached_loft(key, rings, segs, exponent, smooth, caps)
	return part(bone, node_name, m, mat, pos, rot)


static func cached_box(key: String, size: Vector3, bevel: float = 0.0) -> ArrayMesh:
	if not _mesh_cache.has(key):
		if bevel > 0.0:
			_mesh_cache[key] = ProcMesh.bevel_box(size, null, bevel)
		else:
			_mesh_cache[key] = ProcMesh.box(size, null)
	return _mesh_cache[key]


func box(bone: String, node_name: String, size: Vector3, mat: Variant, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, bevel: float = 0.012, sc: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var key := "b|%.3f|%.3f|%.3f|%.3f" % [size.x, size.y, size.z, bevel]
	return part(bone, node_name, cached_box(key, size, bevel), mat, pos, rot, sc)


static func cached_cyl(key: String, rb: float, rt: float, h: float, sides: int) -> ArrayMesh:
	if not _mesh_cache.has(key):
		_mesh_cache[key] = ProcMesh.cylinder(rb, rt, h, sides, null, true)
	return _mesh_cache[key]


func cyl(bone: String, node_name: String, rb: float, rt: float, h: float, sides: int, mat: Variant, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var key := "c|%.3f|%.3f|%.3f|%d" % [rb, rt, h, sides]
	return part(bone, node_name, cached_cyl(key, rb, rt, h, sides), mat, pos, rot)
