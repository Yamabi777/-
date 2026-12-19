class_name CarModel
extends RefCounted
## Процедурная модель Lada Priora (5-дверный хэтчбек) по фото 1–5.

const L := 4.21
const W := 1.68
const WHEEL_R := 0.305
const WHEEL_REST := 0.17
const CONN_Y := 0.442
const FRONT_AXLE_Z := -1.265
const REAR_AXLE_Z := 1.225
const TRACK_X := 0.725
const ARCH_R := 0.340
const COLORS := [
	Color(0.88, 0.87, 0.81), Color(0.62, 0.64, 0.67), Color(0.12, 0.14, 0.16),
	Color(0.42, 0.09, 0.09), Color(0.10, 0.21, 0.38), Color(0.15, 0.30, 0.22),
	Color(0.72, 0.68, 0.56),
]

const TOP_PTS := [
	[-2.04, 0.766], [-1.90, 0.782], [-1.55, 0.822], [-1.10, 0.866], [-0.74, 0.906],
	[-0.30, 0.926], [0.30, 0.938], [0.90, 0.950], [1.40, 0.962], [1.80, 0.968],
	[1.94, 0.958], [2.00, 0.938],
]
const WIDTH_PTS := [
	[-2.04, 0.756], [-1.90, 0.800], [-1.60, 0.830], [-1.265, 0.842], [-0.85, 0.842],
	[-0.30, 0.840], [0.30, 0.840], [0.75, 0.842], [1.225, 0.842], [1.55, 0.836],
	[1.86, 0.824], [2.00, 0.790],
]
const FB_HW := [[-2.105, 0.700], [-2.085, 0.752], [-2.04, 0.775], [-2.00, 0.790], [-1.93, 0.799], [-1.86, 0.802]]
const FB_TOP := [[-2.105, 0.756], [-2.06, 0.761], [-2.02, 0.766], [-1.94, 0.775], [-1.86, 0.786]]
const FB_BOT := [[-2.105, 0.300], [-2.06, 0.255], [-1.98, 0.215], [-1.86, 0.190]]
const RB_HW := [[1.86, 0.824], [1.94, 0.822], [2.02, 0.806], [2.08, 0.772], [2.105, 0.720]]
const RB_TOP := [[1.86, 0.730], [1.95, 0.712], [2.03, 0.690], [2.085, 0.668], [2.105, 0.650]]
const RB_BOT := [[1.86, 0.190], [1.95, 0.215], [2.03, 0.255], [2.105, 0.305]]

const GH_Z0 := -0.720
const GH_Z1 := 1.715
const GH_WS1 := -0.100
const GH_RR0 := 0.985
const GH_ZR1 := 1.688
const WS_Z0 := -0.705
const ZF_BOT := -0.640
const ZF_TOP := -0.190
const ZB1 := 0.165
const ZB2 := 0.245
const ZR_BOT := 1.300
const ZR_TOP := 1.085
const V_BOT := 0.075
const V_TOP := 0.705


static func build(parent: Node3D, paint_col: Color) -> Dictionary:
	var paint: StandardMaterial3D = MatLib.flat_material(paint_col, 0.26, 0.32)
	var paint_dk: StandardMaterial3D = MatLib.flat_material(paint_col.darkened(0.28), 0.40, 0.20)
	var plastic: StandardMaterial3D = MatLib.flat_material(Color(0.065, 0.068, 0.075), 0.66)
	var black: StandardMaterial3D = MatLib.flat_material(Color(0.028, 0.030, 0.034), 0.74)
	var trim: StandardMaterial3D = MatLib.flat_material(Color(0.045, 0.047, 0.052), 0.62)
	var chrome: StandardMaterial3D = MatLib.flat_material(Color(0.80, 0.81, 0.83), 0.12, 0.95)
	var dark_metal: StandardMaterial3D = MatLib.flat_material(Color(0.14, 0.15, 0.16), 0.5, 0.55)
	var interior: StandardMaterial3D = MatLib.flat_material(Color(0.075, 0.078, 0.088), 0.88)
	var interior_lt: StandardMaterial3D = MatLib.flat_material(Color(0.20, 0.19, 0.18), 0.9)
	var mirror_mat: StandardMaterial3D = MatLib.flat_material(Color(0.20, 0.25, 0.30), 0.05, 0.9)
	var plate_mat: StandardMaterial3D = MatLib.flat_material(Color(0.93, 0.93, 0.90), 0.55)
	var tail_clear: StandardMaterial3D = MatLib.flat_material(Color(0.86, 0.86, 0.82), 0.18, 0.25)

	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = Color(0.82, 0.85, 0.88)
	head_mat.roughness = 0.10
	head_mat.metallic = 0.30
	head_mat.emission_enabled = true
	head_mat.emission = Color(1.0, 0.93, 0.80)
	head_mat.emission_energy_multiplier = 0.12
	head_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var tail_mat := StandardMaterial3D.new()
	tail_mat.albedo_color = Color(0.42, 0.030, 0.030)
	tail_mat.roughness = 0.16
	tail_mat.metallic = 0.20
	tail_mat.emission_enabled = true
	tail_mat.emission = Color(1.0, 0.07, 0.04)
	tail_mat.emission_energy_multiplier = 0.22
	tail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var glass_dark := StandardMaterial3D.new()
	glass_dark.albedo_color = Color(0.025, 0.032, 0.042, 0.86)
	glass_dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_dark.roughness = 0.06
	glass_dark.metallic = 0.35
	glass_dark.metallic_specular = 0.8
	glass_dark.cull_mode = BaseMaterial3D.CULL_DISABLED

	var glass_front := StandardMaterial3D.new()
	glass_front.albedo_color = Color(0.10, 0.14, 0.17, 0.42)
	glass_front.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_front.roughness = 0.05
	glass_front.metallic = 0.25
	glass_front.metallic_specular = 0.85
	glass_front.cull_mode = BaseMaterial3D.CULL_DISABLED

	var head_glass := StandardMaterial3D.new()
	head_glass.albedo_color = Color(0.62, 0.70, 0.78, 0.40)
	head_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	head_glass.roughness = 0.045
	head_glass.metallic = 0.40
	head_glass.metallic_specular = 0.9
	head_glass.cull_mode = BaseMaterial3D.CULL_DISABLED

	var head_dark := StandardMaterial3D.new()
	head_dark.albedo_color = Color(0.10, 0.11, 0.13)
	head_dark.roughness = 0.22
	head_dark.metallic = 0.65
	head_dark.cull_mode = BaseMaterial3D.CULL_DISABLED

	var amber := StandardMaterial3D.new()
	amber.albedo_color = Color(0.90, 0.48, 0.08)
	amber.roughness = 0.22
	amber.emission_enabled = true
	amber.emission = Color(1.0, 0.45, 0.06)
	amber.emission_energy_multiplier = 0.35

	# ---------- оболочки кузова ----------
	_add_shell(parent, "BodyShell", _body_rings(), paint, true, true)
	var fb_rings: Array = []
	var z := -2.105
	while z < -1.861:
		fb_rings.append(_rounded_ring(z, _curve(z, FB_TOP), _curve(z, FB_HW), _curve(z, FB_BOT), 0.05, 0.012, 2.5, 0.56))
		z += 0.028
	fb_rings.append(_rounded_ring(-1.86, _curve(-1.86, FB_TOP), _curve(-1.86, FB_HW), _curve(-1.86, FB_BOT), 0.05, 0.012, 2.5, 0.56))
	_add_shell(parent, "FrontBumper", fb_rings, paint, true, true)
	var rb_rings: Array = []
	z = 1.86
	while z < 2.104:
		rb_rings.append(_rounded_ring(z, _curve(z, RB_TOP), _curve(z, RB_HW), _curve(z, RB_BOT), 0.05, 0.012, 2.5, 0.56))
		z += 0.028
	rb_rings.append(_rounded_ring(2.105, _curve(2.105, RB_TOP), _curve(2.105, RB_HW), _curve(2.105, RB_BOT), 0.05, 0.012, 2.5, 0.56))
	_add_shell(parent, "RearBumper", rb_rings, paint, true, true)

	# ---------- каркас кабины: окрашенные панели и настоящие окна ----------
	var lift_ws := Vector3(0.0, 0.010, -0.007)
	var lift_ht := Vector3(0.0, 0.010, 0.008)
	_add_patch(parent, "CowlPanel", _top_rows_wide(GH_Z0, WS_Z0, 2, 6, Vector3.ZERO), paint)
	_add_patch(parent, "WindshieldGlass", _top_rows_ws(WS_Z0, GH_WS1, 18, 10, lift_ws), glass_front)
	_add_patch(parent, "HatchGlass", _top_rows_ht(GH_RR0, GH_ZR1, 16, 10, lift_ht), glass_dark)
	for sx in [-1.0, 1.0]:
		var sxf := float(sx)
		var tag := "L" if sxf < 0.0 else "R"
		_add_patch(parent, "PillarA_" + tag, _top_rows_pillar(WS_Z0, GH_WS1, 8, sxf, false, 4, Vector3.ZERO), paint)
		_add_patch(parent, "PillarC_" + tag, _top_rows_pillar(GH_RR0, GH_ZR1, 8, sxf, true, 4, Vector3.ZERO), paint)
	_add_patch(parent, "Roof", _top_rows_wide(GH_WS1, GH_RR0, 18, 8, Vector3.ZERO), paint)
	_add_patch(parent, "HatchBase", _top_rows_wide(GH_ZR1, GH_Z1, 2, 6, Vector3.ZERO), paint)
	for sx in [-1.0, 1.0]:
		var sxf := float(sx)
		var tag := "L" if sxf < 0.0 else "R"
		var z0 := GH_Z0
		var z1 := GH_Z1
		_add_patch(parent, "SideLow_" + tag, _side_rows(sxf, z0, z1, z0, z1, 0.0, V_BOT, 28, 2, 0.0), paint)
		_add_patch(parent, "SideRail_" + tag, _side_rows(sxf, z0, z1, z0, z1, V_TOP, 1.0, 28, 2, 0.0), paint)
		_add_patch(parent, "APillar_" + tag, _side_rows(sxf, z0, ZF_BOT, z0, ZF_TOP, V_BOT, V_TOP, 6, 4, 0.0), paint)
		_add_patch(parent, "GlassFront_" + tag, _side_rows(sxf, ZF_BOT, ZB1, ZF_TOP, ZB1, V_BOT, V_TOP, 10, 4, -0.003), glass_dark)
		_add_patch(parent, "GlassRear_" + tag, _side_rows(sxf, ZB2, ZR_BOT, ZB2, ZR_TOP, V_BOT, V_TOP, 14, 4, -0.003), glass_dark)
		_add_patch(parent, "CPillar_" + tag, _side_rows(sxf, ZR_BOT, z1, ZR_TOP, z1, V_BOT, V_TOP, 4, 4, 0.0), paint)
		_add_patch(parent, "BPillar_" + tag, _side_rows(sxf, 0.156, 0.254, 0.156, 0.254, 0.062, V_TOP + 0.006, 2, 4, 0.002), black)

	# ---------- детали кузова ----------
	var mb := MeshBatch.new()
	_det_underbody(mb, black, plastic, dark_metal)
	_det_front(mb, black, chrome, dark_metal, head_dark, head_glass, head_mat, amber)
	_det_rear(mb, black, chrome, dark_metal, tail_mat, tail_clear)
	_det_sides(mb, paint, paint_dk, black, chrome, dark_metal, mirror_mat, amber)
	_det_roof(mb, paint, paint_dk, black, tail_mat)
	_det_plates(mb, black, plate_mat)
	# подкрылки
	for sx in [-1.0, 1.0]:
		for az in [FRONT_AXLE_Z, REAR_AXLE_Z]:
			var liner := MeshInstance3D.new()
			var lcm := CylinderMesh.new()
			lcm.top_radius = 0.333
			lcm.bottom_radius = 0.333
			lcm.height = 0.16
			lcm.radial_segments = 20
			lcm.rings = 1
			liner.mesh = lcm
			liner.material_override = black
			liner.position = Vector3(float(sx) * 0.640, WHEEL_R, float(az))
			liner.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			parent.add_child(liner)
	mb.commit(parent, "CarDetails", true)

	# ---------- салон ----------
	var im := MeshBatch.new()
	_det_interior(im, interior, interior_lt, black, chrome, dark_metal)
	var interior_mi: MeshInstance3D = im.commit(parent, "CarInterior", false)
	if interior_mi != null:
		interior_mi.name = "CarInterior"

	# ---------- руль ----------
	var sw := Node3D.new()
	sw.name = "SteeringWheel"
	sw.position = Vector3(-0.37, 0.925, -0.225)
	sw.rotation_degrees = Vector3(-66.0, 0.0, 0.0)
	parent.add_child(sw)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.150
	torus.outer_radius = 0.188
	torus.rings = 24
	torus.ring_segments = 8
	var sw_mi := MeshInstance3D.new()
	sw_mi.name = "Rim"
	sw_mi.mesh = torus
	sw_mi.material_override = black
	sw_mi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	sw.add_child(sw_mi)
	var swmb := MeshBatch.new()
	swmb.add_box_basis(Vector3(0.0, 0.0, 0.0), Vector3(0.155, 0.022, 0.018), Basis.IDENTITY, dark_metal)
	swmb.add_box_basis(Vector3(-0.070, -0.045, 0.0), Vector3(0.022, 0.14, 0.018), Basis(Vector3.BACK, 0.72), dark_metal)
	swmb.add_box_basis(Vector3(0.070, -0.045, 0.0), Vector3(0.022, 0.14, 0.018), Basis(Vector3.BACK, -0.72), dark_metal)
	var sw_hub := MeshInstance3D.new()
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = 0.052
	hub_mesh.bottom_radius = 0.055
	hub_mesh.height = 0.035
	sw_hub.mesh = hub_mesh
	sw_hub.material_override = interior_lt
	sw_hub.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	sw.add_child(sw_hub)
	var sw_spokes: MeshInstance3D = swmb.commit(sw, "Spokes", false)
	if sw_spokes != null:
		sw_spokes.name = "Spokes"

	# ---------- номерные знаки и шильдики ----------
	_add_plate(parent, Vector3(0.0, 0.455, 2.1265), 0.0)
	_add_plate(parent, Vector3(0.0, 0.435, -2.1255), PI)
	var rear_badge := Label3D.new()
	rear_badge.name = "BadgePriora"
	rear_badge.text = "LADA PRIORA"
	rear_badge.font_size = 26
	rear_badge.pixel_size = 0.0015
	rear_badge.outline_size = 0
	rear_badge.modulate = Color(0.70, 0.72, 0.74)
	rear_badge.shaded = true
	rear_badge.double_sided = false
	rear_badge.position = Vector3(0.13, 0.742, 1.9985)
	parent.add_child(rear_badge)

	return {
		"head_mat": head_mat,
		"tail_mat": tail_mat,
		"glass_mat": glass_dark,
		"steering_wheel": sw,
		"paint_mat": paint,
	}

# ==================== ПАТЧИ КАБИНЫ ====================

static func _add_shell(parent: Node3D, nm: String, rings: Array, mat: Material, cap_start: bool, cap_end: bool) -> void:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = _loft_mesh(rings, mat, cap_start, cap_end)
	parent.add_child(mi)


static func _add_patch(parent: Node3D, nm: String, rows: Array, mat: Material) -> void:
	if rows.is_empty():
		return
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = _loft_mesh(rows, mat, false, false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


static func _ws_half(z: float) -> float:
	var t := clampf((z - WS_Z0) / (GH_WS1 - WS_Z0), 0.0, 1.0)
	return lerpf(0.80, 0.70, t)


static func _ht_half(z: float) -> float:
	var t := clampf((z - GH_RR0) / (GH_ZR1 - GH_RR0), 0.0, 1.0)
	return lerpf(0.72, 0.80, t)


static func _top_rows_wide(z0: float, z1: float, nz: int, na: int, lift: Vector3) -> Array:
	var rows: Array = []
	for iz in nz + 1:
		var z := lerpf(z0, z1, float(iz) / float(nz))
		var row := PackedVector3Array()
		for ia in na + 1:
			var a := lerpf(1.0, -1.0, float(ia) / float(na))
			row.append(_gh_top_point(a, z) + lift)
		rows.append(row)
	return rows


static func _top_rows_ws(z0: float, z1: float, nz: int, na: int, lift: Vector3) -> Array:
	var rows: Array = []
	for iz in nz + 1:
		var z := lerpf(z0, z1, float(iz) / float(nz))
		var w := _ws_half(z)
		var row := PackedVector3Array()
		for ia in na + 1:
			var a := lerpf(w, -w, float(ia) / float(na))
			row.append(_gh_top_point(a, z) + lift)
		rows.append(row)
	return rows


static func _top_rows_ht(z0: float, z1: float, nz: int, na: int, lift: Vector3) -> Array:
	var rows: Array = []
	for iz in nz + 1:
		var z := lerpf(z0, z1, float(iz) / float(nz))
		var w := _ht_half(z)
		var row := PackedVector3Array()
		for ia in na + 1:
			var a := lerpf(w, -w, float(ia) / float(na))
			row.append(_gh_top_point(a, z) + lift)
		rows.append(row)
	return rows


static func _top_rows_pillar(z0: float, z1: float, nz: int, side: float, hatch: bool, na: int, lift: Vector3) -> Array:
	var rows: Array = []
	for iz in nz + 1:
		var z := lerpf(z0, z1, float(iz) / float(nz))
		var w := _ht_half(z) if hatch else _ws_half(z)
		var row := PackedVector3Array()
		for ia in na + 1:
			var t := float(ia) / float(na)
			var a := lerpf(-w, -1.0, t) if side < 0.0 else lerpf(1.0, w, t)
			row.append(_gh_top_point(a, z) + lift)
		rows.append(row)
	return rows


static func _side_rows(sxf: float, z00: float, z10: float, z01: float, z11: float, v0: float, v1: float, nu: int, nw: int, out: float) -> Array:
	var rows: Array = []
	for iu in nu + 1:
		var u := float(iu) / float(nu)
		var row := PackedVector3Array()
		for iw in nw + 1:
			var w := float(iw) / float(nw)
			if sxf > 0.0:
				w = 1.0 - w
			var z := lerpf(lerpf(z00, z10, u), lerpf(z01, z11, u), w)
			var v := lerpf(v0, v1, w)
			row.append(_gh_side_point(sxf, z, v, out))
		rows.append(row)
	return rows


# ==================== КРИВЫЕ КУЗОВА ====================

static func _curve(z: float, pts: Array) -> float:
	if z <= float(pts[0][0]):
		return float(pts[0][1])
	for i in range(pts.size() - 1):
		var z0 := float(pts[i][0])
		var z1 := float(pts[i + 1][0])
		if z <= z1:
			var t := clampf((z - z0) / (z1 - z0), 0.0, 1.0)
			var s := t * t * (3.0 - 2.0 * t)
			return lerpf(float(pts[i][1]), float(pts[i + 1][1]), s)
	return float(pts[pts.size() - 1][1])


static func _body_bottom(z: float) -> float:
	var base := 0.19
	if z < -1.88:
		base = lerpf(0.19, 0.30, clampf((-1.88 - z) / 0.15, 0.0, 1.0))
	elif z > 1.88:
		base = lerpf(0.19, 0.31, clampf((z - 1.88) / 0.13, 0.0, 1.0))
	var b := base
	for az in [FRONT_AXLE_Z, REAR_AXLE_Z]:
		var azf: float = az
		var dz := absf(z - azf)
		if dz < ARCH_R:
			var arch := WHEEL_R + sqrt(ARCH_R * ARCH_R - dz * dz)
			if arch > b:
				b = arch
	return b


static func _side_x(z: float, y: float) -> float:
	var top := _curve(z, TOP_PTS)
	var hw := _curve(z, WIDTH_PTS)
	var b := _body_bottom(z)
	var sy := maxf(top - 0.058, b + 0.035)
	var t := clampf((y - b) / maxf(0.001, sy - b), 0.0, 1.0)
	return hw - 0.055 * (1.0 - t) * (1.0 - t) - 0.020 * t * t + 0.018 * sin(PI * t)


static func _body_surface_y(x: float, z: float) -> float:
	var top := _curve(z, TOP_PTS)
	var hw := _curve(z, WIDTH_PTS)
	var sy := top - 0.058
	var sx := hw - 0.041
	var a := clampf(absf(x) / maxf(0.05, sx), 0.0, 1.0)
	return sy + (top - sy) * pow(maxf(0.0, 1.0 - pow(a, 2.1)), 0.58)


static func _rounded_ring(z: float, top: float, hw: float, b: float, side_inset: float, bulge: float, arc_pow: float, arc_exp: float) -> PackedVector3Array:
	var sy := maxf(top - 0.058, b + 0.035)
	var ring := PackedVector3Array()
	var ts := [0.0, 0.36, 0.70]
	for t in ts:
		var tt: float = t
		var y := lerpf(b, sy, tt)
		var x := hw - side_inset * (1.0 - tt) * (1.0 - tt) - 0.020 * tt * tt + bulge * sin(PI * tt)
		ring.append(Vector3(-x, y, z))
	for k in 7:
		var a := lerpf(-1.0, 1.0, float(k) / 6.0)
		var x2 := (hw - side_inset * 0.75) * a
		var y2 := sy + (top - sy) * pow(maxf(0.0, 1.0 - pow(absf(a), arc_pow)), arc_exp)
		ring.append(Vector3(x2, y2, z))
	for i in range(2, -1, -1):
		var tt2: float = ts[i]
		var y3 := lerpf(b, sy, tt2)
		var x3 := hw - side_inset * (1.0 - tt2) * (1.0 - tt2) - 0.020 * tt2 * tt2 + bulge * sin(PI * tt2)
		ring.append(Vector3(x3, y3, z))
	return ring


static func _body_rings() -> Array:
	var zs: Array = []
	var z := -2.02
	while z < 1.995:
		zs.append(z)
		z += 0.07
	zs.append(1.995)
	for az in [FRONT_AXLE_Z, REAR_AXLE_Z]:
		var azf: float = az
		for d in [-ARCH_R, -ARCH_R + 0.006, -0.28, -0.14, 0.0, 0.14, 0.28, ARCH_R - 0.006, ARCH_R]:
			zs.append(azf + float(d))
	zs.sort()
	var rings: Array = []
	var last := -999.0
	for zz in zs:
		var zf: float = zz
		if absf(zf - last) < 0.004:
			continue
		last = zf
		rings.append(_rounded_ring(zf, _curve(zf, TOP_PTS), _curve(zf, WIDTH_PTS), _body_bottom(zf), 0.055, 0.018, 2.1, 0.58))
	return rings


static func _gh_base_y(z: float) -> float:
	return _curve(z, TOP_PTS) - 0.020


static func _gh_roof_y(z: float) -> float:
	var base := _gh_base_y(z)
	if z <= GH_Z0:
		return base + 0.002
	if z <= GH_WS1:
		var t := (z - GH_Z0) / (GH_WS1 - GH_Z0)
		return lerpf(base + 0.002, 1.398, pow(t, 0.96))
	if z <= GH_RR0:
		var t2 := (z - GH_WS1) / (GH_RR0 - GH_WS1)
		return 1.398 + 0.032 * sin(t2 * PI)
	if z <= GH_ZR1:
		var t3 := (z - GH_RR0) / (GH_ZR1 - GH_RR0)
		var y_end := _gh_base_y(GH_ZR1) + 0.012
		return lerpf(1.398, y_end, pow(t3, 1.03))
	return base + 0.002


static func _gh_widths(z: float) -> Vector2:
	var bw := 0.790
	if z < 0.0:
		bw = lerpf(0.775, 0.790, clampf((z - GH_Z0) / 0.72, 0.0, 1.0))
	elif z > 0.9:
		bw = lerpf(0.790, 0.752, clampf((z - 0.9) / (GH_Z1 - 0.9), 0.0, 1.0))
	var tw := 0.618
	if z < GH_WS1:
		tw = lerpf(0.668, 0.618, clampf((z - GH_Z0) / (GH_WS1 - GH_Z0), 0.0, 1.0))
	elif z > GH_RR0:
		tw = lerpf(0.618, 0.590, clampf((z - GH_RR0) / (GH_ZR1 - GH_RR0), 0.0, 1.0))
	else:
		tw = 0.618 + 0.012 * sin((z - GH_WS1) / (GH_RR0 - GH_WS1) * PI)
	return Vector2(bw, tw)


static func _gh_top_point(a: float, z: float) -> Vector3:
	var base := _gh_base_y(z)
	var roof := _gh_roof_y(z)
	var tw := _gh_widths(z).y
	var y := roof + 0.012 - 0.026 * a * a
	if z <= GH_Z0 + 0.001 or z >= GH_Z1 - 0.001:
		y = base + 0.003
	return Vector3(a * tw, maxf(y, base + 0.002), z)


static func _gh_side_point(side: float, z: float, v: float, out: float) -> Vector3:
	var base := _gh_base_y(z)
	var roof := _gh_roof_y(z)
	var w := _gh_widths(z)
	var bw := w.x
	var tw := w.y
	var p0 := Vector2(bw, base + 0.003)
	var p1 := Vector2((bw + tw) * 0.5 + 0.012, lerpf(base, roof, 0.52))
	var p2 := Vector2(tw + 0.014, maxf(base + 0.003, roof - 0.085))
	var p3 := Vector2(tw, maxf(base + 0.003, roof - 0.014))
	var vv := clampf(v, 0.0, 1.0)
	var px := 0.0
	var py := 0.0
	if vv <= 0.36:
		var t := vv / 0.36
		px = lerpf(p0.x, p1.x, t)
		py = lerpf(p0.y, p1.y, t)
	elif vv <= 0.72:
		var t2 := (vv - 0.36) / 0.36
		px = lerpf(p1.x, p2.x, t2)
		py = lerpf(p1.y, p2.y, t2)
	else:
		var t3 := (vv - 0.72) / 0.28
		px = lerpf(p2.x, p3.x, t3)
		py = lerpf(p2.y, p3.y, t3)
	return Vector3(side * (px + out), maxf(base + 0.001, py), z)


# ==================== ПОСТРОЕНИЕ СЕТОК ====================

static func _loft_mesh(rings: Array, mat: Material, cap_start: bool, cap_end: bool) -> ArrayMesh:
	var verts := PackedVector3Array()
	var tris := PackedInt32Array()
	var n: int = (rings[0] as PackedVector3Array).size()
	for r in rings:
		var ring: PackedVector3Array = r
		for p in ring:
			verts.append(p)
	for k in range(rings.size() - 1):
		var ba := k * n
		var bb := (k + 1) * n
		for i in range(n - 1):
			tris.append(ba + i)
			tris.append(bb + i + 1)
			tris.append(bb + i)
			tris.append(ba + i)
			tris.append(ba + i + 1)
			tris.append(bb + i + 1)
	if cap_start:
		var ring0: PackedVector3Array = rings[0]
		var c0 := Vector3(0.0, _ring_avg_y(ring0), ring0[0].z)
		var ci := verts.size()
		verts.append(c0)
		for i in range(n - 1):
			tris.append(ci)
			tris.append(i)
			tris.append(i + 1)
	if cap_end:
		var last_ring: PackedVector3Array = rings[rings.size() - 1]
		var base_idx := (rings.size() - 1) * n
		var c1 := Vector3(0.0, _ring_avg_y(last_ring), last_ring[0].z)
		var ci2 := verts.size()
		verts.append(c1)
		for i in range(n - 1):
			tris.append(ci2)
			tris.append(base_idx + i + 1)
			tris.append(base_idx + i)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	for v in verts:
		st.add_vertex(v)
	for t in tris:
		st.add_index(t)
	st.generate_normals()
	return st.commit()


static func _ring_avg_y(ring: PackedVector3Array) -> float:
	var s := 0.0
	for p in ring:
		s += p.y
	return s / float(ring.size())


static func _panel(mb: MeshBatch, a: Vector2, b: Vector2, y: float, height: float, thick: float, mat: Material, proud: float = 0.005) -> void:
	var d := b - a
	if d.length() < 0.0001:
		return
	var t2 := d.normalized()
	var mid := (a + b) * 0.5
	var n2 := Vector2(-t2.y, t2.x)
	if n2.dot(-mid) < 0.0:
		n2 = -n2
	var t := Vector3(t2.x, 0.0, t2.y)
	var n := Vector3(n2.x, 0.0, n2.y)
	var center := Vector3(mid.x, y, mid.y) + n * (thick * 0.5 - proud)
	var bas := Basis(t, Vector3.UP, t.cross(Vector3.UP))
	mb.add_box_basis(center, Vector3(d.length(), height, thick), bas, mat)


static func _side_seam(mb: MeshBatch, sxf: float, z: float, y0: float, y1: float, mat: Material) -> void:
	var prev := Vector3.ZERO
	var n := 6
	for i in n + 1:
		var y := lerpf(y0, y1, float(i) / float(n))
		var p := Vector3(sxf * (_side_x(z, y) + 0.002), y, z)
		if i > 0:
			mb.add_beam(prev, p, 0.007, 0.010, mat)
		prev = p


# ==================== ДЕТАЛИ КУЗОВА ====================

static func _det_underbody(mb: MeshBatch, black: Material, plastic: Material, dark_metal: Material) -> void:
	mb.add_box(Vector3(0.0, 0.205, 0.0), Vector3(1.50, 0.07, 3.72), black)
	# передний бампер: воздухозаборник, планка, нижняя губа
	mb.add_box(Vector3(0.0, 0.352, -2.101), Vector3(0.98, 0.080, 0.028), black)
	mb.add_box(Vector3(0.0, 0.352, -2.113), Vector3(0.86, 0.013, 0.014), dark_metal)
	mb.add_box(Vector3(0.0, 0.318, -2.104), Vector3(1.30, 0.040, 0.028), black)
	# задний бампер: тёмная вставка и юбка
	mb.add_box(Vector3(0.0, 0.335, 2.102), Vector3(1.10, 0.055, 0.028), black)
	mb.add_box(Vector3(0.0, 0.300, 2.030), Vector3(1.28, 0.050, 0.150), black)


static func _det_front(mb: MeshBatch, black: Material, chrome: Material, dark_metal: Material, head_dark: Material, head_glass: Material, head_mat: Material, amber: Material) -> void:
	# решётка радиатора
	mb.add_box(Vector3(0.0, 0.682, -2.100), Vector3(0.60, 0.105, 0.022), black)
	for gy in [0.652, 0.682, 0.712]:
		mb.add_box(Vector3(0.0, float(gy), -2.113), Vector3(0.585, 0.010, 0.010), dark_metal)
	mb.add_box(Vector3(0.0, 0.737, -2.108), Vector3(0.62, 0.014, 0.024), chrome)
	mb.add_sphere_low(Vector3(0.0, 0.682, -2.114), Vector3(0.090, 0.034, 0.014), 8, 18, chrome)
	mb.add_sphere_low(Vector3(0.0, 0.682, -2.122), Vector3(0.064, 0.021, 0.010), 6, 14, black)
	mb.add_box_basis(Vector3(-0.015, 0.682, -2.130), Vector3(0.036, 0.010, 0.006), Basis(Vector3.BACK, 0.50), chrome)
	mb.add_box_basis(Vector3(0.015, 0.682, -2.130), Vector3(0.036, 0.010, 0.006), Basis(Vector3.BACK, -0.50), chrome)
	for sx in [-1.0, 1.0]:
		var sxf := float(sx)
		# противотуманки
		mb.add_box(Vector3(sxf * 0.575, 0.445, -2.102), Vector3(0.15, 0.10, 0.020), black)
		mb.add_sphere_low(Vector3(sxf * 0.575, 0.445, -2.111), Vector3(0.062, 0.052, 0.012), 6, 14, chrome)
		mb.add_sphere_low(Vector3(sxf * 0.575, 0.445, -2.117), Vector3(0.046, 0.039, 0.010), 6, 12, head_mat)
		# фары: корпус, колпак, поворотник на углу, обёртка на крыло
		mb.add_box(Vector3(sxf * 0.482, 0.690, -2.100), Vector3(0.365, 0.128, 0.022), head_dark)
		mb.add_box(Vector3(sxf * 0.482, 0.690, -2.108), Vector3(0.335, 0.100, 0.014), head_glass)
		_panel(mb, Vector2(sxf * 0.662, -2.100), Vector2(sxf * 0.790, -1.948), 0.690, 0.118, 0.020, head_dark, 0.006)
		_panel(mb, Vector2(sxf * 0.672, -2.098), Vector2(sxf * 0.784, -1.955), 0.690, 0.094, 0.014, head_glass, 0.014)
		var fsx := sxf * _side_x(-1.948, 0.70)
		_panel(mb, Vector2(sxf * 0.790, -1.948), Vector2(fsx, -1.720), 0.705, 0.086, 0.020, head_dark, 0.006)
		_panel(mb, Vector2(sxf * 0.786, -1.952), Vector2(sxf * (_side_x(-1.740, 0.705)), -1.740), 0.705, 0.064, 0.014, head_glass, 0.014)
		_panel(mb, Vector2(sxf * 0.712, -2.043), Vector2(sxf * 0.772, -1.962), 0.690, 0.074, 0.012, amber, 0.020)
		# отражатели и линзы
		mb.add_sphere_low(Vector3(sxf * 0.395, 0.690, -2.104), Vector3(0.058, 0.046, 0.010), 6, 14, chrome)
		mb.add_sphere_low(Vector3(sxf * 0.395, 0.690, -2.107), Vector3(0.040, 0.031, 0.008), 6, 12, head_mat)
		mb.add_sphere_low(Vector3(sxf * 0.585, 0.690, -2.104), Vector3(0.052, 0.044, 0.010), 6, 14, chrome)
		mb.add_sphere_low(Vector3(sxf * 0.585, 0.690, -2.107), Vector3(0.036, 0.029, 0.008), 6, 12, head_mat)


static func _det_rear(mb: MeshBatch, black: Material, chrome: Material, dark_metal: Material, tail_mat: Material, tail_clear: Material) -> void:
	for sx in [-1.0, 1.0]:
		var sxf := float(sx)
		# задние фонари: задняя плоскость и обёртка на крыло
		_panel(mb, Vector2(sxf * 0.410, 1.994), Vector2(sxf * 0.672, 1.994), 0.842, 0.155, 0.018, tail_mat, 0.004)
		var q1 := _side_x(1.974, 0.842)
		var q2 := _side_x(1.770, 0.845)
		_panel(mb, Vector2(sxf * 0.672, 1.994), Vector2(sxf * q1, 1.974), 0.842, 0.155, 0.018, tail_mat, 0.004)
		_panel(mb, Vector2(sxf * q1, 1.974), Vector2(sxf * q2, 1.770), 0.842, 0.148, 0.018, tail_mat, 0.004)
		# белая секция заднего хода
		mb.add_box(Vector3(sxf * 0.505, 0.792, 2.000), Vector3(0.095, 0.038, 0.010), tail_clear)
		# катафот на бампере
		mb.add_box(Vector3(sxf * 0.585, 0.395, 2.104), Vector3(0.15, 0.034, 0.012), tail_mat)
	# эмблема и личинка замка на крышке багажника
	mb.add_sphere_low(Vector3(0.0, 0.845, 1.997), Vector3(0.086, 0.032, 0.014), 8, 18, chrome)
	mb.add_sphere_low(Vector3(0.0, 0.845, 2.005), Vector3(0.060, 0.018, 0.009), 6, 14, black)
	mb.add_box_basis(Vector3(-0.014, 0.845, 2.011), Vector3(0.034, 0.010, 0.005), Basis(Vector3.BACK, 0.50), chrome)
	mb.add_box_basis(Vector3(0.014, 0.845, 2.011), Vector3(0.034, 0.010, 0.005), Basis(Vector3.BACK, -0.50), chrome)
	mb.add_box(Vector3(0.0, 0.772, 1.998), Vector3(0.085, 0.040, 0.016), black)
	mb.add_box(Vector3(0.0, 0.772, 2.007), Vector3(0.024, 0.014, 0.006), chrome)
	# задний стеклоочиститель
	var wp := _gh_top_point(0.62, 1.660) + Vector3(0.0, 0.018, 0.004)
	var we := _gh_top_point(0.0, 1.612) + Vector3(0.0, 0.020, 0.004)
	mb.add_beam(wp, we, 0.020, 0.016, black)
	mb.add_box_basis(wp + Vector3(0.0, 0.004, 0.0), Vector3(0.06, 0.026, 0.06), Basis.IDENTITY, black)
	# выхлопная труба
	mb.add_beam(Vector3(0.46, 0.225, 1.96), Vector3(0.46, 0.220, 2.070), 0.055, 0.055, dark_metal)


static func _det_sides(mb: MeshBatch, paint: Material, paint_dk: Material, black: Material, chrome: Material, dark_metal: Material, mirror_mat: Material, amber: Material) -> void:
	for sx in [-1.0, 1.0]:
		var sxf := float(sx)
		# зеркала заднего вида
		mb.add_box(Vector3(sxf * 0.842, 0.965, -0.545), Vector3(0.090, 0.034, 0.056), black)
		mb.add_beveled_box(Vector3(sxf * 0.925, 0.992, -0.548), Vector3(0.175, 0.105, 0.095), paint, -sxf * 0.12, 0.030)
		mb.add_box(Vector3(sxf * 0.920, 0.992, -0.498), Vector3(0.125, 0.075, 0.008), mirror_mat)
		# ручки дверей
		for hz in [-0.155, 0.725]:
			var hzf := float(hz)
			var hy := 0.858
			var hx := sxf * (_side_x(hzf, hy) + 0.012)
			mb.add_beveled_box(Vector3(hx, hy, hzf), Vector3(0.032, 0.042, 0.180), black, 0.0, 0.012)
			mb.add_box(Vector3(sxf * (_side_x(hzf - 0.062, hy) + 0.030), hy, hzf - 0.062), Vector3(0.010, 0.020, 0.026), chrome)
		# повторитель поворота на крыле
		mb.add_box(Vector3(sxf * (_side_x(-0.800, 0.785) + 0.008), 0.785, -0.800), Vector3(0.016, 0.034, 0.075), amber)
		# зазоры дверей
		_side_seam(mb, sxf, -0.628, 0.255, 0.900, paint_dk)
		_side_seam(mb, sxf, 0.205, 0.255, 0.900, paint_dk)
		_side_seam(mb, sxf, 1.098, 0.255, 0.915, paint_dk)
		# уплотнитель стёкол по нижней кромке
		var prev := Vector3.ZERO
		var n := 16
		for i in n + 1:
			var zz := lerpf(GH_Z0 + 0.015, GH_Z1 - 0.015, float(i) / float(n))
			var p := _gh_side_point(sxf, zz, 0.055, 0.004)
			if i > 0:
				mb.add_beam(prev, p, 0.020, 0.026, black)
			prev = p
		# порог (тёмная накладка)
		mb.add_box(Vector3(sxf * (_side_x(0.05, 0.218) + 0.001), 0.218, 0.05), Vector3(0.016, 0.048, 1.86), black)
	# круглый лючок бензобака слева
	var fz := 1.300
	var fy := 0.805
	var fr := 0.108
	var fprev := Vector3.ZERO
	for i in 15:
		var a := TAU * float(i) / 14.0
		var pz := fz + cos(a) * fr
		var py := fy + sin(a) * fr
		var pp := Vector3(-(_side_x(pz, py) + 0.003), py, pz)
		if i > 0:
			mb.add_beam(fprev, pp, 0.006, 0.008, paint_dk)
		fprev = pp


static func _det_roof(mb: MeshBatch, paint: Material, paint_dk: Material, black: Material, tail_mat: Material) -> void:
	# антенна на крыше сзади
	var ab := _gh_top_point(0.0, 0.900)
	mb.add_box(Vector3(ab.x, ab.y + 0.02, ab.z), Vector3(0.045, 0.045, 0.045), black)
	mb.add_beam(Vector3(ab.x, ab.y + 0.02, ab.z), Vector3(ab.x, ab.y + 0.27, ab.z + 0.070), 0.007, 0.007, black)
	# спойлер над стеклом багажника и верхний стоп-сигнал
	mb.add_box_basis(Vector3(0.0, 1.394, 1.032), Vector3(1.06, 0.040, 0.150), Basis(Vector3.RIGHT, 0.17), paint)
	mb.add_box_basis(Vector3(0.0, 1.371, 1.090), Vector3(0.34, 0.014, 0.026), Basis(Vector3.RIGHT, 0.17), tail_mat)
	# жабо и щётки стеклоочистителя
	var cowl_y := _body_surface_y(0.0, -0.714)
	mb.add_box(Vector3(0.0, cowl_y + 0.012, -0.716), Vector3(1.16, 0.036, 0.050), black)
	var lift := Vector3(0.0, 0.014, -0.008)
	mb.add_beam(_gh_top_point(-0.46, -0.662) + lift, _gh_top_point(-0.10, -0.585) + lift, 0.022, 0.014, black)
	mb.add_beam(_gh_top_point(0.06, -0.664) + lift, _gh_top_point(0.42, -0.588) + lift, 0.022, 0.014, black)
	# линии капота
	for sx in [-1.0, 1.0]:
		var sxf := float(sx)
		var prev := Vector3.ZERO
		for i in 7:
			var t := float(i) / 6.0
			var zz := lerpf(-0.742, -2.010, t)
			var hx := lerpf(0.585, 0.575, t) * sxf
			var pp := Vector3(hx, _body_surface_y(hx, zz) + 0.004, zz)
			if i > 0:
				mb.add_beam(prev, pp, 0.008, 0.006, paint_dk)
			prev = pp
	var hp := Vector3.ZERO
	for i in 7:
		var hx2 := lerpf(-0.56, 0.56, float(i) / 6.0)
		var pp2 := Vector3(hx2, _body_surface_y(hx2, -2.026) + 0.004, -2.026)
		if i > 0:
			mb.add_beam(hp, pp2, 0.008, 0.006, paint_dk)
		hp = pp2


static func _det_plates(mb: MeshBatch, black: Material, plate_mat: Material) -> void:
	mb.add_box(Vector3(0.0, 0.455, 2.106), Vector3(0.63, 0.175, 0.018), black)
	mb.add_box(Vector3(0.0, 0.455, 2.117), Vector3(0.545, 0.125, 0.010), plate_mat)
	mb.add_box(Vector3(0.0, 0.435, -2.106), Vector3(0.63, 0.175, 0.018), black)
	mb.add_box(Vector3(0.0, 0.435, -2.117), Vector3(0.545, 0.125, 0.010), plate_mat)


static func _det_interior(im: MeshBatch, interior: Material, interior_lt: Material, black: Material, chrome: Material, dark_metal: Material) -> void:
	im.add_box(Vector3(0.0, 0.265, 0.20), Vector3(1.46, 0.045, 2.52), interior)
	im.add_box(Vector3(0.0, 0.835, -0.47), Vector3(1.48, 0.235, 0.46), interior)
	im.add_box(Vector3(0.0, 0.955, -0.50), Vector3(1.46, 0.030, 0.40), interior)
	im.add_beveled_box(Vector3(-0.37, 0.942, -0.50), Vector3(0.42, 0.12, 0.32), interior_lt, 0.0, 0.02)
	im.add_box(Vector3(0.0, 0.65, -0.42), Vector3(0.26, 0.56, 0.26), MatLib.flat_material(Color(0.14, 0.15, 0.16), 0.5, 0.25))
	im.add_box(Vector3(0.0, 0.59, -0.36), Vector3(0.30, 0.035, 0.34), MatLib.flat_material(Color(0.50, 0.52, 0.54), 0.3, 0.6))
	im.add_box(Vector3(-0.02, 0.66, -0.30), Vector3(0.16, 0.06, 0.22), interior_lt)
	im.add_beam(Vector3(-0.02, 0.69, -0.29), Vector3(-0.02, 0.785, -0.25), 0.035, 0.035, chrome)
	im.add_sphere_low(Vector3(-0.02, 0.805, -0.245), Vector3(0.072, 0.072, 0.072), 5, 10, black)
	im.add_box(Vector3(-0.37, 0.912, -0.515), Vector3(0.38, 0.110, 0.05), MatLib.flat_material(Color(0.05, 0.07, 0.09), 0.15))
	for sx in [-1.0, 1.0]:
		var sex := float(sx) * 0.38
		im.add_beveled_box(Vector3(sex, 0.675, -0.02), Vector3(0.50, 0.17, 0.54), interior, 0.0, 0.04)
		im.add_beveled_box(Vector3(sex, 0.925, 0.235), Vector3(0.49, 0.56, 0.15), interior, 0.0, 0.04)
		im.add_box(Vector3(sex, 0.945, 0.165), Vector3(0.30, 0.44, 0.05), interior_lt)
		im.add_beveled_box(Vector3(sex, 1.275, 0.27), Vector3(0.27, 0.20, 0.12), interior, 0.0, 0.035)
	im.add_box(Vector3(0.0, 0.68, 0.80), Vector3(1.24, 0.17, 0.52), interior)
	im.add_beam(Vector3(-0.61, 0.70, 1.06), Vector3(0.61, 0.70, 1.06), 0.15, 0.52, interior)
	for sx in [-1.0, 1.0]:
		var sx2 := float(sx)
		im.add_beveled_box(Vector3(sx2 * 0.36, 1.26, 1.08), Vector3(0.27, 0.19, 0.12), interior, 0.0, 0.03)
		im.add_box(Vector3(sx2 * 0.765, 0.60, 0.32), Vector3(0.045, 0.58, 2.02), interior_lt)
		im.add_box(Vector3(sx2 * 0.715, 1.12, 0.34), Vector3(0.022, 0.44, 1.58), interior)
		im.add_box(Vector3(sx2 * 0.33, 1.325, -0.055), Vector3(0.34, 0.022, 0.13), interior)
	im.add_box(Vector3(0.0, 1.352, 0.42), Vector3(1.18, 0.030, 1.12), interior)
	im.add_box(Vector3(0.0, 0.55, -0.705), Vector3(1.42, 0.72, 0.030), interior)
	im.add_box(Vector3(0.0, 1.16, 1.42), Vector3(1.22, 0.40, 0.030), interior)
	im.add_box(Vector3(0.0, 0.86, 1.44), Vector3(1.28, 0.28, 0.030), interior)
	im.add_box(Vector3(0.0, 0.985, 1.46), Vector3(1.24, 0.030, 0.36), interior)
	im.add_box(Vector3(0.0, 1.385, 1.00), Vector3(1.10, 0.050, 0.060), interior)
	im.add_box(Vector3(0.0, 1.30, -0.34), Vector3(0.25, 0.07, 0.045), black)
	im.add_box(Vector3(0.0, 1.330, 0.25), Vector3(0.14, 0.020, 0.085), MatLib.flat_material(Color(0.90, 0.86, 0.72), 0.6))


static func _add_plate(parent: Node3D, pos: Vector3, rot_y: float) -> void:
	var lbl := Label3D.new()
	lbl.name = "LicensePlate"
	lbl.text = "У 579 ЕО 323"
	lbl.font_size = 58
	lbl.pixel_size = 0.00185
	lbl.outline_size = 0
	lbl.modulate = Color(0.055, 0.055, 0.065)
	lbl.shaded = true
	lbl.double_sided = false
	lbl.position = pos
	lbl.rotation.y = rot_y
	parent.add_child(lbl)
	var rus := Label3D.new()
	rus.name = "PlateRus"
	rus.text = "RUS"
	rus.font_size = 24
	rus.pixel_size = 0.00145
	rus.outline_size = 0
	rus.modulate = Color(0.055, 0.055, 0.065)
	rus.shaded = true
	rus.double_sided = false
	var off := Vector3(0.205, -0.035, 0.0)
	var zoff := 0.0015
	if absf(rot_y) > 1.0:
		off.x = -off.x
		zoff = -zoff
	rus.position = pos + Vector3(off.x, off.y, zoff)
	rus.rotation.y = rot_y
	parent.add_child(rus)


# ==================== КОЛЕСО ====================

static func make_wheel_mesh() -> ArrayMesh:
	var mb := MeshBatch.new()
	var rubber: Material = MatLib.flat_material(Color(0.038, 0.038, 0.042), 0.94)
	var silver: Material = MatLib.flat_material(Color(0.68, 0.70, 0.72), 0.26, 0.80)
	var dark: Material = MatLib.flat_material(Color(0.055, 0.058, 0.062), 0.60)
	var chrome: Material = MatLib.flat_material(Color(0.82, 0.83, 0.84), 0.14, 0.93)
	mb.add_prism(Vector2.ZERO, Vector2(WHEEL_R, WHEEL_R), -0.093, 0.093, 26, rubber, 1.0, 0.0, true, true)
	mb.add_prism(Vector2.ZERO, Vector2(WHEEL_R - 0.012, WHEEL_R - 0.012), -0.099, 0.099, 26, rubber, 0.955, 0.0, true, true)
	mb.add_prism(Vector2.ZERO, Vector2(0.214, 0.214), -0.101, 0.101, 22, silver, 1.0, 0.0, true, true)
	mb.add_prism(Vector2.ZERO, Vector2(0.196, 0.196), -0.104, 0.104, 22, dark, 1.0, 0.0, true, true)
	for side in [-1.0, 1.0]:
		var sf := float(side)
		var y_pos := sf * 0.109
		for k in 5:
			var ang := TAU * float(k) / 5.0
			var cx := cos(ang) * 0.110
			var cz := sin(ang) * 0.110
			var yaw := PI * 0.5 - ang
			mb.add_box(Vector3(cx, y_pos, cz), Vector3(0.062, 0.020, 0.164), silver, yaw)
			mb.add_box(Vector3(cos(ang + 0.14) * 0.176, y_pos, sin(ang + 0.14) * 0.176), Vector3(0.032, 0.014, 0.050), chrome, yaw)
		mb.add_prism(Vector2.ZERO, Vector2(0.060, 0.060), y_pos - 0.012, y_pos + 0.012, 16, silver, 1.0, 0.0, true, true)
		mb.add_prism(Vector2.ZERO, Vector2(0.030, 0.030), y_pos + 0.010, y_pos + 0.022, 12, chrome, 1.0, 0.0, true, true)
	return mb.commit_mesh()
