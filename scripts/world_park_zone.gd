class_name WorldParkZone
extends RefCounted
## Парковая зона по фото 1–8: кольца-качели (можно сесть), жёлтая и зелёная детские площадки рядом,
## общая площадка по фото 6 и 8, ёлка в центре парка и крытая эстрада с белой крышей на площади.

const RINGS_C := Vector2(111.0, 292.0)
const RINGS_W := 16.0
const RINGS_D := 8.0
const YELLOW_C := Vector2(116.0, 304.0)
const YELLOW_W := 12.0
const YELLOW_D := 14.0
const GREEN_C := Vector2(132.75, 304.5)
const GREEN_W := 14.5
const GREEN_D := 13.0
const TREE_C := Vector2(19.0, 231.0)
const PAVILION_C := Vector2(-150.0, 327.5)
const PAVILION_W := 16.0
const PAVILION_D := 8.0
const CLEAR_RECTS := [[101.0, 286.0, 143.0, 313.0], [8.0, 220.0, 30.0, 242.0]]


static func build(world: WorldBuilder) -> void:
	var m := _make_mats(world)
	# ---------- восточная часть парка: кольца и две площадки ----------
	var east_root := Node3D.new()
	east_root.name = "ParkZoneEast"
	world.get_chunk_at(GREEN_C.x, GREEN_C.y).add_child(east_root)
	var emk := MeshBatch.new()
	var ebody := StaticBody3D.new()
	ebody.name = "ParkZoneColliders"
	ebody.collision_layer = 1
	ebody.collision_mask = 0
	east_root.add_child(ebody)
	_build_rings_area(world, east_root, emk, ebody, m)
	_build_yellow_yard(world, emk, ebody, m)
	_build_green_yard(world, emk, ebody, m)
	emk.commit(east_root, "ParkZoneEastGeometry", true)
	# ---------- центральная площадь: крытая эстрада; ёлка — в центре парка (TREE_C) ----------
	var sq_root := Node3D.new()
	sq_root.name = "ParkZoneSquare"
	world.get_chunk_at(TREE_C.x, TREE_C.y).add_child(sq_root)
	var smk := MeshBatch.new()
	var sbody := StaticBody3D.new()
	sbody.name = "ParkZoneSquareColliders"
	sbody.collision_layer = 1
	sbody.collision_mask = 0
	sq_root.add_child(sbody)
	_build_new_year_tree(world, sq_root, smk, sbody, m)
	_build_pavilion(world, smk, sbody, m)
	smk.commit(sq_root, "ParkZoneSquareGeometry", true)
	world.landmarks["park_zone"] = {
		"rings": [RINGS_C.x, RINGS_C.y],
		"yellow": [YELLOW_C.x, YELLOW_C.y],
		"green": [GREEN_C.x, GREEN_C.y],
		"tree": [TREE_C.x, TREE_C.y],
		"pavilion": [PAVILION_C.x, PAVILION_C.y],
		"blocks": [
			[RINGS_C.x, RINGS_C.y, 5.6], [YELLOW_C.x, YELLOW_C.y, 7.8], [GREEN_C.x, GREEN_C.y, 8.4],
			[TREE_C.x, TREE_C.y, 4.6], [PAVILION_C.x - 4.5, PAVILION_C.y + 0.5, 6.4], [PAVILION_C.x + 4.5, PAVILION_C.y + 0.5, 6.4],
		],
	}


static func _make_mats(world: WorldBuilder) -> Dictionary:
	return {
		"white": MatLib.flat_material(Color(0.93, 0.93, 0.91), 0.42, 0.25),
		"metal": MatLib.flat_material(Color(0.60, 0.62, 0.64), 0.45, 0.55),
		"ring": MatLib.flat_material(Color(0.09, 0.38, 0.19), 0.46, 0.18),
		"yellow": MatLib.flat_material(Color(0.88, 0.70, 0.12), 0.48, 0.28),
		"green_f": MatLib.flat_material(Color(0.11, 0.46, 0.23), 0.48, 0.28),
		"red": MatLib.flat_material(Color(0.78, 0.10, 0.08), 0.50, 0.10),
		"red_dk": MatLib.flat_material(Color(0.44, 0.09, 0.07), 0.55, 0.20),
		"blue": MatLib.flat_material(Color(0.12, 0.34, 0.62), 0.50, 0.15),
		"sky": MatLib.flat_material(Color(0.22, 0.56, 0.82), 0.50, 0.15),
		"orange": MatLib.flat_material(Color(0.92, 0.48, 0.10), 0.50, 0.10),
		"purple": MatLib.flat_material(Color(0.42, 0.22, 0.56), 0.50, 0.10),
		"lime": MatLib.flat_material(Color(0.46, 0.74, 0.18), 0.50, 0.10),
		"sand": MatLib.flat_material(Color(0.76, 0.68, 0.54), 0.95, 0.0),
		"rubber": MatLib.flat_material(Color(0.27, 0.34, 0.30), 0.90, 0.0),
		"wood": MatLib.flat_material(Color(0.46, 0.33, 0.21), 0.82, 0.0),
		"wood_lt": MatLib.flat_material(Color(0.64, 0.48, 0.30), 0.82, 0.0),
		"trunk": MatLib.flat_material(Color(0.31, 0.23, 0.16), 0.90, 0.0),
		"fir1": MatLib.flat_material(Color(0.07, 0.25, 0.15), 0.90, 0.0),
		"fir2": MatLib.flat_material(Color(0.11, 0.32, 0.19), 0.90, 0.0),
		"snow": MatLib.flat_material(Color(0.93, 0.95, 0.98), 0.85, 0.0),
		"gold": MatLib.flat_material(Color(0.88, 0.68, 0.24), 0.30, 0.80, Color(1.0, 0.78, 0.32), 0.8),
		"glow": MatLib.flat_material(Color(1.0, 0.86, 0.52), 0.40, 0.0, Color(1.0, 0.80, 0.40), 2.8),
		"glow_red": MatLib.flat_material(Color(1.0, 0.38, 0.28), 0.40, 0.0, Color(1.0, 0.26, 0.16), 1.8),
		"steel": world.extra_mats["metal_dark"],
		"paving": world.extra_mats["paving"],
		"paving_red": world.extra_mats["paving_red"],
		"concrete": world.extra_mats["concrete"],
	}


# ==================== КОЛЬЦА-КАЧЕЛИ (фото 4) ====================

static func _build_rings_area(world: WorldBuilder, root: Node3D, mb: MeshBatch, body: StaticBody3D, m: Dictionary) -> void:
	var cx := RINGS_C.x
	var cz := RINGS_C.y
	WorldGround.add_polygon_flat(mb, [[cx - RINGS_W * 0.5, cz - RINGS_D * 0.5], [cx + RINGS_W * 0.5, cz - RINGS_D * 0.5], [cx + RINGS_W * 0.5, cz + RINGS_D * 0.5], [cx - RINGS_W * 0.5, cz + RINGS_D * 0.5]], 0.054, m["paving_red"])
	# белые металлические арки-навесы
	var white: Material = m["white"]
	var arc_r := 3.55
	var arc_h := 4.25
	var arc_z := [-3.0, -1.0, 1.0, 3.0]
	var segs := 14
	for zi in arc_z.size():
		var az := cz + float(arc_z[zi])
		var prev := Vector3(cx - arc_r, 0.0, az)
		for k in range(1, segs + 1):
			var a := PI * float(k) / float(segs)
			var p := Vector3(cx + cos(a) * arc_r, sin(a) * arc_h, az)
			mb.add_beam(prev, p, 0.085, 0.085, white)
			prev = p
		_col(body, Vector3(cx - arc_r, 1.6, az), Vector3(0.22, 3.2, 0.22))
		_col(body, Vector3(cx + arc_r, 1.6, az), Vector3(0.22, 3.2, 0.22))
	# продольные связи арок
	mb.add_beam(Vector3(cx, arc_h, cz - 3.0), Vector3(cx, arc_h, cz + 3.0), 0.06, 0.06, white)
	for sx in [-1.0, 1.0]:
		mb.add_beam(Vector3(cx + float(sx) * 3.42, 1.85, cz - 3.0), Vector3(cx + float(sx) * 3.42, 1.85, cz + 3.0), 0.05, 0.05, white)
	mb.add_beam(Vector3(cx - 2.55, 2.95, cz - 3.0), Vector3(cx - 2.55, 2.95, cz + 3.0), 0.045, 0.045, white)
	mb.add_beam(Vector3(cx + 2.55, 2.95, cz - 3.0), Vector3(cx + 2.55, 2.95, cz + 3.0), 0.045, 0.045, white)
	# зелёные кольца на подвесах (можно сесть)
	var ring_mat: Material = m["ring"]
	var rod_mat: Material = m["white"]
	var ring_idx := 0
	for zi in arc_z.size():
		var az2 := cz + float(arc_z[zi])
		var offs: Array = [-2.2, 0.0, 2.2] if zi % 2 == 0 else [-1.1, 1.1]
		for ox in offs:
			var oxf := float(ox)
			var hang_y := arc_h * sqrt(maxf(0.05, 1.0 - (oxf / arc_r) * (oxf / arc_r))) - 0.06
			var center_y := 1.06
			var hang := hang_y - center_y
			var ring := RingSwing.new()
			ring.name = "RingSwing_%d" % ring_idx
			ring.setup(hang, ring_mat, rod_mat, 0.9 + float(ring_idx) * 0.7, 0.0)
			root.add_child(ring)
			ring.position = Vector3(cx + oxf, hang_y, az2)
			ring_idx += 1
	# лавочки у площадки колец
	WorldLandmarks._add_bench(world, mb, Vector3(cx - 5.2, 0.0, cz + 5.4), 0.0, Color(0.40, 0.27, 0.16))
	WorldLandmarks._add_bench(world, mb, Vector3(cx + 5.2, 0.0, cz + 5.4), 0.0, Color(0.40, 0.27, 0.16))


# ==================== ЖЁЛТАЯ ПЛОЩАДКА (фото 2) ====================

static func _build_yellow_yard(world: WorldBuilder, mb: MeshBatch, body: StaticBody3D, m: Dictionary) -> void:
	var cx := YELLOW_C.x
	var cz := YELLOW_C.y
	WorldGround.add_polygon_flat(mb, [[cx - YELLOW_W * 0.5 + 0.2, cz - YELLOW_D * 0.5 + 0.2], [cx + YELLOW_W * 0.5 - 0.2, cz - YELLOW_D * 0.5 + 0.2], [cx + YELLOW_W * 0.5 - 0.2, cz + YELLOW_D * 0.5 - 0.2], [cx - YELLOW_W * 0.5 + 0.2, cz + YELLOW_D * 0.5 - 0.2]], 0.056, m["sand"])
	_fence_rect(world, mb, body, cx, cz, YELLOW_W, YELLOW_D, 2.15, m["yellow"], m["yellow"], "bars", 3.0)
	# качели
	_swing_set(mb, m, cx - 2.6, cz - 1.2, 0.0, m["yellow"], m["sky"])
	# горка с домиком
	_playhouse(mb, m, cx + 1.9, cz - 2.6, PI, m["yellow"], m["red"], m["sky"])
	# качалка-пружинка
	_spring_rider(mb, m, Vector3(cx - 2.2, 0.0, cz + 2.6), 0.6, m["orange"], m["yellow"])
	# песочница
	_sandbox(mb, m, cx + 2.4, cz + 2.2, 0.0)
	# лавочки снаружи у входа
	WorldLandmarks._add_bench(world, mb, Vector3(cx - 3.4, 0.0, cz + YELLOW_D * 0.5 + 1.0), PI, Color(0.40, 0.27, 0.16))
	WorldLandmarks._add_bench(world, mb, Vector3(cx + 3.4, 0.0, cz + YELLOW_D * 0.5 + 1.0), PI, Color(0.40, 0.27, 0.16))


# ==================== ЗЕЛЁНАЯ ПЛОЩАДКА (фото 6 и 8 вместе) ====================

static func _build_green_yard(world: WorldBuilder, mb: MeshBatch, body: StaticBody3D, m: Dictionary) -> void:
	var cx := GREEN_C.x
	var cz := GREEN_C.y
	WorldGround.add_polygon_flat(mb, [[cx - GREEN_W * 0.5 + 0.2, cz - GREEN_D * 0.5 + 0.2], [cx + GREEN_W * 0.5 - 0.2, cz - GREEN_D * 0.5 + 0.2], [cx + GREEN_W * 0.5 - 0.2, cz + GREEN_D * 0.5 - 0.2], [cx - GREEN_W * 0.5 + 0.2, cz + GREEN_D * 0.5 - 0.2]], 0.056, m["rubber"])
	_fence_rect(world, mb, body, cx, cz, GREEN_W, GREEN_D, 1.05, m["green_f"], m["green_f"], "low", 2.8)
	# башня с горкой (фото 8)
	_slide_tower(mb, m, cx + 2.2, cz - 2.4, 0.15)
	# дерево с горкой (фото 8)
	_tree_slide(mb, m, cx - 2.4, cz - 2.6, -0.25)
	# качели (фото 6)
	_swing_set(mb, m, cx - 3.2, cz + 2.6, PI * 0.5, m["green_f"], m["red"])
	# качалки-пружинки
	_spring_rider(mb, m, Vector3(cx + 1.2, 0.0, cz + 0.4), 0.4, m["sky"], m["white"])
	_spring_rider(mb, m, Vector3(cx + 4.6, 0.0, cz + 1.8), -0.5, m["red"], m["yellow"])
	_spring_rider(mb, m, Vector3(cx + 3.9, 0.0, cz + 3.9), 1.4, m["lime"], m["orange"])
	# песочница и домик-беседка
	_sandbox(mb, m, cx - 0.4, cz + 3.9, 0.2)
	# лавочки и урна снаружи у входа (фото 6)
	WorldLandmarks._add_bench(world, mb, Vector3(cx - 3.6, 0.0, cz + GREEN_D * 0.5 + 1.2), PI, Color(0.42, 0.29, 0.18))
	WorldLandmarks._add_bench(world, mb, Vector3(cx + 3.6, 0.0, cz + GREEN_D * 0.5 + 1.2), PI, Color(0.42, 0.29, 0.18))
	_add_bin(mb, m, Vector3(cx + 0.6, 0.0, cz + GREEN_D * 0.5 + 1.15))

# ==================== ЁЛКА НА ПЛОЩАДИ (фото 7) ====================

static func _build_new_year_tree(world: WorldBuilder, root: Node3D, mb: MeshBatch, body: StaticBody3D, m: Dictionary) -> void:
	var cx := TREE_C.x
	var cz := TREE_C.y
	# снежная подушка и основание
	mb.add_prism(Vector2(cx, cz), Vector2(4.7, 4.7), 0.03, 0.11, 20, m["snow"], 0.95, 0.0, true, true)
	mb.add_prism(Vector2(cx, cz), Vector2(2.9, 2.9), 0.10, 0.42, 16, m["snow"], 0.9, 0.0, true, true)
	# ствол и ярусы ели
	mb.add_prism(Vector2(cx, cz), Vector2(0.34, 0.34), 0.1, 1.5, 10, m["trunk"], 0.85, 0.0, true, false)
	var tiers := [[1.15, 2.9, 3.2, 0.0], [2.35, 2.55, 2.95, PI / 7.0], [3.55, 2.2, 2.65, 0.0], [4.7, 1.85, 2.3, PI / 7.0], [5.8, 1.5, 2.0, 0.0], [6.8, 1.15, 1.7, PI / 7.0], [7.7, 0.8, 1.45, 0.0], [8.5, 0.45, 1.1, PI / 7.0]]
	for i in tiers.size():
		var tr: Array = tiers[i]
		mb.add_prism(Vector2(cx, cz), Vector2(float(tr[1]), float(tr[1])), float(tr[0]), float(tr[0]) + float(tr[2]), 12, m["fir1"] if i % 2 == 0 else m["fir2"], 0.16, float(tr[3]), true, true)
	# верхушка и восьмиконечная звезда
	mb.add_prism(Vector2(cx, cz), Vector2(0.16, 0.16), 9.55, 10.05, 8, m["gold"], 0.4, 0.0, true, true)
	var star_y := 10.35
	for k in 4:
		var sa := float(k) * PI / 4.0
		var sd := Vector3(cos(sa), sin(sa), 0.0)
		var sc := Vector3(cx, star_y, cz)
		mb.add_beam(sc - sd * (0.48 if k % 2 == 0 else 0.32), sc + sd * (0.48 if k % 2 == 0 else 0.32), 0.07, 0.05, m["gold"])
	mb.add_sphere_low(Vector3(cx, star_y, cz), Vector3(0.14, 0.14, 0.10), 5, 10, m["glow"])
	# спиральная гирлянда из тёплых огоньков
	var n := 120
	for i in n:
		var t := float(i) / float(n - 1)
		var yy := lerpf(1.2, 9.0, t)
		var rad := lerpf(2.72, 0.52, pow(t, 0.85))
		var ang := t * 6.5 * TAU
		var p := Vector3(cx + cos(ang) * rad, yy, cz + sin(ang) * rad)
		mb.add_sphere_low(p, Vector3(0.075, 0.075, 0.075), 4, 6, m["glow"] if i % 5 != 0 else m["glow_red"])
	# шары-украшения
	for i in 46:
		var t2 := (float(i) + 0.5) / 46.0
		var yy2 := lerpf(1.0, 8.7, t2)
		var rad2 := lerpf(2.85, 0.55, pow(t2, 0.85)) + 0.08
		var ang2 := float(i) * 2.399 + t2 * 9.0
		var p2 := Vector3(cx + cos(ang2) * rad2, yy2, cz + sin(ang2) * rad2)
		var bmat: Material = m["red"] if i % 3 == 0 else (m["gold"] if i % 3 == 1 else m["sky"])
		mb.add_sphere_low(p2, Vector3(0.14, 0.14, 0.14), 5, 8, bmat)
	# гирлянды от верхушки к четырём столбам (как на фото 7)
	for k in 4:
		var a2 := PI * 0.25 + float(k) * PI * 0.5
		var px := cx + cos(a2) * 8.2
		var pz := cz + sin(a2) * 8.2
		mb.add_box(Vector3(px, 2.4, pz), Vector3(0.11, 4.8, 0.11), m["steel"])
		_col(body, Vector3(px, 2.4, pz), Vector3(0.2, 4.8, 0.2))
		var p_top := Vector3(px, 4.75, pz)
		var p_tree := Vector3(cx + cos(a2) * 0.3, 8.7, cz + sin(a2) * 0.3)
		var prev := p_top
		for j in range(1, 13):
			var t3 := float(j) / 12.0
			var lp := p_top.lerp(p_tree, t3)
			lp.y -= sin(t3 * PI) * 1.15
			mb.add_beam(prev, lp, 0.02, 0.02, m["steel"])
			mb.add_sphere_low(lp + Vector3(0.0, -0.06, 0.0), Vector3(0.065, 0.065, 0.065), 4, 6, m["glow"])
			prev = lp
	# красные щиты со снежинками вокруг ёлки
	var rr := 3.55
	for k in 8:
		var a0 := TAU * float(k) / 8.0
		var a1 := a0 + TAU / 8.0
		var p0 := Vector3(cx + cos(a0) * rr, 0.0, cz + sin(a0) * rr)
		var p1 := Vector3(cx + cos(a1) * rr, 0.0, cz + sin(a1) * rr)
		var mid := (p0 + p1) * 0.5
		var dir := p1 - p0
		var len := dir.length()
		var yawp := atan2(-dir.z, dir.x)
		var bp := Basis(Vector3.UP, yawp)
		mb.add_box_basis(mid + bp * Vector3(0.0, 0.62, 0.0), Vector3(len - 0.16, 1.04, 0.07), bp, m["red"])
		mb.add_box_basis(mid + bp * Vector3(0.0, 1.20, 0.0), Vector3(len - 0.06, 0.09, 0.10), bp, m["white"])
		for s in 3:
			var sa2 := float(s) * PI / 3.0
			var sd2 := bp * Vector3(cos(sa2), sin(sa2), 0.0)
			mb.add_beam(mid + bp * Vector3(0.0, 0.66, 0.045) - sd2 * 0.26, mid + bp * Vector3(0.0, 0.66, 0.045) + sd2 * 0.26, 0.035, 0.035, m["white"])
		mb.add_sphere_low(mid + bp * Vector3(0.0, 0.66, 0.05), Vector3(0.075, 0.075, 0.03), 4, 8, m["white"])
	# подарки и коробки
	var gifts := [[2.6, 0.9, 0.66, 0.55, 0.55, 0.2, 0.0], [2.3, -1.2, 0.62, 0.5, 0.7, 0.6, 1.0], [-0.6, 2.75, 0.8, 0.6, 0.55, 0.1, 2.0], [-2.4, 1.9, 0.55, 0.48, 0.5, 0.7, 1.0], [-2.55, -0.9, 0.75, 0.6, 0.6, 0.3, 0.0], [0.9, -2.6, 0.6, 0.52, 0.62, 0.9, 2.0]]
	for g in gifts:
		var gx := cx + float(g[0])
		var gz := cz + float(g[1])
		var gs := Vector3(float(g[2]), float(g[3]), float(g[4]))
		var gb := Basis(Vector3.UP, float(g[5]))
		var gc := Vector3(gx, 0.12 + gs.y * 0.5, gz)
		var gi := int(g[6])
		var gmat: Material = m["red"] if gi == 0 else (m["gold"] if gi == 1 else m["sky"])
		mb.add_box_basis(gc, gs, gb, gmat)
		mb.add_box_basis(gc, Vector3(gs.x + 0.03, gs.y + 0.03, 0.10), gb, m["white"])
		mb.add_box_basis(gc, Vector3(0.10, gs.y + 0.03, gs.z + 0.03), gb, m["white"])
		_col(body, gc, gs)
	# тёплый свет у ёлки
	var lamp := OmniLight3D.new()
	lamp.name = "NewYearTreeLight"
	lamp.light_color = Color(1.0, 0.78, 0.46)
	lamp.light_energy = 2.0
	lamp.omni_range = 15.0
	lamp.position = Vector3(cx, 4.2, cz)
	root.add_child(lamp)
	_col_box(body, Vector3(cx, 1.6, cz), Vector3(1.4, 3.2, 1.4))
	_col_box(body, Vector3(cx, 0.4, cz), Vector3(2.6, 0.8, 2.6))


# ==================== КРЫТАЯ ЭСТРАДА (фото 1) ====================

static func _build_pavilion(world: WorldBuilder, mb: MeshBatch, body: StaticBody3D, m: Dictionary) -> void:
	var cx := PAVILION_C.x
	var cz := PAVILION_C.y
	var hw := PAVILION_W * 0.5
	var hd := PAVILION_D * 0.5
	var deck_top := 0.52
	# основание и деревянный настил
	mb.add_box(Vector3(cx, 0.14, cz), Vector3(PAVILION_W + 0.3, 0.28, PAVILION_D + 0.3), m["concrete"])
	mb.add_box(Vector3(cx, deck_top * 0.5, cz), Vector3(PAVILION_W, deck_top, PAVILION_D), m["wood"])
	for k in 9:
		mb.add_box(Vector3(cx - hw + 1.0 + float(k) * 1.75, deck_top + 0.007, cz), Vector3(0.03, 0.012, PAVILION_D - 0.1), m["wood_lt"])
	_col_box(body, Vector3(cx, deck_top * 0.5, cz), Vector3(PAVILION_W, deck_top, PAVILION_D))
	# ступени с северной стороны (вход)
	for k in 2:
		var sy := 0.16 + float(k) * 0.17
		var sz := cz - hd - 0.55 + float(k) * 0.55
		mb.add_box(Vector3(cx, sy * 0.5, sz), Vector3(3.4, sy, 0.58), m["wood_lt"] if k == 1 else m["wood"])
		_col_box(body, Vector3(cx, sy * 0.5, sz), Vector3(3.4, sy, 0.56))
	# колонны
	var col_top := 4.55
	var col_x := [-hw + 0.4, -hw * 0.33, hw * 0.33, hw - 0.4]
	for cxi in col_x:
		for sz in [-hd + 0.35, hd - 0.35]:
			var px := cx + float(cxi)
			var pz := cz + float(sz)
			mb.add_box(Vector3(px, (deck_top + col_top) * 0.5, pz), Vector3(0.16, col_top - deck_top, 0.16), m["metal"])
			_col_box(body, Vector3(px, 1.6, pz), Vector3(0.24, 3.2, 0.24))
	# прогоны и фермы под крышей
	for sz in [-hd + 0.35, hd - 0.35]:
		mb.add_beam(Vector3(cx - hw - 0.2, col_top + 0.05, cz + float(sz)), Vector3(cx + hw + 0.2, col_top + 0.05, cz + float(sz)), 0.14, 0.16, m["metal"])
	mb.add_beam(Vector3(cx, col_top + 0.12, cz - hd + 0.35), Vector3(cx, col_top + 0.12, cz + hd - 0.35), 0.12, 0.14, m["metal"])
	for tx in col_x:
		var xx := cx + float(tx)
		var za := cz - hd + 0.35
		var zb := cz + hd - 0.35
		var ridge := Vector3(xx, 6.22, cz)
		mb.add_beam(Vector3(xx, col_top + 0.05, za), Vector3(xx, col_top + 0.05, zb), 0.10, 0.10, m["metal"])
		mb.add_beam(Vector3(xx, col_top + 0.05, za), ridge, 0.09, 0.10, m["metal"])
		mb.add_beam(Vector3(xx, col_top + 0.05, zb), ridge, 0.09, 0.10, m["metal"])
		mb.add_beam(Vector3(xx, col_top + 0.05, za), Vector3(xx, 5.2, cz - hd * 0.35), 0.06, 0.07, m["metal"])
		mb.add_beam(Vector3(xx, col_top + 0.05, zb), Vector3(xx, 5.2, cz + hd * 0.35), 0.06, 0.07, m["metal"])
	# белая двускатная крыша с фронтонами
	var eave_y := 5.10
	var ridge_y := 6.42
	var run := hd + 0.75
	var slope_len := sqrt(run * run + (ridge_y - eave_y) * (ridge_y - eave_y))
	var slope_ang := atan2(ridge_y - eave_y, run)
	for sz in [-1.0, 1.0]:
		var sgn := float(sz)
		var rb := Basis(Vector3.RIGHT, sgn * slope_ang)
		var mid_y := (ridge_y + eave_y) * 0.5 + 0.06
		var mid_z := cz + sgn * run * 0.5
		mb.add_box_basis(Vector3(cx, mid_y, mid_z), Vector3(PAVILION_W + 1.7, 0.10, slope_len), rb, m["white"])
		mb.add_box(Vector3(cx, eave_y - 0.02, cz + sgn * run), Vector3(PAVILION_W + 1.74, 0.16, 0.10), m["white"])
		for sx in [-1.0, 1.0]:
			var gx := cx + float(sx) * (hw + 0.85)
			var a := Vector3(gx, eave_y, cz - run)
			var b := Vector3(gx, eave_y, cz + run)
			var c2 := Vector3(gx, ridge_y + 0.02, cz)
			var nrm := Vector3(float(sx), 0.0, 0.0)
			mb.add_triangle(a, c2, b, m["white"], nrm)
			mb.add_triangle(a, b, c2, m["white"], -nrm)
	mb.add_box(Vector3(cx, ridge_y + 0.10, cz), Vector3(PAVILION_W + 1.8, 0.10, 0.24), m["white"])
	# ограждение по краям настила (тёмно-бордовое, с Х-перевязью, как на фото 1)
	var rail_mat: Material = m["red_dk"]
	var rh := 0.98
	_rail_run(mb, body, Vector3(cx - hw + 0.1, deck_top, cz + hd - 0.1), Vector3(cx + hw - 0.1, deck_top, cz + hd - 0.1), rh, rail_mat, m["steel"])
	_rail_run(mb, body, Vector3(cx - hw + 0.1, deck_top, cz - hd + 0.1), Vector3(cx - hw + 0.1, deck_top, cz + hd - 0.1), rh, rail_mat, m["steel"])
	_rail_run(mb, body, Vector3(cx + hw - 0.1, deck_top, cz - hd + 0.1), Vector3(cx + hw - 0.1, deck_top, cz + hd - 0.1), rh, rail_mat, m["steel"])
	_rail_run(mb, body, Vector3(cx - hw + 0.1, deck_top, cz - hd + 0.1), Vector3(cx - 1.7, deck_top, cz - hd + 0.1), rh, rail_mat, m["steel"])
	_rail_run(mb, body, Vector3(cx + 1.7, deck_top, cz - hd + 0.1), Vector3(cx + hw - 0.1, deck_top, cz - hd + 0.1), rh, rail_mat, m["steel"])


# ==================== ОБОРУДОВАНИЕ ПЛОЩАДОК ====================

static func _swing_set(mb: MeshBatch, m: Dictionary, cx: float, cz: float, yaw: float, frame_mat: Material, seat_mat: Material) -> void:
	var bas := Basis(Vector3.UP, yaw)
	var c := Vector3(cx, 0.0, cz)
	var top_y := 2.25
	for sx in [-1.5, 1.5]:
		var sxf := float(sx)
		mb.add_beam(c + bas * Vector3(sxf, 0.0, -0.62), c + bas * Vector3(sxf, top_y, 0.0), 0.075, 0.075, frame_mat)
		mb.add_beam(c + bas * Vector3(sxf, 0.0, 0.62), c + bas * Vector3(sxf, top_y, 0.0), 0.075, 0.075, frame_mat)
		mb.add_beam(c + bas * Vector3(sxf, 0.62, -0.30), c + bas * Vector3(sxf, 0.62, 0.30), 0.05, 0.05, frame_mat)
	mb.add_beam(c + bas * Vector3(-1.62, top_y, 0.0), c + bas * Vector3(1.62, top_y, 0.0), 0.09, 0.09, frame_mat)
	for sx in [-0.72, 0.72]:
		var sxf2 := float(sx)
		for dx in [-0.21, 0.21]:
			mb.add_beam(c + bas * Vector3(sxf2 + float(dx), top_y - 0.03, 0.0), c + bas * Vector3(sxf2 + float(dx), 0.62, 0.0), 0.028, 0.028, m["metal"])
		mb.add_box_basis(c + bas * Vector3(sxf2, 0.58, 0.0), Vector3(0.48, 0.05, 0.20), bas, seat_mat)
		mb.add_box_basis(c + bas * Vector3(sxf2, 0.86, -0.09), Vector3(0.48, 0.05, 0.03), bas, seat_mat)


static func _playhouse(mb: MeshBatch, m: Dictionary, cx: float, cz: float, yaw: float, wall_mat: Material, roof_mat: Material, accent_mat: Material) -> void:
	var bas := Basis(Vector3.UP, yaw)
	var c := Vector3(cx, 0.0, cz)
	for sx in [-0.85, 0.85]:
		for sz in [-0.85, 0.85]:
			mb.add_box_basis(c + bas * Vector3(float(sx), 1.05, float(sz)), Vector3(0.10, 2.1, 0.10), bas, wall_mat)
	mb.add_box_basis(c + bas * Vector3(0.0, 1.1, -0.82), Vector3(1.7, 1.9, 0.06), bas, accent_mat)
	for sx in [-0.82, 0.82]:
		mb.add_box_basis(c + bas * Vector3(float(sx), 1.1, 0.0), Vector3(0.06, 1.9, 1.7), bas, wall_mat)
	# двускатная крыша
	for sz in [-1.0, 1.0]:
		var sgn := float(sz)
		var rb := bas * Basis(Vector3.RIGHT, sgn * 0.72)
		mb.add_box_basis(c + bas * Vector3(0.0, 2.64, sgn * 0.49), Vector3(2.05, 0.07, 1.32), rb, roof_mat)
	# горка из домика (local +z)
	mb.add_beam(c + bas * Vector3(0.0, 0.62, 0.86), c + bas * Vector3(0.0, 0.24, 2.9), 0.52, 0.05, accent_mat)
	for sx in [-0.28, 0.28]:
		mb.add_beam(c + bas * Vector3(float(sx), 0.74, 0.86), c + bas * Vector3(float(sx), 0.36, 2.9), 0.05, 0.16, wall_mat)
	# лесенка сзади (local −z)
	for sx in [-0.22, 0.22]:
		mb.add_box_basis(c + bas * Vector3(float(sx), 0.55, -1.05), Vector3(0.06, 1.1, 0.06), bas, accent_mat)
	for k in 3:
		mb.add_box_basis(c + bas * Vector3(0.0, 0.26 + float(k) * 0.32, -1.05), Vector3(0.44, 0.05, 0.16), bas, wall_mat)


static func _spring_rider(mb: MeshBatch, m: Dictionary, pos: Vector3, yaw: float, body_col: Material, accent: Material) -> void:
	var bas := Basis(Vector3.UP, yaw)
	var c := pos
	mb.add_prism(Vector2(c.x, c.z), Vector2(0.11, 0.11), 0.0, 0.30, 8, m["metal"], 0.8, 0.0, true, true)
	for k in 2:
		mb.add_box_basis(c + bas * Vector3(0.0, 0.34 + float(k) * 0.10, 0.0), Vector3(0.26, 0.035, 0.26), bas * Basis(Vector3.UP, 0.5), m["steel"])
	mb.add_sphere_low(c + bas * Vector3(0.0, 0.66, 0.0), Vector3(0.26, 0.22, 0.44), 6, 12, body_col)
	mb.add_sphere_low(c + bas * Vector3(0.0, 0.86, -0.36), Vector3(0.17, 0.19, 0.20), 6, 10, body_col)
	mb.add_box_basis(c + bas * Vector3(0.0, 0.62, 0.02), Vector3(0.24, 0.05, 0.36), bas, accent)
	mb.add_box_basis(c + bas * Vector3(0.0, 1.00, -0.34), Vector3(0.56, 0.045, 0.045), bas, m["metal"])
	for sx in [-0.24, 0.24]:
		mb.add_box_basis(c + bas * Vector3(float(sx), 1.00, -0.34), Vector3(0.06, 0.07, 0.07), bas, accent)


static func _sandbox(mb: MeshBatch, m: Dictionary, cx: float, cz: float, yaw: float) -> void:
	var bas := Basis(Vector3.UP, yaw)
	var c := Vector3(cx, 0.0, cz)
	mb.add_box_basis(c + Vector3(0.0, 0.07, 0.0), Vector3(1.85, 0.14, 1.85), Basis.IDENTITY, m["sand"])
	var cols := [m["lime"], m["orange"], m["sky"], m["yellow"]]
	for k in 4:
		var mat: Material = cols[k]
		if k < 2:
			var sgn := -1.0 if k == 0 else 1.0
			mb.add_box_basis(c + bas * Vector3(0.0, 0.14, sgn * 0.95), Vector3(1.96, 0.16, 0.12), bas, mat)
		else:
			var sgn2 := -1.0 if k == 2 else 1.0
			mb.add_box_basis(c + bas * Vector3(sgn2 * 0.95, 0.14, 0.0), Vector3(0.12, 0.16, 1.96), bas, mat)


static func _slide_tower(mb: MeshBatch, m: Dictionary, cx: float, cz: float, yaw: float) -> void:
	var bas := Basis(Vector3.UP, yaw)
	var c := Vector3(cx, 0.0, cz)
	var ph := 1.45
	for sx in [-0.68, 0.68]:
		for sz in [-0.68, 0.68]:
			mb.add_box_basis(c + bas * Vector3(float(sx), 1.3, float(sz)), Vector3(0.10, 2.6, 0.10), bas, m["purple"])
	mb.add_box_basis(c + bas * Vector3(0.0, ph, 0.0), Vector3(1.48, 0.09, 1.48), bas, m["wood_lt"])
	# перила платформы (кроме проёма горки и лесенки)
	mb.add_box_basis(c + bas * Vector3(0.0, ph + 0.80, -0.68), Vector3(1.36, 0.055, 0.055), bas, m["purple"])
	mb.add_box_basis(c + bas * Vector3(0.0, ph + 0.42, -0.68), Vector3(1.36, 0.05, 0.05), bas, m["purple"])
	for sx in [-0.66, 0.66]:
		mb.add_box_basis(c + bas * Vector3(float(sx), ph + 0.45, -0.68), Vector3(0.06, 0.75, 0.06), bas, m["purple"])
	for sx in [-0.67, 0.67]:
		mb.add_box_basis(c + bas * Vector3(float(sx), ph + 0.80, 0.02), Vector3(0.055, 0.055, 1.30), bas, m["purple"])
		for sz in [-0.64, 0.05, 0.64]:
			mb.add_box_basis(c + bas * Vector3(float(sx), ph + 0.45, float(sz)), Vector3(0.05, 0.72, 0.05), bas, m["purple"])
	# зелёная крыша-шатёр
	mb.add_prism(Vector2(c.x, c.z), Vector2(1.18, 1.18), 2.55, 3.35, 4, m["green_f"], 0.10, PI * 0.25 + yaw, true, true)
	# синяя горка (local +z)
	mb.add_beam(c + bas * Vector3(0.0, ph - 0.03, 0.72), c + bas * Vector3(0.0, 0.27, 3.25), 0.58, 0.055, m["sky"])
	for sx in [-0.30, 0.30]:
		mb.add_beam(c + bas * Vector3(float(sx), ph + 0.12, 0.72), c + bas * Vector3(float(sx), 0.42, 3.25), 0.055, 0.20, m["lime"])
	# жёлтая лесенка (local −z)
	for sx in [-0.26, 0.26]:
		mb.add_beam(c + bas * Vector3(float(sx), 0.05, -1.25), c + bas * Vector3(float(sx), ph + 0.05, -0.72), 0.06, 0.06, m["yellow"])
	for k in 5:
		var t := (float(k) + 0.6) / 5.6
		mb.add_box_basis(c + bas * Vector3(0.0, lerpf(0.15, ph - 0.02, t), lerpf(-1.21, -0.74, t)), Vector3(0.46, 0.045, 0.15), bas, m["yellow"])


static func _tree_slide(mb: MeshBatch, m: Dictionary, cx: float, cz: float, yaw: float) -> void:
	var bas := Basis(Vector3.UP, yaw)
	var c := Vector3(cx, 0.0, cz)
	mb.add_prism(Vector2(cx, cz), Vector2(0.44, 0.44), 0.0, 1.9, 8, m["trunk"], 0.78, 0.0, true, false)
	mb.add_box_basis(c + bas * Vector3(0.0, 0.72, 0.40), Vector3(0.46, 0.8, 0.06), bas, m["steel"])
	mb.add_sphere_low(c + bas * Vector3(0.0, 2.65, 0.0), Vector3(1.35, 1.15, 1.35), 7, 14, m["green_f"])
	mb.add_sphere_low(c + bas * Vector3(0.75, 2.30, 0.35), Vector3(0.72, 0.66, 0.72), 6, 10, m["lime"])
	mb.add_sphere_low(c + bas * Vector3(-0.72, 2.36, 0.25), Vector3(0.70, 0.62, 0.70), 6, 10, m["lime"])
	var cols := [m["red"], m["yellow"], m["sky"], m["white"], m["orange"]]
	var balls := [Vector3(-0.62, 2.52, 1.05), Vector3(-0.2, 2.98, 1.12), Vector3(0.32, 2.66, 1.15), Vector3(0.78, 2.98, 0.86), Vector3(-0.95, 2.98, 0.62), Vector3(0.0, 2.22, 1.22), Vector3(1.1, 2.44, 0.45)]
	for i in balls.size():
		var bp: Vector3 = balls[i]
		mb.add_sphere_low(c + bas * bp, Vector3(0.135, 0.135, 0.135), 5, 8, cols[i % cols.size()])
	# красная горка из кроны (local +z)
	mb.add_beam(c + bas * Vector3(0.0, 1.75, 1.05), c + bas * Vector3(0.0, 0.30, 3.25), 0.52, 0.055, m["red"])
	for sx in [-0.29, 0.29]:
		mb.add_beam(c + bas * Vector3(float(sx), 1.88, 1.05), c + bas * Vector3(float(sx), 0.43, 3.25), 0.055, 0.19, m["lime"])


# ==================== ЗАБОРЫ, ОГРАЖДЕНИЯ, КОЛЛИЗИИ ====================

static func _fence_rect(world: WorldBuilder, mb: MeshBatch, body: StaticBody3D, cx: float, cz: float, w: float, d: float, h: float, mat: Material, post_mat: Material, style: String, gate_w: float) -> void:
	var x0 := cx - w * 0.5
	var x1 := cx + w * 0.5
	var z0 := cz - d * 0.5
	var z1 := cz + d * 0.5
	_fence_run(mb, body, x0, z0, x1, z0, h, mat, style)
	_fence_run(mb, body, x1, z0, x1, z1, h, mat, style)
	_fence_run(mb, body, x0, z1, x0, z0, h, mat, style)
	_fence_run(mb, body, x0, z1, cx - gate_w * 0.5 - 0.08, z1, h, mat, style)
	_fence_run(mb, body, cx + gate_w * 0.5 + 0.08, z1, x1, z1, h, mat, style)
	var gh := h + 0.25
	for sx in [-1.0, 1.0]:
		var sxf := float(sx)
		var gx := cx + sxf * (gate_w * 0.5 + 0.08)
		mb.add_box(Vector3(gx, gh * 0.5, z1), Vector3(0.11, gh, 0.11), post_mat)
		mb.add_sphere_low(Vector3(gx, gh + 0.07, z1), Vector3(0.08, 0.08, 0.08), 5, 8, post_mat)
		_col(body, Vector3(gx, gh * 0.5, z1), Vector3(0.16, gh, 0.16))
		# створка ворот, распахнутая внутрь
		var leaf_w := gate_w * 0.5 - 0.05
		var lb := Basis(Vector3.UP, sxf * 0.85)
		var hinge := Vector3(gx, 0.0, z1)
		var lc := hinge + lb * Vector3(sxf * leaf_w * 0.5, 0.0, 0.0)
		mb.add_box_basis(lc + lb * Vector3(0.0, h - 0.06, 0.0), Vector3(leaf_w, 0.055, 0.05), lb, mat)
		mb.add_box_basis(lc + lb * Vector3(0.0, 0.26, 0.0), Vector3(leaf_w, 0.05, 0.05), lb, mat)
		for ex in [0.0, 1.0]:
			var lx := lerpf(-leaf_w * 0.5 + 0.04, leaf_w * 0.5 - 0.04, ex) * sxf
			mb.add_box_basis(lc + lb * Vector3(lx, h * 0.5, 0.0), Vector3(0.06, h, 0.06), lb, mat)
		var nlb := maxi(2, int(leaf_w / 0.28))
		for k in nlb:
			var lx2 := lerpf(-leaf_w * 0.5 + 0.12, leaf_w * 0.5 - 0.12, float(k) / float(nlb - 1)) * sxf
			mb.add_box_basis(lc + lb * Vector3(lx2, h * 0.5 + 0.06, 0.0), Vector3(0.026, h - 0.48, 0.026), lb, mat)


static func _fence_run(mb: MeshBatch, body: StaticBody3D, ax: float, az: float, bx: float, bz: float, h: float, mat: Material, style: String) -> void:
	var a := Vector2(ax, az)
	var b2 := Vector2(bx, bz)
	var L := a.distance_to(b2)
	if L < 0.3:
		return
	var dirx := (b2.x - a.x) / L
	var dirz := (b2.y - a.y) / L
	var yaw := atan2(-dirz, dirx)
	var bas := Basis(Vector3.UP, yaw)
	var c := Vector3((ax + bx) * 0.5, 0.0, (az + bz) * 0.5)
	var panels := maxi(1, int(round(L / 2.2)))
	var pw := L / float(panels)
	_col_box(body, c + Vector3(0.0, h * 0.5, 0.0), Vector3(L, h, 0.14), yaw)
	for i in panels + 1:
		var s := -L * 0.5 + float(i) * pw
		var is_end := i == 0 or i == panels
		var post_h := h + (0.25 if style == "bars" and is_end else 0.06)
		mb.add_box_basis(c + bas * Vector3(s, post_h * 0.5, 0.0), Vector3(0.085, post_h, 0.085), bas, mat)
		if style == "bars" and is_end:
			mb.add_sphere_low(c + bas * Vector3(s, post_h + 0.07, 0.0), Vector3(0.075, 0.075, 0.075), 5, 8, mat)
	for p in panels:
		var s0 := -L * 0.5 + float(p) * pw
		var s1 := s0 + pw
		var mid := (s0 + s1) * 0.5
		if style == "bars":
			mb.add_box_basis(c + bas * Vector3(mid, h - 0.04, 0.0), Vector3(pw, 0.055, 0.045), bas, mat)
			mb.add_box_basis(c + bas * Vector3(mid, h * 0.62, 0.0), Vector3(pw, 0.045, 0.04), bas, mat)
			mb.add_box_basis(c + bas * Vector3(mid, 0.24, 0.0), Vector3(pw, 0.05, 0.045), bas, mat)
			var nb := maxi(3, int(floor((pw - 0.16) / 0.21)))
			for k in nb:
				var sx := s0 + 0.12 + (float(k) + 0.5) * ((pw - 0.24) / float(nb))
				mb.add_box_basis(c + bas * Vector3(sx, (h - 0.05 + 0.26) * 0.5, 0.0), Vector3(0.028, h - 0.31, 0.028), bas, mat)
			if p % 2 == 0:
				mb.add_beam(c + bas * Vector3(s0 + 0.12, h - 0.08, 0.01), c + bas * Vector3(s1 - 0.12, h * 0.62, 0.01), 0.03, 0.03, mat)
				mb.add_beam(c + bas * Vector3(s0 + 0.12, h * 0.62, 0.01), c + bas * Vector3(s1 - 0.12, h - 0.08, 0.01), 0.03, 0.03, mat)
		else:
			mb.add_box_basis(c + bas * Vector3(mid, h - 0.03, 0.0), Vector3(pw, 0.055, 0.05), bas, mat)
			mb.add_box_basis(c + bas * Vector3(mid, 0.20, 0.0), Vector3(pw, 0.045, 0.045), bas, mat)
			var bars := maxi(3, int(floor(pw / 0.34)))
			for k in bars + 1:
				var sx2 := s0 + float(k) * (pw / float(bars))
				mb.add_box_basis(c + bas * Vector3(sx2, (0.20 + h - 0.04) * 0.5, 0.0), Vector3(0.03, h - 0.26, 0.03), bas, mat)
			var ar := minf(0.46, pw * 0.24)
			var prev := Vector3.ZERO
			for k in 7:
				var a2 := PI * float(k) / 6.0
				var pt := c + bas * Vector3(mid + cos(a2) * ar, 0.20 + sin(a2) * ar, 0.0)
				if k > 0:
					mb.add_beam(prev, pt, 0.03, 0.03, mat)
				prev = pt


static func _rail_run(mb: MeshBatch, body: StaticBody3D, a: Vector3, b: Vector3, rh: float, mat: Material, post_mat: Material) -> void:
	var dx := b.x - a.x
	var dz := b.z - a.z
	var L := sqrt(dx * dx + dz * dz)
	if L < 0.4:
		return
	var dirx := dx / L
	var dirz := dz / L
	var yaw := atan2(-dirz, dirx)
	var bas := Basis(Vector3.UP, yaw)
	var c := Vector3((a.x + b.x) * 0.5, a.y, (a.z + b.z) * 0.5)
	_col_box(body, c + Vector3(0.0, rh * 0.5, 0.0), Vector3(L, rh, 0.12), yaw)
	var panels := maxi(1, int(round(L / 2.3)))
	var pw := L / float(panels)
	for i in panels + 1:
		var s := -L * 0.5 + float(i) * pw
		mb.add_box_basis(c + bas * Vector3(s, rh * 0.5 + 0.02, 0.0), Vector3(0.075, rh + 0.10, 0.075), bas, post_mat)
		if i == 0 or i == panels:
			mb.add_sphere_low(c + bas * Vector3(s, rh + 0.12, 0.0), Vector3(0.065, 0.065, 0.065), 5, 8, post_mat)
	for p in panels:
		var s0 := -L * 0.5 + float(p) * pw
		var s1 := s0 + pw
		var mid := (s0 + s1) * 0.5
		mb.add_box_basis(c + bas * Vector3(mid, rh, 0.0), Vector3(pw, 0.06, 0.06), bas, mat)
		mb.add_box_basis(c + bas * Vector3(mid, 0.10, 0.0), Vector3(pw, 0.05, 0.05), bas, mat)
		mb.add_beam(c + bas * Vector3(s0 + 0.06, 0.10, 0.0), c + bas * Vector3(s1 - 0.06, rh - 0.03, 0.0), 0.045, 0.035, mat)
		mb.add_beam(c + bas * Vector3(s0 + 0.06, rh - 0.03, 0.0), c + bas * Vector3(s1 - 0.06, 0.10, 0.0), 0.045, 0.035, mat)
		for k in 3:
			var sx := lerpf(s0 + 0.25, s1 - 0.25, (float(k) + 0.5) / 3.0)
			mb.add_box_basis(c + bas * Vector3(sx, rh * 0.5, 0.0), Vector3(0.028, rh - 0.12, 0.028), bas, mat)


static func _add_bin(mb: MeshBatch, m: Dictionary, pos: Vector3) -> void:
	mb.add_prism(Vector2(pos.x, pos.z), Vector2(0.23, 0.23), 0.0, 0.76, 8, m["steel"], 1.05, 0.0, true, false)
	mb.add_prism(Vector2(pos.x, pos.z), Vector2(0.27, 0.27), 0.76, 0.84, 8, m["metal"], 0.95, 0.0, true, true)


static func _col(body: StaticBody3D, center: Vector3, size: Vector3) -> void:
	_col_box(body, center, size, 0.0)


static func _col_box(body: StaticBody3D, center: Vector3, size: Vector3, yaw: float = 0.0) -> void:
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	cs.position = center
	if yaw != 0.0:
		cs.rotation.y = yaw
	body.add_child(cs)
