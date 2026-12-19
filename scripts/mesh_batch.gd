class_name MeshBatch
extends RefCounted
## Батчер статической геометрии: копит треугольники по материалам и собирает ArrayMesh.

var surfaces: Dictionary = {}
var material: Material = null


func _surface(mat: Material):
	if mat == null:
		mat = material
	if not surfaces.has(mat):
		surfaces[mat] = {
			"v": PackedVector3Array(), "n": PackedVector3Array(),
			"idx": PackedInt32Array(),
		}
	return surfaces[mat]


func is_empty() -> bool:
	return surfaces.is_empty()


func vertex_count() -> int:
	var c := 0
	for s in surfaces.values():
		c += s.v.size()
	return c


func add_triangle(a: Vector3, b: Vector3, c: Vector3, mat: Material = null, normal: Vector3 = Vector3.ZERO) -> void:
	var s = _surface(mat)
	if normal == Vector3.ZERO:
		normal = (b - a).cross(c - a).normalized()
		if normal == Vector3.ZERO:
			normal = Vector3.UP
	var base: int = s.v.size()
	s.v.append(a)
	s.v.append(b)
	s.v.append(c)
	s.n.append(normal)
	s.n.append(normal)
	s.n.append(normal)
	s.idx.append(base)
	s.idx.append(base + 1)
	s.idx.append(base + 2)


func add_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, mat: Material = null, normal: Vector3 = Vector3.ZERO) -> void:
	var s = _surface(mat)
	if normal == Vector3.ZERO:
		normal = (b - a).cross(c - a).normalized()
		if normal == Vector3.ZERO:
			normal = Vector3.UP
	var base: int = s.v.size()
	s.v.append(a)
	s.v.append(b)
	s.v.append(c)
	s.v.append(d)
	s.n.append(normal)
	s.n.append(normal)
	s.n.append(normal)
	s.n.append(normal)
	s.idx.append(base)
	s.idx.append(base + 1)
	s.idx.append(base + 2)
	s.idx.append(base)
	s.idx.append(base + 2)
	s.idx.append(base + 3)


func add_quad_double(a: Vector3, b: Vector3, c: Vector3, d: Vector3, mat: Material = null, normal: Vector3 = Vector3.ZERO) -> void:
	add_quad(a, b, c, d, mat, normal)
	add_quad(a, d, c, b, mat, -normal if normal != Vector3.ZERO else Vector3.ZERO)


## Прямоугольный параллелепипед с поворотом вокруг Y (yaw) и необязательным наклоном.
func add_box(center: Vector3, size: Vector3, mat: Material = null, yaw: float = 0.0, pitch: float = 0.0, roll: float = 0.0) -> void:
	var b := Basis.IDENTITY
	if yaw != 0.0:
		b = Basis(Vector3.UP, yaw)
	if pitch != 0.0:
		b = b * Basis(Vector3.RIGHT, pitch)
	if roll != 0.0:
		b = b * Basis(Vector3.BACK, roll)
	add_box_basis(center, size, b, mat)


func add_box_basis(center: Vector3, size: Vector3, basis: Basis, mat: Material = null) -> void:
	var h := size * 0.5
	var s = _surface(mat)
	# 8 углов
	var pts: Array[Vector3] = []
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				pts.append(center + basis * Vector3(h.x * sx, h.y * sy, h.z * sz))
	# индексы: (sx,sy,sz) -> ((sx+1)/2)*4 + ((sy+1)/2)*2 + ((sz+1)/2)
	var faces := [
		[0, 1, 3, 2, Vector3(-1, 0, 0)], [4, 6, 7, 5, Vector3(1, 0, 0)],
		[0, 4, 5, 1, Vector3(0, -1, 0)], [2, 3, 7, 6, Vector3(0, 1, 0)],
		[0, 2, 6, 4, Vector3(0, 0, -1)], [1, 5, 7, 3, Vector3(0, 0, 1)],
	]
	for f in faces:
		var n: Vector3 = basis * f[4]
		var a: Vector3 = pts[f[0]]
		var b: Vector3 = pts[f[1]]
		var c: Vector3 = pts[f[2]]
		var d: Vector3 = pts[f[3]]
		# нормаль наружу; порядок не важен, т.к. материал двусторонний
		var base: int = s.v.size()
		s.v.append(a); s.v.append(b); s.v.append(c); s.v.append(d)
		s.n.append(n); s.n.append(n); s.n.append(n); s.n.append(n)
		s.idx.append(base); s.idx.append(base + 1); s.idx.append(base + 2)
		s.idx.append(base); s.idx.append(base + 2); s.idx.append(base + 3)


func add_beveled_box(center: Vector3, size: Vector3, mat: Material = null, yaw: float = 0.0, bevel: float = 0.04) -> void:
	# основной короб + скошенные грани (тонкие наклонные полосы) для мягких бликов
	add_box(center, size, mat, yaw)
	var b := Basis(Vector3.UP, yaw)
	var h := size * 0.5
	var bw := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.45)
	if bw <= 0.001:
		return
	var top_y := h.y - bw * 0.4
	# верхняя скошенная рамка (4 трапеции)
	for i in 4:
		var sx := -1.0 if (i == 0 or i == 3) else 1.0
		var sz := -1.0 if i < 2 else 1.0
		var a := center + b * Vector3(sx * h.x, top_y, sz * h.z)
		var c := center + b * Vector3(sx * (h.x - bw), top_y + bw, sz * (h.z - bw))
		var d := center + b * Vector3((sx * (h.x - bw * 0.2)), top_y + bw, (sz * (h.z - bw * 0.2)))
		# простая верхняя площадка
	add_box(center + b * Vector3(0, h.y - bw * 0.25, 0), Vector3(size.x - bw * 0.8, bw * 0.5, size.z - bw * 0.8), mat, yaw)


## Многоугольная призма (n-угольник в плоскости XZ), низ на y0, верх на y1.
func add_prism(center_xz: Vector2, radii: Vector2, y0: float, y1: float, sides: int, mat: Material = null, top_radius_scale: float = 1.0, yaw: float = 0.0, cap_top: bool = true, cap_bottom: bool = false) -> void:
	var s = _surface(mat)
	var base: int = s.v.size()
	for i in sides:
		var a := yaw + TAU * float(i) / float(sides)
		var x := center_xz.x + cos(a) * radii.x
		var z := center_xz.y + sin(a) * radii.y
		s.v.append(Vector3(x, y0, z))
		s.n.append(Vector3(cos(a), 0.15, sin(a)).normalized())
	for i in sides:
		var a := yaw + TAU * float(i) / float(sides)
		var x := center_xz.x + cos(a) * radii.x * top_radius_scale
		var z := center_xz.y + sin(a) * radii.y * top_radius_scale
		s.v.append(Vector3(x, y1, z))
		s.n.append(Vector3(cos(a), 0.15, sin(a)).normalized())
	for i in sides:
		var j := (i + 1) % sides
		var a0 := base + i
		var a1 := base + j
		var b0 := base + sides + i
		var b1 := base + sides + j
		s.idx.append(a0); s.idx.append(b0); s.idx.append(b1)
		s.idx.append(a0); s.idx.append(b1); s.idx.append(a1)
	if cap_top:
		var tc := Vector3(center_xz.x, y1, center_xz.y)
		var ti: int = s.v.size()
		s.v.append(tc); s.n.append(Vector3.UP)
		for i in sides:
			var a := yaw + TAU * float(i) / float(sides)
			s.v.append(Vector3(center_xz.x + cos(a) * radii.x * top_radius_scale, y1, center_xz.y + sin(a) * radii.y * top_radius_scale))
			s.n.append(Vector3.UP)
		for i in sides:
			s.idx.append(ti); s.idx.append(ti + 1 + i); s.idx.append(ti + 1 + (i + 1) % sides)
	if cap_bottom:
		var bc := Vector3(center_xz.x, y0, center_xz.y)
		var bi: int = s.v.size()
		s.v.append(bc); s.n.append(Vector3.DOWN)
		for i in sides:
			var a := yaw + TAU * float(i) / float(sides)
			s.v.append(Vector3(center_xz.x + cos(a) * radii.x, y0, center_xz.y + sin(a) * radii.y))
			s.n.append(Vector3.DOWN)
		for i in sides:
			s.idx.append(bi); s.idx.append(bi + 1 + (i + 1) % sides); s.idx.append(bi + 1 + i)


## Вертикальная стойка (частокол / ножка) в виде 4-гранного бруска.
func add_post(pos: Vector3, radius: float, height: float, mat: Material = null, sides: int = 6) -> void:
	add_prism(Vector2(pos.x, pos.z), Vector2(radius, radius), pos.y, pos.y + height, sides, mat, 0.85, 0.0, true, false)


## Наклонная балка/рейка между двумя точками (4-гранная).
func add_beam(a: Vector3, b: Vector3, width: float, depth: float, mat: Material = null) -> void:
	var dir := b - a
	var length := dir.length()
	if length < 0.001:
		return
	var y := dir / length
	var ref := Vector3.UP if absf(y.dot(Vector3.UP)) < 0.92 else Vector3.RIGHT
	var x := y.cross(ref).normalized()
	var z := x.cross(y).normalized()
	var basis := Basis(x, y, z)
	add_box_basis((a + b) * 0.5, Vector3(width, length, depth), basis, mat)


func add_ring(center_xz: Vector2, radius: float, y: float, height: float, thickness: float, sides: int, mat: Material = null, yaw: float = 0.0) -> void:
	# кольцо-поясок из сегментов
	for i in sides:
		var a0 := yaw + TAU * float(i) / float(sides)
		var a1 := yaw + TAU * float(i + 1) / float(sides)
		var p0 := Vector2(center_xz.x + cos(a0) * radius, center_xz.y + sin(a0) * radius)
		var p1 := Vector2(center_xz.x + cos(a1) * radius, center_xz.y + sin(a1) * radius)
		var mid := (p0 + p1) * 0.5
		var seg_len := p0.distance_to(p1) * 1.03
		var yaw_seg := -atan2(p1.y - p0.y, p1.x - p0.x)
		add_box(Vector3(mid.x, y + height * 0.5, mid.y), Vector3(seg_len, height, thickness), mat, yaw_seg)


func add_sphere_low(center: Vector3, radii: Vector3, rings: int, segs: int, mat: Material = null) -> void:
	# низкополигональная оболочка (для куполов, крон и т.п.)
	var s = _surface(mat)
	var base: int = s.v.size()
	for r in range(rings + 1):
		var phi := PI * float(r) / float(rings)
		for j in segs:
			var th := TAU * float(j) / float(segs)
			var nx := sin(phi) * cos(th)
			var ny := cos(phi)
			var nz := sin(phi) * sin(th)
			s.v.append(center + Vector3(nx * radii.x, ny * radii.y, nz * radii.z))
			s.n.append(Vector3(nx / maxf(radii.x, 0.001), ny / maxf(radii.y, 0.001), nz / maxf(radii.z, 0.001)).normalized())
	for r in range(rings):
		for j in segs:
			var j2 := (j + 1) % segs
			var a := base + r * segs + j
			var b := base + r * segs + j2
			var c := base + (r + 1) * segs + j2
			var d := base + (r + 1) * segs + j
			if r > 0:
				s.idx.append(a); s.idx.append(c); s.idx.append(b)
			if r < rings - 1:
				s.idx.append(a); s.idx.append(d); s.idx.append(c)


func commit_mesh() -> ArrayMesh:
	if surfaces.is_empty():
		return null
	var mesh := ArrayMesh.new()
	for mat in surfaces.keys():
		var s = surfaces[mat]
		if s.v.is_empty():
			continue
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = s.v
		arrays[Mesh.ARRAY_NORMAL] = s.n
		arrays[Mesh.ARRAY_INDEX] = s.idx
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var idx := mesh.get_surface_count() - 1
		mesh.surface_set_material(idx, mat)
	return mesh


func commit(parent: Node, node_name: String = "Batch", cast_shadows: bool = true) -> MeshInstance3D:
	var mesh := commit_mesh()
	if mesh == null:
		return null
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if parent != null:
		parent.add_child(mi)
	return mi
