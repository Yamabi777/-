class_name CharacterMeshBuilder
extends RefCounted
## Сборка внешности персонажа на скиновом меше male_base_mesh.glb:
## одежда, кожа, волосы и обувь раскрашиваются по вершинам (vertex color),
## лицо (глаза, брови, нос, рот, уши), причёски, кепка, капюшон, воротники, манжеты,
## пояса, принты, нашивки, камуфляж, клетка и обувь добавляются как скиновые примитивы
## к нужным костям — один меш + один материал на персонажа.

const BASE_SCENE := "res://assets/models/characters/male_base_mesh.glb"

const HEAD_BONE := "spine.005"
const NECK_BONE := "spine.004"
const CHEST_BONE := "spine.003"
const HIPS_BONE := "spine"


class Acc:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var bone: int = 0

	func _quad(a: int, b: int, c: int, d: int) -> void:
		idx.append(a)
		idx.append(b)
		idx.append(c)
		idx.append(a)
		idx.append(c)
		idx.append(d)

	func box(center: Vector3, size: Vector3, col: Color, rot: Vector3 = Vector3.ZERO) -> void:
		var b := Basis.from_euler(rot)
		var h := size * 0.5
		var axes := [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)]
		for ai in 3:
			for sgn in [1.0, -1.0]:
				var n: Vector3 = axes[ai] * float(sgn)
				var u: Vector3 = axes[(ai + 1) % 3]
				var v: Vector3 = axes[(ai + 2) % 3]
				if u.cross(v).dot(n) < 0.0:
					v = -v
				var base := verts.size()
				var n_w := (b * n).normalized()
				for cu in [-1.0, 1.0]:
					for cv in [-1.0, 1.0]:
						var p: Vector3 = n * h[ai] + u * (h[(ai + 1) % 3] * float(cu)) + v * (h[(ai + 2) % 3] * float(cv))
						verts.append(center + b * p)
						norms.append(n_w)
						cols.append(col)
				idx.append(base)
				idx.append(base + 2)
				idx.append(base + 1)
				idx.append(base + 1)
				idx.append(base + 2)
				idx.append(base + 3)

	func ellipsoid(center: Vector3, radii: Vector3, col: Color, rot: Vector3 = Vector3.ZERO, segs: int = 10, rings: int = 5) -> void:
		ellipsoid_b(center, radii, col, Basis.from_euler(rot), segs, rings)

	func ellipsoid_b(center: Vector3, radii: Vector3, col: Color, b: Basis, segs: int = 10, rings: int = 5) -> void:
		var base := verts.size()
		for i in rings + 1:
			var phi := -PI * 0.5 + PI * float(i) / float(rings)
			var cp := cos(phi)
			var sp := sin(phi)
			for j in segs:
				var a := TAU * float(j) / float(segs)
				var d := Vector3(cp * cos(a), sp, cp * sin(a))
				var p := Vector3(d.x * radii.x, d.y * radii.y, d.z * radii.z)
				verts.append(center + b * p)
				var n0 := Vector3(d.x / maxf(radii.x, 0.0001), d.y / maxf(radii.y, 0.0001), d.z / maxf(radii.z, 0.0001)).normalized()
				norms.append((b * n0).normalized())
				cols.append(col)
		for i in rings:
			for j in segs:
				var j2 := (j + 1) % segs
				var a0 := base + i * segs + j
				var b0 := base + i * segs + j2
				var c0 := base + (i + 1) * segs + j2
				var d0 := base + (i + 1) * segs + j
				idx.append(a0)
				idx.append(d0)
				idx.append(c0)
				idx.append(a0)
				idx.append(c0)
				idx.append(b0)

	func ring(center: Vector3, rx: float, rz: float, thick: float, h: float, col: Color, segs: int = 12, rot: Vector3 = Vector3.ZERO) -> void:
		ring_b(center, rx, rz, thick, h, col, Basis.from_euler(rot), segs)

	func ring_b(center: Vector3, rx: float, rz: float, thick: float, h: float, col: Color, b: Basis, segs: int = 12) -> void:
		var base := verts.size()
		var irx := maxf(0.004, rx - thick)
		var irz := maxf(0.004, rz - thick)
		var hh := h * 0.5
		for j in segs:
			var a := TAU * float(j) / float(segs)
			var ca := cos(a)
			var sa := sin(a)
			var outer := Vector3(rx * ca, 0.0, rz * sa)
			var inner := Vector3(irx * ca, 0.0, irz * sa)
			var n_out := Vector3(ca / maxf(rx, 0.001), 0.0, sa / maxf(rz, 0.001)).normalized()
			var n_in := -Vector3(ca / maxf(irx, 0.001), 0.0, sa / maxf(irz, 0.001)).normalized()
			verts.append(center + b * (outer + Vector3(0.0, hh, 0.0)))
			norms.append((b * n_out).normalized())
			cols.append(col)
			verts.append(center + b * (outer - Vector3(0.0, hh, 0.0)))
			norms.append((b * n_out).normalized())
			cols.append(col)
			verts.append(center + b * (inner + Vector3(0.0, hh, 0.0)))
			norms.append((b * n_in).normalized())
			cols.append(col)
			verts.append(center + b * (inner - Vector3(0.0, hh, 0.0)))
			norms.append((b * n_in).normalized())
			cols.append(col)
		for j in segs:
			var j2 := (j + 1) % segs
			var o_t := base + j * 4
			var o_b := base + j * 4 + 1
			var i_t := base + j * 4 + 2
			var i_b := base + j * 4 + 3
			var o2_t := base + j2 * 4
			var o2_b := base + j2 * 4 + 1
			var i2_t := base + j2 * 4 + 2
			var i2_b := base + j2 * 4 + 3
			_quad(o_t, o_b, o2_b, o2_t)
			_quad(i_t, i2_t, i2_b, i_b)
			_quad(o_t, o2_t, i2_t, i_t)
			_quad(o_b, i_b, i2_b, o2_b)


static func build(data: CharacterData, skel: Skeleton3D, mi: MeshInstance3D) -> Dictionary:
	var src: Array = mi.mesh.surface_get_arrays(0)
	var orig_verts: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var verts: PackedVector3Array = (src[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	var norms: PackedVector3Array = (src[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
	var bones_in: PackedInt32Array = src[Mesh.ARRAY_BONES]
	var weights_in: PackedFloat32Array = src[Mesh.ARRAY_WEIGHTS]
	var idx_in: PackedInt32Array = src[Mesh.ARRAY_INDEX]
	var vcount := verts.size()

	var skin: Color = data.skin_color
	var hair: Color = data.hair_color
	var top: Color = data.top_color
	var bottom: Color = data.bottom_color
	var accent: Color = data.accent_color
	var shoe: Color = data.shoe_color
	var acc_list: Array = []
	for a in data.accessories:
		acc_list.append(String(a))
	var outfit: String = data.outfit_style
	var hair_style: String = data.hair_style
	var oversize: bool = outfit == "oversize_tee"
	var short_sleeve: bool = oversize
	var barefoot: bool = "barefoot" in acc_list
	var shorts: bool = oversize
	var loose_top := 0.006
	match outfit:
		"bomber": loose_top = 0.014
		"zip_hoodie": loose_top = 0.014
		"hoodie": loose_top = 0.016
		"coat": loose_top = 0.022
		"oversize_tee": loose_top = 0.022
		_: loose_top = 0.006
	if "oversize" in acc_list:
		loose_top = 0.019
	var loose_bottom := 0.006
	if "jeans_wide" in acc_list:
		loose_bottom = 0.014
	elif shorts:
		loose_bottom = 0.012

	var colors := PackedColorArray()
	colors.resize(vcount)
	for vi in vcount:
		var best_w := -1.0
		var best_b := 0
		for k in 4:
			var w := weights_in[vi * 4 + k]
			if w > best_w:
				best_w = w
				best_b = bones_in[vi * 4 + k]
		var bn := skel.get_bone_name(best_b)
		var p := verts[vi]
		var col := skin
		var kind := 0
		if bn == HEAD_BONE:
			var is_face: bool = p.x > 0.012 and p.y > 0.706 and p.y < 0.888 and absf(p.z) < 0.074
			if p.y > 0.722 and not is_face:
				col = hair
				kind = 4
			elif hair_style == "hood_up":
				# лицо в тени капюшона
				col = skin.darkened(0.26)
			else:
				col = skin
		elif bn == NECK_BONE:
			col = skin
		elif bn.begins_with("upper_arm") or bn.begins_with("forearm") or bn.begins_with("hand") or bn.begins_with("f_") or bn.begins_with("thumb"):
			if bn.begins_with("upper_arm") and not short_sleeve:
				col = top
				kind = 1
			elif bn.begins_with("forearm") and not short_sleeve:
				col = top
				kind = 1
			elif bn.begins_with("upper_arm") and short_sleeve and absf(p.z) <= 0.315:
				col = top
				kind = 1
			else:
				col = skin
		elif bn.begins_with("thigh") or bn.begins_with("shin") or bn.begins_with("foot") or bn.begins_with("toe") or bn.begins_with("heel") or bn.begins_with("pelvis"):
			if bn.begins_with("foot") or bn.begins_with("toe") or bn.begins_with("heel"):
				if barefoot:
					col = skin
				else:
					col = shoe
					kind = 3
			elif bn.begins_with("shin"):
				if shorts:
					col = skin
				else:
					col = bottom
					kind = 2
			else:
				col = bottom
				kind = 2
		else:
			# торс: spine, spine.001..003, shoulder.*
			if oversize:
				col = top
				kind = 1
			elif p.y >= 0.055:
				col = top
				kind = 1
			else:
				col = bottom
				kind = 2
		# лёгкое запечённое AO / градиент по высоте и складкам — модели выглядят объёмнее без нагрузки на GPU
		var ao := 1.0
		if bn == NECK_BONE:
			ao *= 0.90
		elif bn == HEAD_BONE and p.y < 0.745 and p.x > 0.0:
			ao *= 0.91
		elif bn.begins_with("thigh") and p.y > -0.06:
			ao *= 0.91
		elif bn.begins_with("shin") and p.y > -0.46:
			ao *= 0.94
		elif bn.begins_with("upper_arm") and absf(p.z) < 0.24:
			ao *= 0.92
		elif (bn == "spine" or bn == "spine.001") and p.y >= 0.03 and p.y <= 0.11:
			ao *= 0.91
		elif bn.begins_with("foot") and p.y < -0.94:
			ao *= 0.88
		colors[vi] = Color(col.r * ao, col.g * ao, col.b * ao, col.a)
		if kind == 1:
			verts[vi] = p + norms[vi] * loose_top
		elif kind == 2:
			verts[vi] = p + norms[vi] * loose_bottom
		elif kind == 4:
			verts[vi] = p + norms[vi] * 0.006

	# ==================== ДЕТАЛИ ====================
	var accs := {}
	var white := Color(0.90, 0.90, 0.88)
	var black := Color(0.06, 0.065, 0.075)
	var hair_l: Color = hair.lightened(0.16)
	var hair_d: Color = hair.darkened(0.22)
	var top_d: Color = top.darkened(0.22)
	var bot_l: Color = bottom.lightened(0.10)
	var bot_d: Color = bottom.darkened(0.24)

	var head_acc := _acc(accs, skel, HEAD_BONE)
	_build_face(head_acc, skin, hair, data)
	_build_hair(hair_style, accs, skel, data, hair, hair_l, hair_d, top, top_d, accent, white, black)
	_build_shoes(accs, skel, data, acc_list, shoe, white)
	_build_trims(accs, skel, data, acc_list, orig_verts, top, top_d, bottom, bot_d, accent, white, top_d)
	_build_hero_details(accs, skel, data, accent, white)

	var chest := _acc(accs, skel, CHEST_BONE)

	# --- застёжка-молния и принты ---
	if "zip" in acc_list or outfit == "zip_hoodie" or outfit == "hoodie":
		var zip_col: Color = accent
		if outfit == "hoodie" and "zip" not in acc_list:
			zip_col = top.lightened(0.14)
		for i in 9:
			var yy := 0.10 + 0.057 * float(i)
			var fx := _front_x(orig_verts, yy, 0.0, 0.035, 0.055)
			chest.box(Vector3(fx + 0.006, yy, 0.0), Vector3(0.010, 0.050, 0.014), zip_col)
	if "hoodie_print" in acc_list:
		_build_print_2020(chest, orig_verts, white, white)
	if "box" in acc_list:
		_build_cardboard_box(accs, skel)
	if "tee_logo" in acc_list:
		var fy := 0.575
		chest.box(Vector3(_front_x(orig_verts, fy, 0.0, 0.04, 0.04) + 0.006, fy, 0.0), Vector3(0.010, 0.030, 0.050), white)
	if "patches" in acc_list:
		_build_patches(accs, skel, chest, orig_verts, white, black)
	if "hoodie_pocket" in acc_list:
		var py := 0.235
		chest.box(Vector3(_front_x(orig_verts, py, 0.0, 0.06, 0.08) + 0.004, py, 0.0), Vector3(0.010, 0.095, 0.190), top_d)
	if "hood_pull" in acc_list:
		chest.box(Vector3(-0.108, 0.660, 0.0), Vector3(0.085, 0.095, 0.200), top_d, Vector3(0.0, 0.0, 0.15))
		chest.ellipsoid(Vector3(-0.090, 0.716, 0.0), Vector3(0.058, 0.042, 0.095), top, Vector3.ZERO, 10, 4)
	if "crossbag" in acc_list:
		chest.box(Vector3(_front_x(orig_verts, 0.42, 0.0, 0.14, 0.10) + 0.014, 0.42, 0.0), Vector3(0.014, 0.52, 0.034), Color(0.12, 0.10, 0.09), Vector3(0.62, 0.0, 0.0))
		var hips := _acc(accs, skel, HIPS_BONE)
		hips.box(Vector3(-0.035, 0.03, 0.165), Vector3(0.16, 0.15, 0.075), Color(0.14, 0.11, 0.09))
	if "scarf" in acc_list:
		chest.ring(Vector3(0.010, 0.665, 0.0), 0.095, 0.088, 0.045, 0.070, accent, 12)
		var sx := _front_x(orig_verts, 0.53, -0.055, 0.06, 0.05)
		chest.box(Vector3(sx + 0.008, 0.53, -0.055), Vector3(0.014, 0.19, 0.060), accent.darkened(0.2))
	if "backpack" in acc_list:
		chest.box(Vector3(-0.200, 0.44, 0.0), Vector3(0.135, 0.330, 0.250), Color(0.14, 0.17, 0.21))
		chest.ellipsoid(Vector3(-0.205, 0.545, 0.0), Vector3(0.075, 0.060, 0.115), accent.darkened(0.15), Vector3.ZERO, 10, 4)
		for sgn in [-1.0, 1.0]:
			var sz: float = 0.070 * float(sgn)
			for i in 3:
				var yy2 := 0.36 + 0.085 * float(i)
				chest.box(Vector3(_front_x(orig_verts, yy2, sz, 0.05, 0.03) + 0.005, yy2, sz), Vector3(0.010, 0.095, 0.030), accent.darkened(0.25))
	if "camo" in acc_list:
		_build_camo(accs, skel, orig_verts, bottom, bot_d, bot_l)
	if "plaid" in acc_list:
		_build_plaid(accs, skel, orig_verts, bottom, bot_l, bot_d)

	# ==================== СБОРКА МЕША ====================
	var out_v := verts
	var out_n := norms
	var out_c := colors
	var out_b := PackedInt32Array()
	out_b.resize(vcount * 4)
	for i in vcount * 4:
		out_b[i] = bones_in[i]
	var out_w := PackedFloat32Array()
	out_w.resize(vcount * 4)
	for i in vcount * 4:
		out_w[i] = weights_in[i]
	var out_i := PackedInt32Array()
	out_i.append_array(idx_in)
	var extra_tris := 0
	for bname in accs.keys():
		var acc := accs[bname] as Acc
		var base_v := out_v.size()
		out_v.append_array(acc.verts)
		out_n.append_array(acc.norms)
		out_c.append_array(acc.cols)
		var bi := acc.bone
		for i in acc.verts.size():
			out_b.append(bi)
			out_b.append(0)
			out_b.append(0)
			out_b.append(0)
			out_w.append(1.0)
			out_w.append(0.0)
			out_w.append(0.0)
			out_w.append(0.0)
		for ii in acc.idx.size():
			out_i.append(base_v + acc.idx[ii])
		extra_tris += acc.idx.size() / 3

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = out_v
	arrays[Mesh.ARRAY_NORMAL] = out_n
	arrays[Mesh.ARRAY_COLOR] = out_c
	arrays[Mesh.ARRAY_BONES] = out_b
	arrays[Mesh.ARRAY_WEIGHTS] = out_w
	arrays[Mesh.ARRAY_INDEX] = out_i
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := StandardMaterial3D.new()
	mat.resource_name = "CharacterVertexColor_%s" % data.character_id
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.78
	mat.metallic = 0.0
	mat.metallic_specular = 0.34
	mat.rim_enabled = true
	mat.rim = 0.30
	mat.rim_tint = 0.35
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, mat)
	mi.mesh = mesh
	mi.material_override = null
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return {"verts": out_v.size(), "tris": out_i.size() / 3, "extra_tris": extra_tris}


static func _acc(accs: Dictionary, skel: Skeleton3D, bone_name: String) -> Acc:
	if accs.has(bone_name):
		return accs[bone_name] as Acc
	var a := Acc.new()
	var bi := skel.find_bone(bone_name)
	a.bone = bi if bi >= 0 else 0
	accs[bone_name] = a
	return a


static func _front_x(orig: PackedVector3Array, y: float, z: float, ty: float, tz: float) -> float:
	var best := -1e9
	for v in orig:
		if absf(v.y - y) <= ty and absf(v.z - z) <= tz and v.x > best:
			best = v.x
	if best < -1e8:
		return 0.15
	return best


# ==================== ЛИЦО ====================

static func _build_face(h: Acc, skin: Color, hair: Color, data: CharacterData) -> void:
	var eye_white := Color(0.95, 0.94, 0.92)
	var iris := Color(0.30, 0.19, 0.11)
	if data.hair_color.v > 0.34:
		iris = Color(0.33, 0.43, 0.52)
	var pupil := Color(0.035, 0.035, 0.045)
	var lip: Color = skin.lerp(Color(0.62, 0.27, 0.25), 0.42)
	var lip_d: Color = lip.darkened(0.16)
	var skin_d: Color = skin.darkened(0.10)
	var skin_dd: Color = skin.darkened(0.22)
	var blade: Color = skin
	for sgn in [-1.0, 1.0]:
		var s: float = float(sgn)
		var z: float = 0.034 * s
		# глаз: белок, радужка, зрачок, блик
		h.ellipsoid(Vector3(0.087, 0.838, z), Vector3(0.024, 0.019, 0.023), eye_white, Vector3.ZERO, 10, 5)
		h.ellipsoid(Vector3(0.103, 0.838, z), Vector3(0.011, 0.013, 0.0125), iris, Vector3.ZERO, 8, 4)
		h.ellipsoid(Vector3(0.109, 0.838, z), Vector3(0.0055, 0.0075, 0.0065), pupil, Vector3.ZERO, 6, 3)
		h.ellipsoid(Vector3(0.1125, 0.842, z + 0.003 * s), Vector3(0.0028, 0.0028, 0.0028), Color(1.0, 1.0, 1.0), Vector3.ZERO, 5, 3)
		# верхнее веко (кожаная складка)
		h.box(Vector3(0.090, 0.852, z), Vector3(0.030, 0.010, 0.048), skin_d, Vector3(0.0, 0.0, -0.08))
		# бровь
		h.box(Vector3(0.098, 0.870, z + 0.004 * s), Vector3(0.018, 0.012, 0.050), hair, Vector3(0.0, -0.10 * s, 0.10))
		# ухо и внутренняя раковина
		h.ellipsoid(Vector3(0.002, 0.815, 0.090 * s), Vector3(0.032, 0.044, 0.017), skin_d, Vector3(0.0, 0.0, 0.0), 8, 5)
		h.ellipsoid(Vector3(0.012, 0.815, 0.095 * s), Vector3(0.014, 0.024, 0.010), skin_dd, Vector3.ZERO, 6, 3)
		# крылья носа
		h.ellipsoid(Vector3(0.101, 0.795, 0.014), Vector3(0.011, 0.010, 0.010), skin_d, Vector3.ZERO, 6, 3)
		h.ellipsoid(Vector3(0.101, 0.795, -0.014), Vector3(0.011, 0.010, 0.010), skin_d, Vector3.ZERO, 6, 3)
	# спинка и кончик носа
	h.box(Vector3(0.095, 0.822, 0.0), Vector3(0.024, 0.062, 0.028), blade, Vector3(0.0, 0.0, -0.10))
	h.ellipsoid(Vector3(0.111, 0.797, 0.0), Vector3(0.016, 0.015, 0.021), skin_d, Vector3.ZERO, 8, 4)
	# губы
	h.ellipsoid(Vector3(0.097, 0.768, 0.0), Vector3(0.009, 0.007, 0.026), lip, Vector3.ZERO, 8, 4)
	h.ellipsoid(Vector3(0.097, 0.757, 0.0), Vector3(0.010, 0.009, 0.022), lip_d, Vector3.ZERO, 8, 4)
	# подбородок чуть выделен
	h.ellipsoid(Vector3(0.083, 0.722, 0.0), Vector3(0.020, 0.020, 0.034), skin, Vector3.ZERO, 8, 4)


# ==================== ВОЛОСЫ И ГОЛОВНЫЕ УБОРЫ ====================

static func _build_hair(style: String, accs: Dictionary, skel: Skeleton3D, data: CharacterData, hair: Color, hair_l: Color, hair_d: Color, top: Color, top_d: Color, accent: Color, white: Color, black: Color) -> void:
	var h := _acc(accs, skel, HEAD_BONE)
	match style:
		"short_fringe":
			h.ellipsoid(Vector3(0.004, 0.906, 0.0), Vector3(0.113, 0.086, 0.103), hair, Vector3.ZERO, 12, 6)
			h.ellipsoid(Vector3(-0.066, 0.846, 0.0), Vector3(0.050, 0.090, 0.090), hair_d, Vector3.ZERO, 10, 4)
			# чёлка набок, не закрывает глаза и брови
			h.ellipsoid(Vector3(0.080, 0.893, 0.0), Vector3(0.036, 0.034, 0.086), hair, Vector3.ZERO, 10, 4)
			h.ellipsoid(Vector3(0.087, 0.884, -0.044), Vector3(0.030, 0.028, 0.042), hair, Vector3(0.0, 0.0, -0.15), 8, 4)
			h.ellipsoid(Vector3(0.087, 0.888, 0.045), Vector3(0.028, 0.024, 0.036), hair_l, Vector3.ZERO, 8, 4)
			h.ellipsoid(Vector3(0.010, 0.858, 0.086), Vector3(0.080, 0.062, 0.026), hair, Vector3.ZERO, 8, 4)
			h.ellipsoid(Vector3(0.010, 0.858, -0.086), Vector3(0.080, 0.062, 0.026), hair, Vector3.ZERO, 8, 4)
			h.box(Vector3(0.030, 0.815, 0.083), Vector3(0.048, 0.060, 0.020), hair)
			h.box(Vector3(0.030, 0.815, -0.083), Vector3(0.048, 0.060, 0.020), hair)
		"curly":
			h.ellipsoid(Vector3(0.0, 0.914, 0.0), Vector3(0.114, 0.088, 0.105), hair, Vector3.ZERO, 12, 6)
			for i in 16:
				var a := TAU * float(i) / 16.0
				var cx := 0.002 + cos(a) * 0.100
				var cz := sin(a) * 0.094
				var cy := 0.900 + 0.026 * sin(float(i) * 2.3)
				if cx > 0.050 and absf(cz) < 0.050 and cy < 0.932:
					continue
				var rr := 0.034 + 0.008 * float(i % 3)
				h.ellipsoid(Vector3(cx, cy, cz), Vector3(rr, rr, rr), hair if i % 4 != 0 else hair_l, Vector3.ZERO, 8, 4)
			for i in 10:
				var a2 := PI * (0.25 + 1.5 * float(i) / 9.0)
				var lx := 0.004 + cos(a2) * 0.094
				var lz := sin(a2) * 0.088
				var ly := 0.846 + 0.020 * sin(float(i) * 1.7)
				if lx > 0.045 and absf(lz) < 0.055:
					continue
				var rr2 := 0.033 + 0.007 * float(i % 2)
				h.ellipsoid(Vector3(lx, ly, lz), Vector3(rr2, rr2, rr2), hair if i % 3 != 0 else hair_d, Vector3.ZERO, 8, 4)
		"shag":
			h.ellipsoid(Vector3(0.002, 0.914, 0.0), Vector3(0.122, 0.090, 0.110), hair, Vector3.ZERO, 12, 6)
			h.ellipsoid(Vector3(-0.058, 0.836, 0.0), Vector3(0.062, 0.105, 0.100), hair, Vector3.ZERO, 10, 5)
			h.ellipsoid(Vector3(0.002, 0.810, 0.092), Vector3(0.078, 0.086, 0.030), hair, Vector3.ZERO, 8, 4)
			h.ellipsoid(Vector3(0.002, 0.810, -0.092), Vector3(0.078, 0.086, 0.030), hair, Vector3.ZERO, 8, 4)
			h.ellipsoid(Vector3(0.082, 0.900, 0.0), Vector3(0.046, 0.040, 0.098), hair, Vector3.ZERO, 10, 4)
			for i in 6:
				var fz := -0.070 + 0.028 * float(i)
				var fl := 0.020 + 0.010 * float((i * 3 + 1) % 3)
				h.ellipsoid(Vector3(0.094, 0.880 - fl * 0.30, fz), Vector3(0.030, 0.026 + fl * 0.25, 0.026), hair if i % 2 == 0 else hair_l, Vector3(0.0, 0.0, -0.18), 8, 4)
			h.box(Vector3(0.020, 0.738, 0.088), Vector3(0.066, 0.060, 0.030), hair_d)
			h.box(Vector3(0.020, 0.738, -0.088), Vector3(0.066, 0.060, 0.030), hair_d)
		"cap_fringe":
			h.ellipsoid(Vector3(0.080, 0.893, 0.0), Vector3(0.034, 0.030, 0.084), hair, Vector3.ZERO, 10, 4)
			h.ellipsoid(Vector3(0.088, 0.884, -0.046), Vector3(0.028, 0.026, 0.040), hair, Vector3.ZERO, 8, 4)
			h.ellipsoid(Vector3(0.088, 0.888, 0.047), Vector3(0.026, 0.022, 0.034), hair_l, Vector3.ZERO, 8, 4)
			h.ellipsoid(Vector3(0.010, 0.846, 0.086), Vector3(0.064, 0.052, 0.024), hair, Vector3.ZERO, 8, 4)
			h.ellipsoid(Vector3(0.010, 0.846, -0.086), Vector3(0.064, 0.052, 0.024), hair, Vector3.ZERO, 8, 4)
			h.ellipsoid(Vector3(-0.062, 0.846, 0.0), Vector3(0.048, 0.075, 0.082), hair_d, Vector3.ZERO, 10, 4)
			# кепка
			var cap_col := accent
			h.ellipsoid(Vector3(0.004, 0.945, 0.0), Vector3(0.112, 0.066, 0.101), cap_col, Vector3.ZERO, 12, 5)
			h.box(Vector3(0.004, 0.940, 0.0), Vector3(0.220, 0.052, 0.200), cap_col)
			h.box(Vector3(0.134, 0.922, 0.0), Vector3(0.115, 0.016, 0.158), cap_col, Vector3(0.0, 0.0, -0.10))
			h.ellipsoid(Vector3(0.114, 0.955, 0.0), Vector3(0.009, 0.016, 0.038), white, Vector3.ZERO, 8, 3)
			h.ellipsoid(Vector3(0.115, 0.955, 0.0), Vector3(0.009, 0.008, 0.020), cap_col, Vector3.ZERO, 6, 3)
		"long_part":
			h.ellipsoid(Vector3(0.004, 0.922, 0.0), Vector3(0.114, 0.072, 0.104), hair, Vector3.ZERO, 12, 6)
			h.ellipsoid(Vector3(-0.078, 0.800, 0.0), Vector3(0.052, 0.200, 0.092), hair, Vector3.ZERO, 10, 5)
			h.box(Vector3(-0.074, 0.600, 0.0), Vector3(0.034, 0.190, 0.150), hair_d)
			h.ellipsoid(Vector3(0.010, 0.760, 0.094), Vector3(0.056, 0.195, 0.030), hair, Vector3.ZERO, 10, 5)
			h.ellipsoid(Vector3(0.010, 0.760, -0.094), Vector3(0.056, 0.195, 0.030), hair, Vector3.ZERO, 10, 5)
			h.box(Vector3(0.058, 0.690, 0.090), Vector3(0.042, 0.110, 0.028), hair)
			h.box(Vector3(0.058, 0.690, -0.090), Vector3(0.042, 0.110, 0.028), hair)
			h.ellipsoid(Vector3(0.085, 0.902, 0.062), Vector3(0.026, 0.030, 0.050), hair, Vector3.ZERO, 8, 4)
			h.ellipsoid(Vector3(0.085, 0.902, -0.062), Vector3(0.026, 0.030, 0.050), hair, Vector3.ZERO, 8, 4)
			h.box(Vector3(0.030, 0.948, 0.0), Vector3(0.024, 0.016, 0.170), hair_l)
		"hood_up":
			h.box(Vector3(-0.098, 0.855, 0.0), Vector3(0.078, 0.275, 0.220), top)
			h.ellipsoid(Vector3(0.002, 0.945, 0.0), Vector3(0.122, 0.062, 0.118), top, Vector3.ZERO, 12, 5)
			h.box(Vector3(0.012, 0.832, 0.114), Vector3(0.192, 0.255, 0.042), top)
			h.box(Vector3(0.012, 0.832, -0.114), Vector3(0.192, 0.255, 0.042), top)
			h.ellipsoid(Vector3(0.086, 0.926, 0.0), Vector3(0.040, 0.030, 0.105), top, Vector3.ZERO, 10, 4)
			h.box(Vector3(0.002, 0.695, 0.0), Vector3(0.205, 0.090, 0.215), top_d)
			h.ellipsoid(Vector3(0.084, 0.900, 0.0), Vector3(0.020, 0.020, 0.070), hair_d, Vector3.ZERO, 8, 3)
		"shag_long":
			# пышные взъерошенные волосы, чёлка закрывает глаза (ПГФ)
			h.ellipsoid(Vector3(0.000, 0.918, 0.0), Vector3(0.128, 0.098, 0.114), hair, Vector3.ZERO, 12, 6)
			h.ellipsoid(Vector3(0.030, 0.955, 0.020), Vector3(0.080, 0.050, 0.080), hair_l, Vector3(0.0, 0.3, 0.2), 10, 4)
			h.ellipsoid(Vector3(-0.030, 0.960, -0.020), Vector3(0.070, 0.045, 0.075), hair, Vector3(0.2, -0.3, -0.1), 10, 4)
			h.ellipsoid(Vector3(-0.060, 0.836, 0.0), Vector3(0.064, 0.110, 0.102), hair, Vector3.ZERO, 10, 5)
			h.ellipsoid(Vector3(0.002, 0.812, 0.092), Vector3(0.080, 0.090, 0.030), hair, Vector3.ZERO, 8, 4)
			h.ellipsoid(Vector3(0.002, 0.812, -0.092), Vector3(0.080, 0.090, 0.030), hair, Vector3.ZERO, 8, 4)
			# густая чёлка до глаз и ниже
			h.ellipsoid(Vector3(0.084, 0.872, 0.0), Vector3(0.052, 0.068, 0.100), hair, Vector3.ZERO, 10, 5)
			for i in 7:
				var fz := -0.075 + 0.025 * float(i)
				var fl2 := 0.040 + 0.014 * float((i * 3 + 1) % 3)
				h.ellipsoid(Vector3(0.094, 0.848 - 0.008 * float(i % 2), fz), Vector3(0.034, fl2, 0.026), hair if i % 2 == 0 else hair_l, Vector3(0.0, 0.0, -0.12 + 0.10 * float(i % 2)), 8, 4)
			h.box(Vector3(0.020, 0.736, 0.088), Vector3(0.066, 0.060, 0.030), hair_d)
			h.box(Vector3(0.020, 0.736, -0.088), Vector3(0.066, 0.060, 0.030), hair_d)
		"wavy":
			# длинные волнистые тёмно-каштановые волосы до плеч (Никита)
			h.ellipsoid(Vector3(0.004, 0.930, 0.0), Vector3(0.114, 0.068, 0.106), hair, Vector3.ZERO, 12, 6)
			h.ellipsoid(Vector3(-0.070, 0.760, 0.0), Vector3(0.052, 0.195, 0.096), hair, Vector3.ZERO, 10, 5)
			h.ellipsoid(Vector3(-0.056, 0.590, 0.0), Vector3(0.042, 0.090, 0.086), hair_d, Vector3.ZERO, 10, 4)
			h.ellipsoid(Vector3(0.004, 0.745, 0.090), Vector3(0.078, 0.185, 0.030), hair, Vector3.ZERO, 10, 5)
			h.ellipsoid(Vector3(0.004, 0.745, -0.090), Vector3(0.078, 0.185, 0.030), hair, Vector3.ZERO, 10, 5)
			h.ellipsoid(Vector3(0.030, 0.585, 0.090), Vector3(0.042, 0.070, 0.026), hair_d, Vector3.ZERO, 8, 4)
			h.ellipsoid(Vector3(0.030, 0.585, -0.090), Vector3(0.042, 0.070, 0.026), hair_d, Vector3.ZERO, 8, 4)
			h.ellipsoid(Vector3(0.082, 0.898, 0.0), Vector3(0.040, 0.034, 0.094), hair, Vector3.ZERO, 10, 4)
			for i in 5:
				var fz2 := -0.064 + 0.032 * float(i)
				h.ellipsoid(Vector3(0.094, 0.878 - 0.006 * float(i % 2), fz2), Vector3(0.028, 0.026, 0.028), hair if i % 2 == 0 else hair_l, Vector3.ZERO, 8, 4)
		"kubanka":
			h.ellipsoid(Vector3(-0.064, 0.850, 0.0), Vector3(0.044, 0.070, 0.084), hair, Vector3.ZERO, 8, 4)
			h.ellipsoid(Vector3(0.004, 0.845, 0.086), Vector3(0.060, 0.050, 0.024), hair, Vector3.ZERO, 8, 4)
			h.ellipsoid(Vector3(0.004, 0.845, -0.086), Vector3(0.060, 0.050, 0.024), hair, Vector3.ZERO, 8, 4)
			h.ring(Vector3(0.0, 0.932, 0.0), 0.122, 0.108, 0.030, 0.080, Color(0.09, 0.08, 0.075), 14)
			h.ellipsoid(Vector3(0.0, 0.980, 0.0), Vector3(0.096, 0.040, 0.082), accent, Vector3.ZERO, 12, 5)
			h.ellipsoid(Vector3(0.0, 0.998, 0.0), Vector3(0.070, 0.020, 0.060), accent.darkened(0.15), Vector3.ZERO, 10, 4)
		_:
			h.ellipsoid(Vector3(0.004, 0.906, 0.0), Vector3(0.113, 0.086, 0.103), hair, Vector3.ZERO, 12, 6)

	# борода/усы отдельно от причёски
	var acc_list: Array = []
	for a in data.accessories:
		acc_list.append(String(a))
	if "beard" in acc_list:
		var stubble: Color = data.skin_color.lerp(hair, 0.55)
		h.ellipsoid(Vector3(0.082, 0.726, 0.0), Vector3(0.026, 0.026, 0.056), stubble, Vector3.ZERO, 10, 4)
		h.box(Vector3(0.052, 0.728, 0.048), Vector3(0.086, 0.020, 0.016), stubble, Vector3(0.0, -0.45, 0.0))
		h.box(Vector3(0.052, 0.728, -0.048), Vector3(0.086, 0.020, 0.016), stubble, Vector3(0.0, 0.45, 0.0))
		h.box(Vector3(0.088, 0.764, 0.0), Vector3(0.014, 0.010, 0.040), stubble)
	if "mustache" in acc_list:
		h.ellipsoid(Vector3(0.092, 0.752, 0.022), Vector3(0.012, 0.009, 0.022), hair, Vector3.ZERO, 8, 3)
		h.ellipsoid(Vector3(0.092, 0.752, -0.022), Vector3(0.012, 0.009, 0.022), hair, Vector3.ZERO, 8, 3)


# ==================== ОБУВЬ ====================

static func _build_shoes(accs: Dictionary, skel: Skeleton3D, data: CharacterData, acc_list: Array, shoe: Color, white: Color) -> void:
	if "barefoot" in acc_list:
		return
	var boot: bool = "boots" in acc_list
	var sole_col := Color(0.88, 0.87, 0.84)
	if boot:
		sole_col = Color(0.16, 0.11, 0.08)
	elif shoe.v > 0.75:
		sole_col = Color(0.80, 0.80, 0.78)
	var lace_col: Color = white if shoe.v < 0.55 else shoe.darkened(0.35)
	for side_raw in [-1.0, 1.0]:
		var side_s: float = float(side_raw)
		var sfx := "L" if side_s < 0.0 else "R"
		var zc: float = -0.0675 if side_s < 0.0 else 0.0675
		var a := _acc(accs, skel, "foot." + sfx)
		a.box(Vector3(0.050, -0.997, zc), Vector3(0.252, 0.034, 0.122), sole_col)
		a.box(Vector3(0.050, -0.982, zc), Vector3(0.246, 0.014, 0.116), sole_col.darkened(0.14))
		a.box(Vector3(-0.006, -0.946, zc), Vector3(0.108, 0.098, 0.106), shoe)
		a.box(Vector3(0.062, -0.955, zc), Vector3(0.128, 0.076, 0.110), shoe)
		a.ellipsoid(Vector3(0.126, -0.952, zc), Vector3(0.046, 0.040, 0.054), shoe, Vector3.ZERO, 10, 5)
		a.box(Vector3(0.070, -0.913, zc), Vector3(0.052, 0.022, 0.050), shoe.lightened(0.10))
		a.box(Vector3(0.064, -0.902, zc), Vector3(0.040, 0.010, 0.056), lace_col)
		a.box(Vector3(0.086, -0.916, zc), Vector3(0.040, 0.010, 0.056), lace_col)
		a.ring_b(Vector3(0.000, -0.897, zc), 0.056, 0.056, 0.016, 0.038, shoe.darkened(0.10), Basis.IDENTITY, 10)
		# боковая полоса и язычок на пятке для выразительного силуэта
		var stripe_col: Color = lace_col if not boot else shoe.darkened(0.24)
		a.box(Vector3(0.048, -0.950, zc + 0.056 * side_s), Vector3(0.095, 0.014, 0.008), stripe_col, Vector3(0.0, 0.0, -0.14))
		a.box(Vector3(-0.058, -0.912, zc), Vector3(0.016, 0.036, 0.034), stripe_col)
		if boot:
			var sh := _acc(accs, skel, "shin." + sfx)
			sh.box(Vector3(0.000, -0.858, zc), Vector3(0.106, 0.095, 0.110), shoe)
			sh.ring_b(Vector3(0.000, -0.812, zc), 0.059, 0.059, 0.016, 0.034, shoe.darkened(0.14), Basis.IDENTITY, 10)


# ==================== ВОРОТНИКИ, МАНЖЕТЫ, ПОЯСА, НИЗЫ ====================

static func _build_trims(accs: Dictionary, skel: Skeleton3D, data: CharacterData, acc_list: Array, orig: PackedVector3Array, top: Color, top_d: Color, bottom: Color, bot_d: Color, accent: Color, white: Color, _unused: Color) -> void:
	var outfit: String = data.outfit_style
	var oversize: bool = outfit == "oversize_tee"
	var chest := _acc(accs, skel, CHEST_BONE)
	# воротник
	chest.ring(Vector3(0.012, 0.652, 0.0), 0.072, 0.076, 0.020, 0.034, top.darkened(0.10), 12)
	# длинные рукава: манжеты у запястий
	if not oversize:
		var cuff_col: Color = top_d if outfit in ["bomber", "hoodie", "zip_hoodie"] else top.darkened(0.08)
		for side_raw in [-1.0, 1.0]:
			var s: float = float(side_raw)
			var sfx := "L" if s < 0.0 else "R"
			var fore: Vector3 = Vector3(-0.009 if s < 0.0 else -0.008, 0.309, -0.372 if s < 0.0 else 0.372)
			var hand: Vector3 = Vector3(0.031, 0.116, -0.509 if s < 0.0 else 0.509)
			var d: Vector3 = (hand - fore).normalized()
			var c: Vector3 = fore + (hand - fore) * 0.86
			var fb := _acc(accs, skel, "forearm." + sfx)
			fb.ring_b(c, 0.048, 0.048, 0.017, 0.050, cuff_col, Basis(Quaternion(Vector3.UP, d)), 12)
	else:
		# короткие рукава: обтачка по краю рукава
		for side_raw in [-1.0, 1.0]:
			var s2: float = float(side_raw)
			var sfx2 := "L" if s2 < 0.0 else "R"
			var up: Vector3 = Vector3(-0.027, 0.585, -0.195 if s2 < 0.0 else 0.195)
			var fa: Vector3 = Vector3(-0.009 if s2 < 0.0 else -0.008, 0.309, -0.372 if s2 < 0.0 else 0.372)
			var d2: Vector3 = (fa - up).normalized()
			var c2: Vector3 = up + (fa - up) * 0.44
			var ua := _acc(accs, skel, "upper_arm." + sfx2)
			ua.ring_b(c2, 0.064, 0.064, 0.015, 0.046, top_d, Basis(Quaternion(Vector3.UP, d2)), 12)
	# низ одежды / ремень
	var hips := _acc(accs, skel, HIPS_BONE)
	if oversize:
		hips.ring(Vector3(0.010, -0.008, 0.0), 0.140, 0.176, 0.028, 0.045, top_d, 14)
		# обтачка шорт
		for side_raw in [-1.0, 1.0]:
			var s3: float = float(side_raw)
			var sfx3 := "L" if s3 < 0.0 else "R"
			var th: Vector3 = Vector3(0.018, -0.018, -0.098 if s3 < 0.0 else 0.098)
			var sh: Vector3 = Vector3(-0.001, -0.413, -0.088 if s3 < 0.0 else 0.088)
			var d3: Vector3 = (sh - th).normalized()
			var c3: Vector3 = th + (sh - th) * 0.93
			var ta := _acc(accs, skel, "thigh." + sfx3)
			ta.ring_b(c3, 0.084, 0.084, 0.018, 0.050, bot_d, Basis(Quaternion(Vector3.UP, d3)), 12)
	elif outfit == "bomber" or outfit == "hoodie" or outfit == "zip_hoodie":
		var hem_y := 0.062 if outfit == "bomber" else 0.045
		hips.ring(Vector3(0.010, hem_y, 0.0), 0.136, 0.172, 0.026, 0.048, top_d, 14)
	else:
		# ремень с пряжкой
		hips.ring(Vector3(0.010, 0.062, 0.0), 0.126, 0.164, 0.022, 0.036, Color(0.12, 0.085, 0.065), 14)
		hips.box(Vector3(0.136, 0.062, 0.0), Vector3(0.014, 0.040, 0.050), Color(0.72, 0.74, 0.76))
	if "undershirt" in acc_list:
		# бежевая футболка видна в вырезе и из-под низа худи
		var under_col := Color(0.80, 0.72, 0.60)
		chest.ring(Vector3(0.012, 0.670, 0.0), 0.064, 0.068, 0.016, 0.028, under_col, 12)
		hips.ring(Vector3(0.010, 0.004, 0.0), 0.130, 0.166, 0.022, 0.042, under_col, 14)
	# шнурки худи
	if outfit == "hoodie" or outfit == "zip_hoodie":
		var str_col: Color = accent if outfit == "zip_hoodie" else top.lightened(0.38)
		if str_col.v > 0.7 and outfit == "hoodie":
			str_col = Color(0.82, 0.82, 0.80)
		for sgn in [-1.0, 1.0]:
			var zz: float = 0.032 * float(sgn)
			var fx := _front_x(orig, 0.60, zz, 0.04, 0.035) + 0.008
			chest.box(Vector3(fx, 0.600, zz), Vector3(0.008, 0.070, 0.008), str_col)
			chest.ellipsoid(Vector3(fx, 0.562, zz), Vector3(0.007, 0.010, 0.007), str_col, Vector3.ZERO, 6, 3)


# ==================== ДЕТАЛИ ОДЕЖДЫ ====================

static func _build_print_2020(chest: Acc, orig: PackedVector3Array, white: Color, red: Color) -> void:
	var y0 := 0.515
	var fx := _front_x(orig, y0, 0.0, 0.05, 0.09) + 0.010
	var zs := [-0.057, -0.019, 0.019, 0.057]
	for di in 4:
		var zc: float = zs[di]
		var digit := "2" if di % 2 == 0 else "0"
		var w := 0.026
		var hgt := 0.050
		var t := 0.007
		if digit == "2":
			chest.box(Vector3(fx, y0 + hgt * 0.5, zc), Vector3(0.010, t, w), white)
			chest.box(Vector3(fx, y0 + hgt * 0.5, zc + w * 0.5), Vector3(0.010, hgt * 0.5, t), white)
			chest.box(Vector3(fx, y0, zc), Vector3(0.010, t, w), white)
			chest.box(Vector3(fx, y0 - hgt * 0.5, zc - w * 0.5), Vector3(0.010, hgt * 0.5, t), white)
			chest.box(Vector3(fx, y0 - hgt * 0.5, zc), Vector3(0.010, t, w), white)
		else:
			chest.box(Vector3(fx, y0 + hgt * 0.5, zc), Vector3(0.010, t, w), white)
			chest.box(Vector3(fx, y0 - hgt * 0.5, zc), Vector3(0.010, t, w), white)
			chest.box(Vector3(fx, y0, zc - w * 0.5), Vector3(0.010, hgt, t), white)
			chest.box(Vector3(fx, y0, zc + w * 0.5), Vector3(0.010, hgt, t), white)
	chest.box(Vector3(fx, y0 - 0.085, 0.0), Vector3(0.010, 0.038, 0.046), red)
	chest.box(Vector3(fx + 0.001, y0 - 0.085, 0.0), Vector3(0.010, 0.018, 0.022), white)


static func _build_hero_details(accs: Dictionary, skel: Skeleton3D, data: CharacterData, accent: Color, white: Color) -> void:
	# часы на левом запястье у Игоря и Димы
	if data.character_id in ["igor", "dima"]:
		var fore := Vector3(-0.009, 0.309, -0.372)
		var hand := Vector3(0.031, 0.116, -0.509)
		var d := (hand - fore).normalized()
		var c := fore + (hand - fore) * 0.90
		var fb := _acc(accs, skel, "forearm.L")
		fb.ring_b(c, 0.046, 0.046, 0.013, 0.022, Color(0.10, 0.10, 0.11), Basis(Quaternion(Vector3.UP, d)), 10)
		fb.box(c + Vector3(0.028, 0.004, -0.026), Vector3(0.014, 0.028, 0.028), Color(0.76, 0.78, 0.80))
		fb.box(c + Vector3(0.032, 0.004, -0.026), Vector3(0.008, 0.020, 0.020), Color(0.12, 0.18, 0.24))
	# спортивный браслет у Спартака
	elif data.character_id == "spartak":
		var fore_s := Vector3(-0.008, 0.309, 0.372)
		var hand_s := Vector3(0.031, 0.116, 0.509)
		var ds := (hand_s - fore_s).normalized()
		var cs := fore_s + (hand_s - fore_s) * 0.88
		var fbs := _acc(accs, skel, "forearm.R")
		fbs.ring_b(cs, 0.044, 0.044, 0.012, 0.018, accent.lerp(white, 0.2), Basis(Quaternion(Vector3.UP, ds)), 10)


static func _build_cardboard_box(accs: Dictionary, skel: Skeleton3D) -> void:
	# картонная коробка в правой руке (Эльдар): крепится к кисти, качается вместе с рукой
	var hand := _acc(accs, skel, "hand.R")
	var card := Color(0.62, 0.47, 0.30)
	var card_d := Color(0.50, 0.37, 0.23)
	var tape := Color(0.80, 0.70, 0.52)
	var c := Vector3(0.035, -0.010, 0.555)
	hand.box(c, Vector3(0.200, 0.180, 0.240), card)
	hand.box(Vector3(c.x, c.y + 0.094, c.z), Vector3(0.206, 0.012, 0.246), card_d)
	hand.box(Vector3(c.x, c.y + 0.100, c.z), Vector3(0.086, 0.006, 0.250), tape)
	hand.box(Vector3(c.x, c.y + 0.100, c.z), Vector3(0.204, 0.006, 0.060), tape)
	hand.box(Vector3(c.x, c.y - 0.010, c.z + 0.122), Vector3(0.086, 0.190, 0.006), tape)
	hand.box(Vector3(c.x + 0.102, c.y + 0.020, c.z), Vector3(0.008, 0.070, 0.090), white_light())


static func white_light() -> Color:
	return Color(0.86, 0.85, 0.82)


static func _build_patches(accs: Dictionary, skel: Skeleton3D, chest: Acc, orig: PackedVector3Array, white: Color, black: Color) -> void:
	var y := 0.520
	var fz := -0.055
	var fx := _front_x(orig, y, fz, 0.06, 0.045) + 0.008
	chest.box(Vector3(fx, y + 0.017, fz), Vector3(0.010, 0.016, 0.060), white)
	chest.box(Vector3(fx, y, fz), Vector3(0.010, 0.016, 0.060), Color(0.12, 0.25, 0.62))
	chest.box(Vector3(fx, y - 0.017, fz), Vector3(0.010, 0.016, 0.060), Color(0.72, 0.10, 0.10))
	var ez := 0.058
	var ex := _front_x(orig, y, ez, 0.06, 0.045) + 0.008
	chest.box(Vector3(ex, y, ez), Vector3(0.010, 0.040, 0.040), white, Vector3(0.78, 0.0, 0.0))
	chest.box(Vector3(ex + 0.002, y, ez), Vector3(0.010, 0.026, 0.026), black)
	var arm := _acc(accs, skel, "upper_arm.L")
	arm.box(Vector3(0.000, 0.495, -0.252), Vector3(0.050, 0.058, 0.014), Color(0.72, 0.10, 0.10), Vector3(0.0, 0.0, 0.35))
	arm.box(Vector3(0.000, 0.495, -0.258), Vector3(0.032, 0.036, 0.012), white, Vector3(0.0, 0.0, 0.35))


static func _build_camo(accs: Dictionary, skel: Skeleton3D, orig: PackedVector3Array, _bottom: Color, dark: Color, light: Color) -> void:
	var spots := [
		[0.0, 0.010, 0.55, 0.060, 0.050, false],
		[-0.14, -0.030, -0.45, 0.055, 0.046, true],
		[-0.28, 0.014, 0.30, 0.058, 0.048, false],
		[-0.38, -0.012, -0.25, 0.050, 0.042, true],
	]
	for side_raw in [-1.0, 1.0]:
		var side_s: float = float(side_raw)
		var side := "thigh.L" if side_s < 0.0 else "thigh.R"
		var a := _acc(accs, skel, side)
		var zc_base: float = 0.098 * side_s
		for sp in spots:
			var yy: float = float(sp[0])
			var zo: float = float(sp[1])
			var rz: float = float(sp[2])
			var sy: float = float(sp[3])
			var sz: float = float(sp[4])
			var use_light: bool = bool(sp[5])
			var zc: float = zc_base + zo
			var fx := _front_x(orig, yy, zc, 0.055, 0.05) + 0.003
			a.box(Vector3(fx + 0.004, yy, zc), Vector3(0.010, sy, sz), light if use_light else dark, Vector3(0.0, 0.15 * side_s, rz))


static func _build_plaid(accs: Dictionary, skel: Skeleton3D, orig: PackedVector3Array, _bottom: Color, light: Color, dark: Color) -> void:
	for side_raw in [-1.0, 1.0]:
		var side_s: float = float(side_raw)
		var side := "thigh.L" if side_s < 0.0 else "thigh.R"
		var a := _acc(accs, skel, side)
		var zc_base: float = 0.098 * side_s
		for zo in [-0.035, 0.035]:
			var zc: float = zc_base + float(zo)
			for yi in [-0.08, -0.20, -0.32]:
				var fx := _front_x(orig, float(yi), zc, 0.05, 0.035) + 0.004
				a.box(Vector3(fx + 0.004, float(yi), zc), Vector3(0.010, 0.125, 0.011), dark)
		for yy2 in [-0.14, -0.26, -0.38]:
			var zc2: float = zc_base
			var fx2 := _front_x(orig, float(yy2), zc2, 0.035, 0.065) + 0.004
			a.box(Vector3(fx2 + 0.004, float(yy2), zc2), Vector3(0.010, 0.011, 0.115), light)
		a.box(Vector3(0.0, -0.20, zc_base - 0.086 * side_s), Vector3(0.130, 0.011, 0.012), dark)
