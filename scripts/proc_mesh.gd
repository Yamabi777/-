class_name ProcMesh
extends RefCounted
## Процедурные меши для персонажей, транспорта и малых архитектурных форм.


static func _add_surface(mesh: ArrayMesh, verts: PackedVector3Array, normals: PackedVector3Array, uvs: PackedVector2Array, indices: PackedInt32Array, mat: Material) -> void:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	if uvs.size() == verts.size():
		arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if mat != null:
		mesh.surface_set_material(mesh.get_surface_count() - 1, mat)


## Лофт по кольцам. Каждое кольцо: [y, rx, rz, cx, cz] (cx, cz необязательны).
## exponent < 1 делает сечение более прямоугольным, > 1 — более круглым.
static func loft(rings: Array, segs: int = 12, mat: Material = null, exponent: float = 1.0, smooth: bool = true, caps: bool = true) -> ArrayMesh:
	var tri_verts := PackedVector3Array()
	var tri_normals := PackedVector3Array()
	var idx := PackedInt32Array()
	var ring_count := rings.size()
	var verts_by_ring: Array = []
	var norms_by_ring: Array = []
	for i in ring_count:
		var r = rings[i]
		var y: float = r[0]
		var rx: float = absf(r[1])
		var rz: float = absf(r[2])
		var cx: float = r[3] if r.size() > 3 else 0.0
		var cz: float = r[4] if r.size() > 4 else 0.0
		var row: Array = []
		for j in segs:
			var a := TAU * float(j) / float(segs)
			var cs := cos(a)
			var sn := sin(a)
			if exponent != 1.0:
				cs = signf(cs) * pow(absf(cs), exponent)
				sn = signf(sn) * pow(absf(sn), exponent)
			row.append(Vector3(cx + rx * cs, y, cz + rz * sn))
		verts_by_ring.append(row)
	# строим грани с наружными нормалями
	var face_list: Array = []
	for i in ring_count - 1:
		for j in segs:
			var j2 := (j + 1) % segs
			var a: Vector3 = verts_by_ring[i][j]
			var b: Vector3 = verts_by_ring[i][j2]
			var c: Vector3 = verts_by_ring[i + 1][j2]
			var d: Vector3 = verts_by_ring[i + 1][j]
			var r0 = rings[i]
			var r1 = rings[i + 1]
			var mid := (a + b + c + d) * 0.25
			var cc := Vector3(((r0[3] if r0.size() > 3 else 0.0) + (r1[3] if r1.size() > 3 else 0.0)) * 0.5, mid.y,
					((r0[4] if r0.size() > 4 else 0.0) + (r1[4] if r1.size() > 4 else 0.0)) * 0.5)
			var hint := mid - cc
			hint.y = 0.0
			if hint.length_squared() < 1e-8:
				hint = Vector3(mid.x, 0, mid.z)
			var n1 := (b - a).cross(c - a)
			if n1.length_squared() < 1e-10:
				n1 = (c - a).cross(d - a)
			if n1.dot(hint) < 0.0:
				# меняем порядок обхода, чтобы нормаль смотрела наружу
				face_list.append([a, c, b])
				face_list.append([a, d, c])
			else:
				face_list.append([a, b, c])
				face_list.append([a, c, d])
	for f in face_list:
		var a: Vector3 = f[0]
		var b: Vector3 = f[1]
		var c: Vector3 = f[2]
		var n := (b - a).cross(c - a).normalized()
		if n == Vector3.ZERO:
			n = Vector3.UP
		var base := tri_verts.size()
		tri_verts.append(a); tri_verts.append(b); tri_verts.append(c)
		tri_normals.append(n); tri_normals.append(n); tri_normals.append(n)
		idx.append(base); idx.append(base + 1); idx.append(base + 2)
	if caps and ring_count >= 2:
		for cap_i in [0, ring_count - 1]:
			var r = rings[cap_i]
			var y: float = r[0]
			var cx: float = r[3] if r.size() > 3 else 0.0
			var cz: float = r[4] if r.size() > 4 else 0.0
			var center := Vector3(cx, y, cz)
			var up_sign := 1.0 if cap_i == ring_count - 1 else -1.0
			var n := Vector3(0, up_sign, 0)
			for j in segs:
				var j2 := (j + 1) % segs
				var a: Vector3 = verts_by_ring[cap_i][j]
				var b: Vector3 = verts_by_ring[cap_i][j2]
				# нормаль центра и вершин направлена по оси Y
				tri_verts.append(center); tri_verts.append(a); tri_verts.append(b)
				tri_normals.append(n); tri_normals.append(n); tri_normals.append(n)
				var base := tri_verts.size() - 3
				idx.append(base); idx.append(base + 1); idx.append(base + 2)
	var out := ArrayMesh.new()
	if smooth:
		var v := PackedVector3Array()
		var nrm := PackedVector3Array()
		var out_idx := PackedInt32Array()
		# объединяем совпадающие вершины для гладких нормалей
		var map: Dictionary = {}
		for t in tri_verts.size():
			var p := tri_verts[t]
			var key := "%d_%d_%d" % [roundi(p.x * 10000.0), roundi(p.y * 10000.0), roundi(p.z * 10000.0)]
			if not map.has(key):
				map[key] = v.size()
				v.append(p)
				nrm.append(Vector3.ZERO)
			var vi: int = map[key]
			out_idx.append(vi)
			nrm[vi] = nrm[vi] + tri_normals[t]
		# нормали граней усредняем, но для острых кромок (торцы) сохраняем
		for i in nrm.size():
			if nrm[i].length_squared() > 1e-10:
				nrm[i] = nrm[i].normalized()
		# для гладкости усредним нормали по кольцам: усреднение по треугольникам уже работает
		_add_surface(out, v, nrm, PackedVector2Array(), out_idx, mat)
	else:
		_add_surface(out, tri_verts, tri_normals, PackedVector2Array(), idx, mat)
	return out


## Коробка с центром в начале координат.
static func box(size: Vector3, mat: Material = null, offset: Vector3 = Vector3.ZERO) -> ArrayMesh:
	var rings := [
		[offset.y - size.y * 0.5, size.x * 0.5, size.z * 0.5, offset.x, offset.z],
		[offset.y + size.y * 0.5, size.x * 0.5, size.z * 0.5, offset.x, offset.z],
	]
	return loft(rings, 4, mat, 1.0, false, true)


## Скошенная коробка (фаска 45°).
static func bevel_box(size: Vector3, mat: Material = null, bevel: float = 0.03, offset: Vector3 = Vector3.ZERO) -> ArrayMesh:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var b := minf(bevel, minf(hx, minf(hy, hz)) * 0.5)
	var rings := [
		[offset.y - hy, hx - b, hz - b, offset.x, offset.z],
		[offset.y - hy + b, hx, hz, offset.x, offset.z],
		[offset.y + hy - b, hx, hz, offset.x, offset.z],
		[offset.y + hy, hx - b, hz - b, offset.x, offset.z],
	]
	return loft(rings, 8, mat, 0.72, false, true)


## Квад лицом к -Z с корректной UV-развёрткой (u=0 — слева для зрителя).
static func face_quad(w: float, h: float, mat: Material = null) -> ArrayMesh:
	var hw := w * 0.5
	var hh := h * 0.5
	var v := PackedVector3Array([
		Vector3(hw, hh, 0), Vector3(-hw, hh, 0), Vector3(-hw, -hh, 0), Vector3(hw, -hh, 0)
	])
	var uv := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	var n := PackedVector3Array([Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, -1)])
	var idx := PackedInt32Array([0, 2, 1, 0, 3, 2])
	var out := ArrayMesh.new()
	_add_surface(out, v, n, uv, idx, mat)
	return out


## Плоский квад, лежащий в плоскости XZ (нормаль вверх), с UV в метрах.
static func ground_quad(x0: float, z0: float, x1: float, z1: float, y: float, mat: Material = null) -> ArrayMesh:
	var v := PackedVector3Array([Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1)])
	var n := PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	var uv := PackedVector2Array([Vector2(0, 0), Vector2(x1 - x0, 0), Vector2(x1 - x0, z1 - z0), Vector2(0, z1 - z0)])
	var idx := PackedInt32Array([0, 2, 1, 0, 3, 2])
	var out := ArrayMesh.new()
	_add_surface(out, v, n, uv, idx, mat)
	return out


## Цилиндр/конус с n гранями (локальный, вдоль Y, центр внизу).
static func cylinder(r_bottom: float, r_top: float, height: float, sides: int, mat: Material = null, caps: bool = true) -> ArrayMesh:
	return loft([[0.0, r_bottom, r_bottom], [height, r_top, r_top]], sides, mat, 1.0, sides > 8, caps)


static func cross_quads(width: float, height: float, count: int = 2, mat: Material = null, tilt_offset: float = 0.0) -> ArrayMesh:
	# Несколько пересекающихся вертикальных карточек, низ на y=0, центр по XZ.
	var out := ArrayMesh.new()
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for k in count:
		var a := PI * float(k) / float(count) + tilt_offset
		var dir := Vector3(cos(a), 0, sin(a))
		var normal := Vector3(-sin(a), 0, cos(a))
		var hw := width * 0.5
		var base := v.size()
		v.append(-dir * hw); v.append(dir * hw); v.append(dir * hw + Vector3(0, height, 0)); v.append(-dir * hw + Vector3(0, height, 0))
		n.append(normal); n.append(normal); n.append(normal); n.append(normal)
		uv.append(Vector2(0, 1)); uv.append(Vector2(1, 1)); uv.append(Vector2(1, 0)); uv.append(Vector2(0, 0))
		idx.append(base); idx.append(base + 1); idx.append(base + 2)
		idx.append(base); idx.append(base + 2); idx.append(base + 3)
	_add_surface(out, v, n, uv, idx, mat)
	return out
