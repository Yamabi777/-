class_name CarRio
extends RefCounted
## Процедурная Kia Rio III (седан) по фото 4–8: серебристый кузов, решётка «тигровый нос»,
## фары со скошенными блоками, 5-спицевые диски, номер «К 192 АТ 01», антенна на крыше.

const L := 4.37
const W := 1.72
const WHEEL_R := 0.310
const WHEEL_REST := 0.17
const CONN_Y := 0.445
const FRONT_AXLE_Z := -1.30
const REAR_AXLE_Z := 1.27
const TRACK_X := 0.745
const COLORS := [
	Color(0.74, 0.76, 0.78),
	Color(0.90, 0.90, 0.89),
	Color(0.13, 0.14, 0.16),
	Color(0.55, 0.10, 0.10),
	Color(0.16, 0.25, 0.42),
]

const TOP_PTS := [
	[-2.185, 0.62], [-2.10, 0.72], [-1.95, 0.80], [-1.70, 0.855], [-1.25, 0.895], [-0.82, 0.925],
	[-0.30, 0.945], [0.40, 0.955], [0.95, 0.970], [1.30, 0.985], [1.75, 0.985], [2.02, 0.965],
	[2.14, 0.93], [2.185, 0.86],
]
const WIDTH_PTS := [
	[-2.185, 0.66], [-2.10, 0.78], [-1.95, 0.84], [-1.50, 0.86], [-1.0, 0.86], [0.0, 0.86],
	[1.0, 0.86], [1.60, 0.855], [2.0, 0.83], [2.14, 0.79], [2.185, 0.70],
]
const CABIN_TOP := [
	[-0.86, 0.935], [-0.55, 1.13], [-0.22, 1.345], [-0.05, 1.425], [0.25, 1.45], [0.75, 1.455],
	[1.00, 1.445], [1.30, 1.30], [1.58, 1.09], [1.72, 0.985],
]
const CABIN_HW := [
	[-0.86, 0.85], [-0.5, 0.82], [-0.1, 0.775], [0.3, 0.76], [0.9, 0.76], [1.3, 0.79], [1.72, 0.83],
]


static func _curve(z: float, pts: Array) -> float:
	if z <= float(pts[0][0]):
		return float(pts[0][1])
	for i in range(pts.size() - 1):
		var a: Array = pts[i]
		var b: Array = pts[i + 1]
		if z <= float(b[0]):
			var k := (z - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.0001)
			return lerpf(float(a[1]), float(b[1]), clampf(k, 0.0, 1.0))
	return float(pts[pts.size() - 1][1])


static func _body_bottom(z: float) -> float:
	var base := 0.19 + 0.10 * clampf((absf(z) - 1.85) / 0.33, 0.0, 1.0)
	for az in [FRONT_AXLE_Z, REAR_AXLE_Z]:
		var d := absf(z - float(az))
		if d < 0.36:
			var k := sqrt(maxf(0.0, 1.0 - (d / 0.36) * (d / 0.36)))
			base = maxf(base, 0.19 + 0.58 * k)
	return base


static func build(parent: Node3D, paint_col: Color) -> Dictionary:
	var paint: StandardMaterial3D = MatLib.flat_material(paint_col, 0.26, 0.55)
	var paint_dk: StandardMaterial3D = MatLib.flat_material(paint_col.darkened(0.25), 0.40, 0.35)
	var plastic: StandardMaterial3D = MatLib.flat_material(Color(0.065, 0.068, 0.075), 0.66)
	var black: StandardMaterial3D = MatLib.flat_material(Color(0.028, 0.030, 0.034), 0.74)
	var chrome: StandardMaterial3D = MatLib.flat_material(Color(0.80, 0.82, 0.84), 0.12, 0.92)
	var dark_metal: StandardMaterial3D = MatLib.flat_material(Color(0.14, 0.15, 0.16), 0.5, 0.55)
	var interior: StandardMaterial3D = MatLib.flat_material(Color(0.07, 0.075, 0.085), 0.88)
	var plate_mat: StandardMaterial3D = MatLib.flat_material(Color(0.94, 0.94, 0.91), 0.5)
	var light_clear: StandardMaterial3D = MatLib.flat_material(Color(0.86, 0.86, 0.82), 0.18, 0.25)

	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = Color(0.80, 0.84, 0.88)
	head_mat.roughness = 0.10
	head_mat.metallic = 0.35
	head_mat.emission_enabled = true
	head_mat.emission = Color(1.0, 0.93, 0.80)
	head_mat.emission_energy_multiplier = 0.12
	head_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var tail_mat := StandardMaterial3D.new()
	tail_mat.albedo_color = Color(0.46, 0.03, 0.03)
	tail_mat.roughness = 0.16
	tail_mat.metallic = 0.25
	tail_mat.emission_enabled = true
	tail_mat.emission = Color(1.0, 0.07, 0.04)
	tail_mat.emission_energy_multiplier = 0.10
	tail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var glass_dark := StandardMaterial3D.new()
	glass_dark.albedo_color = Color(0.025, 0.032, 0.042, 0.93)
	glass_dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_dark.roughness = 0.34
	glass_dark.metallic = 0.0
	glass_dark.metallic_specular = 0.35
	glass_dark.cull_mode = BaseMaterial3D.CULL_DISABLED

	var glass_front := StandardMaterial3D.new()
	glass_front.albedo_color = Color(0.055, 0.075, 0.095, 0.62)
	glass_front.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_front.roughness = 0.18
	glass_front.metallic = 0.0
	glass_front.metallic_specular = 0.45
	glass_front.cull_mode = BaseMaterial3D.CULL_DISABLED

	var holder := Node3D.new()
	holder.name = "RioModel"
	parent.add_child(holder)

	# ---------- кузов ----------
	var rings: Array = []
	var z := -2.185
	while z <= 2.186:
		rings.append(CarModel._rounded_ring(z, _curve(z, TOP_PTS), _curve(z, WIDTH_PTS), _body_bottom(z), 0.06, 0.02, 2.3, 0.6))
		z += 0.055
	var body_mi := MeshInstance3D.new()
	body_mi.name = "RioBody"
	body_mi.mesh = CarModel._loft_mesh(rings, paint, true, true)
	holder.add_child(body_mi)

	# ---------- кабина ----------
	var crings: Array = []
	var cz := -0.86
	while cz <= 1.721:
		crings.append(CarModel._rounded_ring(cz, _curve(cz, CABIN_TOP), _curve(cz, CABIN_HW), 0.86, 0.045, 0.016, 2.2, 0.6))
		cz += 0.055
	var cab_mi := MeshInstance3D.new()
	cab_mi.name = "RioCabin"
	cab_mi.mesh = CarModel._loft_mesh(crings, paint, true, true)
	holder.add_child(cab_mi)

	# ---------- стёкла ----------
	var gb := MeshBatch.new()
	# лобовое: сегменты по дуге крыши (чтобы не пряталось в кузове)
	var ws_n := 3
	for k in ws_n:
		var za := lerpf(-0.80, -0.10, float(k) / float(ws_n))
		var zb := lerpf(-0.80, -0.10, float(k + 1) / float(ws_n))
		var ha := lerpf(0.73, 0.66, float(k) / float(ws_n))
		var hb := lerpf(0.73, 0.66, float(k + 1) / float(ws_n))
		gb.add_quad_double(
			Vector3(-ha, _curve(za, CABIN_TOP) + 0.024, za), Vector3(ha, _curve(za, CABIN_TOP) + 0.024, za),
			Vector3(hb, _curve(zb, CABIN_TOP) + 0.024, zb), Vector3(-hb, _curve(zb, CABIN_TOP) + 0.024, zb),
			glass_front, Vector3(0.4, 0.85, -0.3).normalized())
	# заднее: сегменты по дуге
	var rw_n := 3
	for k in rw_n:
		var za2 := lerpf(1.02, 1.63, float(k) / float(rw_n))
		var zb2 := lerpf(1.02, 1.63, float(k + 1) / float(rw_n))
		var ha2 := lerpf(0.70, 0.78, float(k) / float(rw_n))
		var hb2 := lerpf(0.70, 0.78, float(k + 1) / float(rw_n))
		gb.add_quad_double(
			Vector3(-ha2, _curve(za2, CABIN_TOP) + 0.024, za2), Vector3(ha2, _curve(za2, CABIN_TOP) + 0.024, za2),
			Vector3(hb2, _curve(zb2, CABIN_TOP) + 0.024, zb2), Vector3(-hb2, _curve(zb2, CABIN_TOP) + 0.024, zb2),
			glass_dark, Vector3(0.0, 0.85, 0.45).normalized())
	# боковые окна снаружи борта (передние и задние, по 2 сегмента по длине)
	for side in [-1.0, 1.0]:
		var sxf := float(side)
		for seg in [[-0.52, 0.10], [0.19, 1.16]]:
			var z0 := float(seg[0])
			var z1 := float(seg[1])
			for k in 2:
				var za3 := lerpf(z0, z1, float(k) / 2.0)
				var zb3 := lerpf(z0, z1, float(k + 1) / 2.0)
				var xa := sxf * (_curve(za3, CABIN_HW) + 0.014)
				var xb := sxf * (_curve(zb3, CABIN_HW) + 0.014)
				gb.add_quad_double(
					Vector3(xa, 0.975, za3), Vector3(xb, 0.975, zb3),
					Vector3(xb, _curve(zb3, CABIN_TOP) - 0.065, zb3), Vector3(xa, _curve(za3, CABIN_TOP) - 0.065, za3),
					glass_dark, Vector3(sxf, 0.15, 0.0).normalized())
	var glass_mi := gb.commit(holder, "RioGlass", false)

	# ---------- детали кузова ----------
	var mb := MeshBatch.new()
	# юбка и днище
	mb.add_box(Vector3(0.0, 0.21, 0.0), Vector3(1.52, 0.09, 3.6), black)
	# пороги
	for sx in [-1.0, 1.0]:
		mb.add_box(Vector3(float(sx) * 0.845, 0.215, 0.0), Vector3(0.05, 0.07, 2.5), plastic)
	# передний бампер: нижняя тёмная губа и воздухозаборник (в габаритах носа)
	mb.add_box(Vector3(0.0, 0.275, -2.13), Vector3(1.22, 0.12, 0.075), plastic)
	mb.add_box(Vector3(0.0, 0.44, -2.155), Vector3(0.84, 0.10, 0.05), black)
	# решётка «тигровый нос» (на наклонной передней части капота)
	mb.add_box(Vector3(0.0, 0.69, -2.105), Vector3(0.78, 0.15, 0.09), black)
	mb.add_box(Vector3(0.0, 0.775, -2.085), Vector3(0.84, 0.028, 0.10), chrome)
	mb.add_box(Vector3(0.0, 0.61, -2.115), Vector3(0.70, 0.028, 0.09), chrome)
	for sx in [-1.0, 1.0]:
		mb.add_beam(Vector3(float(sx) * 0.42, 0.775, -2.10), Vector3(float(sx) * 0.35, 0.61, -2.125), 0.032, 0.08, chrome)
		# фары: тёмный корпус + стекло, скошенные к крылу
		var yaw_h := 0.34 * float(sx)
		var hb := Basis(Vector3.UP, yaw_h)
		mb.add_box_basis(Vector3(float(sx) * 0.54, 0.755, -2.05), Vector3(0.33, 0.14, 0.12), hb, dark_metal)
		mb.add_box_basis(Vector3(float(sx) * 0.54, 0.775, -2.065), Vector3(0.29, 0.095, 0.12), hb, head_mat)
		mb.add_box_basis(Vector3(float(sx) * 0.40, 0.79, -2.10), Vector3(0.10, 0.07, 0.08), hb, head_mat)
		# противотуманки
		mb.add_box(Vector3(float(sx) * 0.58, 0.385, -2.165), Vector3(0.13, 0.06, 0.05), head_mat)
		# зеркала: тёмное основание + окрашенный колпак
		mb.add_box(Vector3(float(sx) * 0.865, 0.985, -0.58), Vector3(0.07, 0.055, 0.09), black)
		mb.add_box(Vector3(float(sx) * 0.925, 1.01, -0.58), Vector3(0.12, 0.085, 0.10), paint)
		# ручки дверей
		mb.add_box(Vector3(float(sx) * 0.868, 0.862, -0.12), Vector3(0.03, 0.035, 0.17), chrome)
		mb.add_box(Vector3(float(sx) * 0.868, 0.862, 0.74), Vector3(0.03, 0.035, 0.17), chrome)
		# зазоры дверей
		for zs in [-0.82, -0.16, 0.16, 0.70, 1.20]:
			mb.add_box(Vector3(float(sx) * 0.865, 0.60, float(zs)), Vector3(0.008, 0.62, 0.014), paint_dk)
		# стоп-сигналы: красный блок + светлый фонарь заднего хода
		mb.add_box_basis(Vector3(float(sx) * 0.53, 0.865, 2.115), Vector3(0.34, 0.12, 0.07), Basis(Vector3.UP, -0.20 * float(sx)), tail_mat)
		mb.add_box(Vector3(float(sx) * 0.36, 0.865, 2.165), Vector3(0.08, 0.06, 0.025), light_clear)
		# катафоты в заднем бампере
		mb.add_box(Vector3(float(sx) * 0.54, 0.40, 2.165), Vector3(0.12, 0.04, 0.025), tail_mat)
	# шильдик KIA на решётке (хромированная овальная площадка)
	mb.add_box(Vector3(0.0, 0.70, -2.155), Vector3(0.16, 0.07, 0.025), chrome)
	# задний значок KIA и хром-полоса багажника
	mb.add_box(Vector3(0.0, 0.80, 2.185), Vector3(0.78, 0.03, 0.025), chrome)
	mb.add_box(Vector3(0.0, 0.75, 2.19), Vector3(0.15, 0.065, 0.02), chrome)
	# задний бампер: тёмная накладка и выхлоп
	mb.add_box(Vector3(0.0, 0.275, 2.135), Vector3(1.24, 0.12, 0.075), plastic)
	mb.add_box(Vector3(0.48, 0.26, 2.185), Vector3(0.08, 0.055, 0.09), chrome)
	# лючок бензобака (справа сзади)
	mb.add_box(Vector3(0.867, 0.795, 1.42), Vector3(0.008, 0.14, 0.14), paint_dk)
	# антенна на крыше
	mb.add_beam(Vector3(0.0, 1.45, 0.86), Vector3(0.0, 1.80, 0.98), 0.014, 0.014, black)
	# щётки стеклоочистителя
	mb.add_box_basis(Vector3(-0.30, 0.955, -0.80), Vector3(0.56, 0.018, 0.025), Basis(Vector3.UP, 0.22), black)
	mb.add_box_basis(Vector3(0.26, 0.958, -0.83), Vector3(0.50, 0.018, 0.025), Basis(Vector3.UP, 0.18), black)
	# номерные знаки
	mb.add_box(Vector3(0.0, 0.44, -2.185), Vector3(0.52, 0.115, 0.025), plate_mat)
	mb.add_box(Vector3(0.0, 0.58, 2.20), Vector3(0.52, 0.115, 0.02), plate_mat)
	# салон: панель, сиденья, подголовники
	mb.add_box(Vector3(0.0, 0.86, -0.42), Vector3(1.44, 0.15, 0.34), interior)
	for sx in [-1.0, 1.0]:
		mb.add_box(Vector3(float(sx) * 0.36, 0.93, 0.02), Vector3(0.46, 0.50, 0.12), interior)
		mb.add_box(Vector3(float(sx) * 0.36, 1.20, 0.02), Vector3(0.24, 0.16, 0.10), interior)
	mb.add_box(Vector3(0.0, 0.93, 0.74), Vector3(1.22, 0.46, 0.12), interior)
	mb.add_box(Vector3(0.0, 1.16, 0.74), Vector3(0.90, 0.14, 0.10), interior)
	mb.commit(holder, "RioDetails", true)

	# ---------- номерные знаки и шильдики (текст) ----------
	_plate_label(holder, Vector3(0.0, 0.44, -2.20), PI, "К 192 АТ 01", 44, 0.0019, Color(0.06, 0.06, 0.08))
	_plate_label(holder, Vector3(0.0, 0.58, 2.212), 0.0, "К 192 АТ 01", 44, 0.0019, Color(0.06, 0.06, 0.08))
	_plate_label(holder, Vector3(0.0, 0.70, -2.172), PI, "KIA", 38, 0.0019, Color(0.05, 0.05, 0.06))
	_plate_label(holder, Vector3(0.0, 0.77, 2.192), 0.0, "KIA", 40, 0.0020, Color(0.06, 0.06, 0.07))
	_plate_label(holder, Vector3(0.50, 0.77, 2.190), 0.0, "RIO", 38, 0.0020, Color(0.72, 0.74, 0.76))

	# ---------- руль ----------
	var sw := Node3D.new()
	sw.name = "SteeringWheel"
	sw.position = Vector3(-0.37, 0.95, -0.26)
	holder.add_child(sw)
	var sw_mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.135
	tm.outer_radius = 0.175
	tm.rings = 16
	tm.ring_segments = 8
	sw_mi.mesh = tm
	sw_mi.material_override = black
	sw_mi.rotation_degrees = Vector3(72.0, 0.0, 0.0)
	sw.add_child(sw_mi)

	# ---------- колёса ----------
	var wheel_mesh: ArrayMesh = make_wheel_mesh()
	var wheels: Array = []
	for i in 4:
		var wx := -TRACK_X if i % 2 == 0 else TRACK_X
		var wz := FRONT_AXLE_Z if i < 2 else REAR_AXLE_Z
		var center := Vector3(wx, CONN_Y, wz)
		var steer := Node3D.new()
		steer.name = "WheelSteer_%d" % i
		holder.add_child(steer)
		steer.position = center
		var spin := Node3D.new()
		spin.name = "WheelSpin"
		steer.add_child(spin)
		var wmi := MeshInstance3D.new()
		wmi.mesh = wheel_mesh
		wmi.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		spin.add_child(wmi)
		wheels.append({"steer": steer, "spin": spin, "front": i < 2, "center": center})

	return {
		"head_mat": head_mat,
		"tail_mat": tail_mat,
		"paint_mat": paint,
		"steering_wheel": sw,
		"wheels": wheels,
		"holder": holder,
	}


static func _plate_label(parent: Node3D, pos: Vector3, rot_y: float, text: String, fs: int, pixel: float, col: Color) -> void:
	var lb := Label3D.new()
	lb.text = text
	lb.font_size = fs
	lb.pixel_size = pixel
	lb.modulate = col
	lb.outline_size = 0
	lb.shaded = false
	lb.double_sided = true
	lb.no_depth_test = false
	lb.position = pos
	lb.rotation.y = rot_y
	lb.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	parent.add_child(lb)


static func make_wheel_mesh() -> ArrayMesh:
	var mb := MeshBatch.new()
	var tire: Material = MatLib.flat_material(Color(0.045, 0.046, 0.05), 0.9)
	var rim: Material = MatLib.flat_material(Color(0.80, 0.82, 0.85), 0.22, 0.85)
	var dark: Material = MatLib.flat_material(Color(0.09, 0.095, 0.10), 0.6, 0.35)
	mb.add_prism(Vector2.ZERO, Vector2(WHEEL_R, WHEEL_R), -0.0975, 0.0975, 24, tire, 1.0, 0.0, true, true)
	for face in [-1.0, 1.0]:
		var fy: float = float(face) * 0.100
		mb.add_prism(Vector2.ZERO, Vector2(0.195, 0.195), fy - 0.008, fy + 0.008, 20, dark, 1.0, 0.0, true, true)
		for i in 5:
			var a := TAU * float(i) / 5.0 + 0.3
			var c := Vector3(cos(a) * 0.108, fy + float(face) * 0.006, sin(a) * 0.108)
			mb.add_box(c, Vector3(0.068, 0.018, 0.255), rim, PI * 0.5 - a)
		mb.add_prism(Vector2.ZERO, Vector2(0.058, 0.058), fy - 0.012, fy + 0.020, 12, rim, 1.0, 0.0, true, true)
	return mb.commit_mesh()