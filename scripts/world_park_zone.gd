class_name WorldParkZone
extends RefCounted
## Парк Японской софоры по фото 1–18: кинотеатр с красной крышей остаётся в центре (OSM),
## по парку расставлены объекты с фотографий — эстрада, жёлтая и зелёная детские площадки,
## спортивная площадка, кольца-качели (можно сесть), навес с аркой, ротонда, детский паровозик,
## аллеи с лавочками и фонарями, кафе «Софора» в юго-западном углу, танк-памятник у Пионерской
## (фото 16) и Вечный огонь чуть выше него (фото 15).

## Локальная система координат парка: начало — угол Первомайской и Красной,
## U — вправо по Первомайской (к Пионерской), V — вниз к улице Ленина.
const PARK_TL := Vector2(-164.45, 200.46)
const PARK_U := Vector2(0.9710, -0.2392)
const PARK_V := Vector2(0.2609, 0.9654)

const RINGS_C := Vector2(142.0, 286.0)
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
const STAGE_C := Vector2(62.7, 224.8)
const STAGE_W := 12.0
const STAGE_D := 8.0
const SPORTS_C := Vector2(56.9, 310.7)
const SPORTS_W := 15.0
const SPORTS_D := 11.0
const ROTUNDA_C := Vector2(-40.7, 305.9)
const CANOPY_C := Vector2(-29.9, 269.2)
const TRAIN_C := Vector2(-20.9, 294.8)
const CAFE_C := Vector2(-105.5, 354.3)
const TANK_C := Vector2(166.5, 296.0)
const FLAME_C := Vector2(148.0, 260.0)
const CINEMA_C := Vector2(0.95, 265.8)

## Аллеи парка в координатах (u, v): главная западная к кинотеатру, ветка к ротонде,
## к кафе, восточная к танку и ответвление к спортплощадке.
const ALLEYS := [
	{"pts": [[3.0, 106.0], [129.0, 106.0]], "hw": 2.5},
	{"pts": [[92.0, 106.0], [92.0, 133.0]], "hw": 1.8},
	{"pts": [[20.0, 106.0], [20.0, 162.0]], "hw": 2.1},
	{"pts": [[161.0, 106.0], [204.0, 113.0], [236.0, 128.0], [262.0, 148.0], [284.0, 166.0], [292.0, 172.0]], "hw": 2.3},
	{"pts": [[204.0, 113.0], [196.0, 140.0], [188.0, 158.0]], "hw": 1.9},
]


static func puv(u: float, v: float) -> Vector2:
	return PARK_TL + PARK_U * u + PARK_V * v


static func park_basis() -> Basis:
	var ux := Vector3(PARK_U.x, 0.0, PARK_U.y).normalized()
	return Basis(ux, Vector3.UP, ux.cross(Vector3.UP))


static func build(world: WorldBuilder) -> void:
	var m := _make_mats(world)
	# ---------- восточная часть парка: кольца, две детские площадки и танк-памятник ----------
	var east_root := Node3D.new()
	east_root.name = "ParkZoneEast"
	world.get_chunk_at(GREEN_C.x, GREEN_C.y).add_child(east_root)
	var emk := MeshBatch.new()
	var ebody := StaticBody3D.new()
	ebody.name = "ParkZoneEastColliders"
	ebody.collision_layer = 1
	ebody.collision_mask = 0
	east_root.add_child(ebody)
	_build_rings_area(world, east_root, emk, ebody, m)
	_build_yellow_yard(world, emk, ebody, m)
	_build_green_yard(world, emk, ebody, m)
	_build_tank_monument(world, emk, ebody, m)
	emk.commit(east_root, "ParkZoneEastGeometry", true)

	# ---------- центр парка: ёлка, эстрада у кинотеатра, спортплощадка и аллеи ----------
	var mid_root := Node3D.new()
	mid_root.name = "ParkZoneCentre"
	world.get_chunk_at(STAGE_C.x, STAGE_C.y).add_child(mid_root)
	var mmk := MeshBatch.new()
	var mbody := StaticBody3D.new()
	mbody.name = "ParkZoneCentreColliders"
	mbody.collision_layer = 1
	mbody.collision_mask = 0
	mid_root.add_child(mbody)
	_build_new_year_tree(world, mid_root, mmk, mbody, m)
	_build_pavilion(world, mmk, mbody, m, STAGE_C.x, STAGE_C.y, STAGE_W, STAGE_D)
	_build_sports_ground(world, mmk, mbody, m)
	_build_alleys(world, mmk, mbody, m)
	mmk.commit(mid_root, "ParkZoneCentreGeometry", true)

	# ---------- западная часть: навес с аркой, ротонда, паровозик и кафе «Софора» ----------
	var west_root := Node3D.new()
	west_root.name = "ParkZoneWest"
	world.get_chunk_at(CANOPY_C.x, CANOPY_C.y).add_child(west_root)
	var wmk := MeshBatch.new()
	var wbody := StaticBody3D.new()
	wbody.name = "ParkZoneWestColliders"
	wbody.collision_layer = 1
	wbody.collision_mask = 0
	west_root.add_child(wbody)
	_build_arch_canopy(world, wmk, wbody, m)
	_build_rotunda(world, wmk, wbody, m)
	_build_kids_train(world, wmk, wbody, m)
	_build_cafe_decor(world, wmk, wbody, m)
	wmk.commit(west_root, "ParkZoneWestGeometry", true)

	# ---------- крытая эстрада на центральной площади (вне парка) ----------
	var sq_root := Node3D.new()
	sq_root.name = "ParkZoneSquare"
	world.get_chunk_at(PAVILION_C.x, PAVILION_C.y).add_child(sq_root)
	var smk := MeshBatch.new()
	var sbody := StaticBody3D.new()
	sbody.name = "ParkZoneSquareColliders"
	sbody.collision_layer = 1
	sbody.collision_mask = 0
	sq_root.add_child(sbody)
	_build_pavilion(world, smk, sbody, m)
	_build_park_entrance_arch(sq_root, smk, sbody)
	smk.commit(sq_root, "ParkZoneSquareGeometry", true)

	world.landmarks["park_zone"] = {
		"rings": [RINGS_C.x, RINGS_C.y],
		"yellow": [YELLOW_C.x, YELLOW_C.y],
		"green": [GREEN_C.x, GREEN_C.y],
		"tree": [TREE_C.x, TREE_C.y],
		"pavilion": [PAVILION_C.x, PAVILION_C.y],
		"stage": [STAGE_C.x, STAGE_C.y],
		"tank": [TANK_C.x, TANK_C.y],
		"flame": [FLAME_C.x, FLAME_C.y],
		"cafe": [CAFE_C.x, CAFE_C.y],
		"sports": [SPORTS_C.x, SPORTS_C.y],
		"rotunda": [ROTUNDA_C.x, ROTUNDA_C.y],
		"canopy": [CANOPY_C.x, CANOPY_C.y],
		"train": [TRAIN_C.x, TRAIN_C.y],
		"cinema": [CINEMA_C.x, CINEMA_C.y],
		"blocks": [
			[RINGS_C.x, RINGS_C.y, 6.2], [YELLOW_C.x, YELLOW_C.y, 8.2], [GREEN_C.x, GREEN_C.y, 8.8],
			[TREE_C.x, TREE_C.y, 4.6], [PAVILION_C.x - 4.5, PAVILION_C.y + 0.5, 6.4], [PAVILION_C.x + 4.5, PAVILION_C.y + 0.5, 6.4],
			[TANK_C.x, TANK_C.y, 8.6], [STAGE_C.x, STAGE_C.y, 7.2], [SPORTS_C.x, SPORTS_C.y, 8.6],
			[ROTUNDA_C.x, ROTUNDA_C.y, 3.9], [CANOPY_C.x, CANOPY_C.y, 4.0], [TRAIN_C.x, TRAIN_C.y, 5.8],
			[FLAME_C.x, FLAME_C.y, 10.5],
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
		"olive": MatLib.flat_material(Color(0.24, 0.30, 0.17), 0.72, 0.15),
		"olive_dk": MatLib.flat_material(Color(0.16, 0.20, 0.12), 0.78, 0.10),
		"track": MatLib.flat_material(Color(0.055, 0.055, 0.06), 0.82, 0.12),
		"marble": MatLib.flat_material(Color(0.075, 0.078, 0.085), 0.28, 0.20),
		"dark": MatLib.flat_material(Color(0.10, 0.11, 0.11), 0.7, 0.1),
		"glow_green": MatLib.flat_material(Color(0.50, 1.0, 0.58), 0.35, 0.0, Color(0.35, 1.0, 0.48), 2.4),
		"glow_white": MatLib.flat_material(Color(0.98, 0.95, 0.86), 0.35, 0.0, Color(1.0, 0.92, 0.72), 2.6),
		"blue_lt": MatLib.flat_material(Color(0.30, 0.55, 0.85), 0.45, 0.15),
		"wood_dk": MatLib.flat_material(Color(0.30, 0.20, 0.12), 0.85, 0.0),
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

static func _build_park_entrance_arch(root: Node3D, mb: MeshBatch, body: StaticBody3D) -> void:
	# Арка входа в Парк Японской софоры «ПОЛЕ ЧУДЕС» (ул. Первомайская, 14 — по Google Street View)
	var ax := -72.0
	var az := 341.0
	var white_mat: Material = MatLib.world_material("plaster", Color(0.93, 0.92, 0.88), 0.35, 0.92)
	var accent_mat: Material = MatLib.flat_material(Color(0.20, 0.44, 0.30), 0.75)
	var cap_mat: Material = MatLib.flat_material(Color(0.32, 0.34, 0.36), 0.72)
	var span_half := 3.6
	for sx in [-1.0, 1.0]:
		var px := ax + float(sx) * span_half
		mb.add_box(Vector3(px, 2.0, az), Vector3(0.85, 4.0, 0.85), white_mat)
		mb.add_box(Vector3(px, 2.0, az + 0.44), Vector3(0.55, 2.4, 0.06), accent_mat)
		mb.add_box(Vector3(px, 2.0, az - 0.44), Vector3(0.55, 2.4, 0.06), accent_mat)
		mb.add_box(Vector3(px, 4.08, az), Vector3(1.04, 0.18, 1.04), cap_mat)
		# невысокая белёная парапетная стенка по бокам входа
		mb.add_box(Vector3(px + float(sx) * 3.2, 0.55, az), Vector3(5.6, 1.1, 0.42), white_mat)
		mb.add_box(Vector3(px + float(sx) * 3.2, 1.14, az), Vector3(5.7, 0.10, 0.54), cap_mat)
		_col_box(body, Vector3(px, 2.0, az), Vector3(0.92, 4.0, 0.92))
		_col_box(body, Vector3(px + float(sx) * 3.2, 0.6, az), Vector3(5.6, 1.2, 0.48))
	# криволинейная белая арка
	var segs := 10
	for i in segs:
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var a0 := lerpf(-1.0, 1.0, t0)
		var a1 := lerpf(-1.0, 1.0, t1)
		var p0 := Vector3(ax + a0 * span_half, 4.0 + (1.0 - a0 * a0) * 1.45, az)
		var p1 := Vector3(ax + a1 * span_half, 4.0 + (1.0 - a1 * a1) * 1.45, az)
		mb.add_beam(p0, p1, 0.46, 0.58, white_mat)
	# вывеска «ПОЛЕ ЧУДЕС» с обеих сторон
	for side_z in [-1.0, 1.0]:
		var lbl := Label3D.new()
		lbl.text = "ПОЛЕ ЧУДЕС"
		lbl.font_size = 56
		lbl.pixel_size = 0.0056
		lbl.modulate = Color(0.14, 0.36, 0.24)
		lbl.outline_size = 12
		lbl.outline_modulate = Color(0.96, 0.95, 0.90, 0.98)
		lbl.shaded = false
		lbl.position = Vector3(ax, 5.72, az + float(side_z) * 0.42)
		if side_z < 0.0:
			lbl.rotation.y = PI
		root.add_child(lbl)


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

static func _build_pavilion(world: WorldBuilder, mb: MeshBatch, body: StaticBody3D, m: Dictionary, cx: float = PAVILION_C.x, cz: float = PAVILION_C.y, w: float = PAVILION_W, d: float = PAVILION_D) -> void:
	var hw := w * 0.5
	var hd := d * 0.5
	var deck_top := 0.52
	# основание и деревянный настил
	mb.add_box(Vector3(cx, 0.14, cz), Vector3(w + 0.3, 0.28, d + 0.3), m["concrete"])
	mb.add_box(Vector3(cx, deck_top * 0.5, cz), Vector3(w, deck_top, d), m["wood"])
	var planks := maxi(5, int(w / 1.75))
	for k in planks + 1:
		mb.add_box(Vector3(cx - hw + 1.0 + float(k) * ((w - 2.0) / float(planks)), deck_top + 0.007, cz), Vector3(0.03, 0.012, d - 0.1), m["wood_lt"])
	_col_box(body, Vector3(cx, deck_top * 0.5, cz), Vector3(w, deck_top, d))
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
		mb.add_box_basis(Vector3(cx, mid_y, mid_z), Vector3(w + 1.7, 0.10, slope_len), rb, m["white"])
		mb.add_box(Vector3(cx, eave_y - 0.02, cz + sgn * run), Vector3(w + 1.74, 0.16, 0.10), m["white"])
		for sx in [-1.0, 1.0]:
			var gx := cx + float(sx) * (hw + 0.85)
			var a := Vector3(gx, eave_y, cz - run)
			var b := Vector3(gx, eave_y, cz + run)
			var c2 := Vector3(gx, ridge_y + 0.02, cz)
			var nrm := Vector3(float(sx), 0.0, 0.0)
			mb.add_triangle(a, c2, b, m["white"], nrm)
			mb.add_triangle(a, b, c2, m["white"], -nrm)
	mb.add_box(Vector3(cx, ridge_y + 0.10, cz), Vector3(w + 1.8, 0.10, 0.24), m["white"])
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


# ==================== ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ ОРИЕНТАЦИИ ПО ПАРКУ ====================

static func _park_yaw() -> float:
	return atan2(-PARK_U.y, PARK_U.x)


static func _pbox(mb: MeshBatch, pb: Basis, c: Vector3, x: float, y: float, z: float, sx: float, sy: float, sz: float, mat: Material) -> void:
	mb.add_box_basis(c + pb * Vector3(x, y, z), Vector3(sx, sy, sz), pb, mat)


static func _pbeam(mb: MeshBatch, pb: Basis, c: Vector3, a: Vector3, b: Vector3, w: float, d: float, mat: Material) -> void:
	mb.add_beam(c + pb * a, c + pb * b, w, d, mat)


static func _pquad(mb: MeshBatch, pb: Basis, c: Vector3, x0: float, z0: float, x1: float, z1: float, y: float, mat: Material) -> void:
	var a := c + pb * Vector3(x0, y, z0)
	var b := c + pb * Vector3(x1, y, z0)
	var c2 := c + pb * Vector3(x1, y, z1)
	var d := c + pb * Vector3(x0, y, z1)
	mb.add_quad_double(a, b, c2, d, mat, Vector3.UP)


static func _bench_facing(world: WorldBuilder, mb: MeshBatch, pos: Vector3, facing: Vector2, color: Color = Color(0.36, 0.25, 0.15)) -> void:
	WorldLandmarks._add_bench(world, mb, pos, atan2(facing.x, facing.y), color)


# ==================== ТАНК-ПАМЯТНИК (фото 16) ====================

static func _build_tank_monument(world: WorldBuilder, mb: MeshBatch, body: StaticBody3D, m: Dictionary) -> void:
	var pb := park_basis()
	var pyaw := _park_yaw()
	var c := Vector3(TANK_C.x, 0.0, TANK_C.y)
	# площадка в цветную плитку: бордюр красно-жёлтый, поле зелёно-тёмное в клетку
	var cols := 15
	var rows := 10
	for i in cols:
		for k in rows:
			var x0 := -7.5 + float(i)
			var z0 := -5.0 + float(k)
			var border := i == 0 or i == cols - 1 or k == 0 or k == rows - 1
			var mat: Material
			if border:
				mat = m["red"] if (i + k) % 2 == 0 else m["yellow"]
			elif k == 4 or k == 5:
				mat = m["concrete"] if (i + k) % 2 == 0 else m["paving"]
			else:
				mat = m["green_f"] if (i + k) % 2 == 0 else m["dark"]
			_pquad(mb, pb, c, x0, z0, x0 + 1.0, z0 + 1.0, 0.05, mat)
	# бетонный постамент в два уровня
	_pbox(mb, pb, c, 0.0, 0.28, 0.0, 5.9, 0.46, 3.5, m["concrete"])
	_pbox(mb, pb, c, 0.0, 0.78, 0.0, 5.2, 0.52, 2.9, m["white"])
	_col_box(body, c + pb * Vector3(0.0, 0.52, 0.0), Vector3(5.9, 1.04, 3.5), pyaw)
	# ---------- бронированная машина (МТ-ЛБ) на постаменте ----------
	var y0 := 1.04
	for sz in [-1.0, 1.0]:
		var sgn := float(sz)
		var zt := sgn * 1.24
		_pbox(mb, pb, c, 0.0, y0 + 0.36, zt, 5.8, 0.62, 0.46, m["track"])
		_pbox(mb, pb, c, 0.0, y0 + 0.72, zt, 5.5, 0.10, 0.50, m["olive_dk"])
		for wi in 6:
			var wx := -2.25 + float(wi) * 0.90
			mb.add_sphere_low(c + pb * Vector3(wx, y0 + 0.32, zt), Vector3(0.29, 0.29, 0.29), 6, 10, m["olive"])
	# корпус: нижняя часть, надгусеничные полки, скошенный нос, корма
	_pbox(mb, pb, c, 0.0, y0 + 0.86, 0.0, 5.3, 0.50, 2.46, m["olive"])
	_pbox(mb, pb, c, -0.35, y0 + 1.26, 0.0, 4.3, 0.34, 2.30, m["olive"])
	_pbox(mb, pb, c, -2.45, y0 + 1.04, 0.0, 0.72, 0.36, 2.30, m["olive_dk"])
	_pbox(mb, pb, c, -2.76, y0 + 0.84, 0.0, 0.36, 0.26, 2.20, m["olive_dk"])
	_pbox(mb, pb, c, 2.08, y0 + 1.20, 0.0, 0.55, 0.28, 2.20, m["olive_dk"])
	# рубка с пулемётом
	_pbox(mb, pb, c, -0.55, y0 + 1.62, 0.0, 1.15, 0.42, 1.05, m["olive"])
	_pbox(mb, pb, c, -0.55, y0 + 1.85, 0.0, 0.86, 0.10, 0.80, m["olive_dk"])
	mb.add_sphere_low(c + pb * Vector3(-0.55, y0 + 1.90, 0.0), Vector3(0.34, 0.12, 0.34), 5, 10, m["olive_dk"])
	_pbeam(mb, pb, c, Vector3(-0.95, y0 + 1.98, 0.0), Vector3(-2.15, y0 + 2.04, 0.0), 0.055, 0.055, m["dark"])
	_pbox(mb, pb, c, 0.95, y0 + 1.28, 0.30, 0.70, 0.05, 0.70, m["olive_dk"])
	# фары
	for sz2 in [-1.0, 1.0]:
		mb.add_sphere_low(c + pb * Vector3(-2.95, y0 + 1.12, float(sz2) * 0.86), Vector3(0.10, 0.10, 0.10), 5, 8, m["white"])
	_col_box(body, c + pb * Vector3(0.0, y0 + 1.05, 0.0), Vector3(6.0, 2.1, 3.0), pyaw)
	# чёрная мраморная плита с надписью слева от постамента
	_pbox(mb, pb, c, -4.3, 0.16, 1.85, 1.9, 0.32, 2.7, m["concrete"])
	_pbox(mb, pb, c, -4.3, 1.20, 1.85, 0.16, 1.76, 2.2, m["marble"])
	_col_box(body, c + pb * Vector3(-4.3, 0.9, 1.85), Vector3(0.5, 1.8, 2.4), pyaw)
	var lbl := Label3D.new()
	lbl.text = "ВОИНАМ-ЗЕМЛЯКАМ,\nПОГИБШИМ В БОЯХ\nЗА РОДИНУ\n1941–1945"
	lbl.font_size = 48
	lbl.pixel_size = 0.0030
	lbl.modulate = Color(0.92, 0.76, 0.36)
	lbl.outline_size = 0
	lbl.line_spacing = -8.0
	lbl.shaded = false
	lbl.double_sided = true
	var fdir: Vector3 = pb * Vector3(-1.0, 0.0, 0.0)
	lbl.position = c + pb * Vector3(-4.41, 1.24, 1.85)
	lbl.rotation.y = atan2(fdir.x, fdir.z)
	world.get_chunk_at(TANK_C.x, TANK_C.y).add_child(lbl)
	# венки и цветы у подножия
	var wreath_mat: Material = MatLib.flat_material(Color(0.12, 0.28, 0.14), 0.85)
	for k in 3:
		var wz := -0.9 + float(k) * 0.9
		mb.add_sphere_low(c + pb * Vector3(-2.35, 0.62, wz), Vector3(0.42, 0.42, 0.16), 6, 10, wreath_mat)
		mb.add_sphere_low(c + pb * Vector3(-2.42, 0.66, wz), Vector3(0.13, 0.13, 0.08), 5, 8, m["red"] if k % 2 == 0 else m["gold"])
	# лавочки и фонари
	var back_yaw := atan2((pb * Vector3(0.0, 0.0, -1.0)).x, (pb * Vector3(0.0, 0.0, -1.0)).z)
	for sx in [-1.7, 1.7]:
		WorldLandmarks._add_bench(world, mb, c + pb * Vector3(float(sx), 0.0, 4.35), back_yaw, Color(0.36, 0.26, 0.15))
	for lp in [[-6.7, 4.1], [6.7, 4.1]]:
		var pw := c + pb * Vector3(float(lp[0]), 0.0, float(lp[1]))
		var off := pb * Vector3(float(lp[0]) * 0.5, 0.0, 2.0)
		world.street_lights_positions.append({"x": pw.x, "z": pw.z, "height": 5.0, "arm_yaw": atan2(-off.z, -off.x), "kind": "park"})


# ==================== АЛЛЕИ ПАРКА (фото 7) ====================

static func _build_alleys(world: WorldBuilder, mb: MeshBatch, body: StaticBody3D, m: Dictionary) -> void:
	for al in ALLEYS:
		var pts: Array = al["pts"]
		var hw := float(al["hw"])
		for i in range(pts.size() - 1):
			var a: Array = pts[i]
			var b: Array = pts[i + 1]
			var au := float(a[0])
			var av := float(a[1])
			var bu := float(b[0])
			var bv := float(b[1])
			var du := bu - au
			var dv := bv - av
			var L := sqrt(du * du + dv * dv)
			if L < 0.2:
				continue
			var nu := -dv / L * hw
			var nv := du / L * hw
			var segs := maxi(1, int(round(L / 8.0)))
			for k in segs:
				var t0 := float(k) / float(segs)
				var t1 := float(k + 1) / float(segs)
				var u0 := lerpf(au, bu, t0)
				var v0 := lerpf(av, bv, t0)
				var u1 := lerpf(au, bu, t1)
				var v1 := lerpf(av, bv, t1)
				var p00 := puv(u0 + nu, v0 + nv)
				var p10 := puv(u0 - nu, v0 - nv)
				var p11 := puv(u1 - nu, v1 - nv)
				var p01 := puv(u1 + nu, v1 + nv)
				mb.add_quad_double(Vector3(p00.x, 0.046, p00.y), Vector3(p01.x, 0.046, p01.y), Vector3(p11.x, 0.046, p11.y), Vector3(p10.x, 0.046, p10.y), m["paving"], Vector3.UP)
	# лавочки вдоль главной аллеи (фото 7)
	for bdef in [[32.0, 102.2, 1.0], [58.0, 109.8, -1.0], [84.0, 102.2, 1.0], [114.0, 109.8, -1.0]]:
		var q := puv(float(bdef[0]), float(bdef[1]))
		var facing: Vector2 = PARK_V if float(bdef[2]) > 0.0 else -PARK_V
		_bench_facing(world, mb, Vector3(q.x, 0.0, q.y), facing, Color(0.36, 0.25, 0.15))
	# парковые фонари
	for ldef in [[24.0, 102.6, 1.0], [48.0, 109.4, -1.0], [72.0, 102.6, 1.0], [96.0, 109.4, -1.0], [118.0, 102.6, 1.0], [182.0, 110.5, 1.0], [228.0, 134.5, 1.0], [262.0, 155.0, 1.0]]:
		var q2 := puv(float(ldef[0]), float(ldef[1]))
		var f2: Vector2 = PARK_V if float(ldef[2]) > 0.0 else -PARK_V
		world.street_lights_positions.append({"x": q2.x, "z": q2.y, "height": 4.9, "arm_yaw": atan2(f2.y, f2.x), "kind": "park"})


# ==================== НАВЕС С АРКОЙ (фото 6) ====================

static func _build_arch_canopy(world: WorldBuilder, mb: MeshBatch, body: StaticBody3D, m: Dictionary) -> void:
	var pb := park_basis()
	var pyaw := _park_yaw()
	var c := Vector3(CANOPY_C.x, 0.0, CANOPY_C.y)
	_pquad(mb, pb, c, -3.5, -2.5, 3.5, 2.5, 0.05, m["concrete"])
	# три белые арки-ребра
	var span := 2.7
	var rise := 2.95
	var segs := 10
	for zr in [-1.7, 0.0, 1.7]:
		var zf := float(zr)
		var prev := Vector3(-span, 0.05, zf)
		for k in range(1, segs + 1):
			var a := PI * float(k) / float(segs)
			var pt := Vector3(cos(a) * span, 0.06 + sin(a) * rise, zf)
			_pbeam(mb, pb, c, prev, pt, 0.055, 0.055, m["white"])
			prev = pt
		_col_box(body, c + pb * Vector3(-span, 1.0, zf), Vector3(0.18, 2.0, 0.18), pyaw)
		_col_box(body, c + pb * Vector3(span, 1.0, zf), Vector3(0.18, 2.0, 0.18), pyaw)
	for k in 3:
		var a2 := PI * float(k + 1) / 4.0
		var px := cos(a2) * span
		var py := 0.06 + sin(a2) * rise
		_pbeam(mb, pb, c, Vector3(px, py, -1.7), Vector3(px, py, 1.7), 0.035, 0.035, m["white"])
	# стол и табуреты под навесом
	var tp := c + pb * Vector3(0.0, 0.0, 0.2)
	mb.add_prism(Vector2(tp.x, tp.z), Vector2(0.10, 0.10), 0.05, 0.72, 8, m["steel"], 0.9, 0.0, true, false)
	mb.add_prism(Vector2(tp.x, tp.z), Vector2(0.62, 0.62), 0.70, 0.76, 14, m["wood"], 1.0, 0.0, true, true)
	for sx in [-1.0, 1.0]:
		_pbox(mb, pb, c, float(sx) * 0.95, 0.29, 0.2, 0.42, 0.48, 0.42, m["wood_dk"])
	_col_box(body, Vector3(tp.x, 0.4, tp.z), Vector3(1.1, 0.8, 1.5), pyaw)
	# два фонаря с зелёными колбами
	for sx2 in [-3.0, 3.0]:
		var lp := c + pb * Vector3(float(sx2), 0.0, 2.1)
		mb.add_prism(Vector2(lp.x, lp.z), Vector2(0.07, 0.07), 0.0, 1.45, 8, m["steel"], 0.8, 0.0, true, false)
		mb.add_sphere_low(Vector3(lp.x, 1.62, lp.z), Vector3(0.17, 0.21, 0.17), 6, 10, m["glow_green"])
		mb.add_prism(Vector2(lp.x, lp.z), Vector2(0.13, 0.13), 1.83, 1.92, 8, m["steel"], 0.45, 0.0, true, true)
		_col(body, Vector3(lp.x, 0.8, lp.z), Vector3(0.2, 1.6, 0.2))


# ==================== ДЕРЕВЯННАЯ РОТОНДА (фото 8) ====================

static func _build_rotunda(world: WorldBuilder, mb: MeshBatch, body: StaticBody3D, m: Dictionary) -> void:
	var cx := ROTUNDA_C.x
	var cz := ROTUNDA_C.y
	var c := Vector3(cx, 0.0, cz)
	mb.add_prism(Vector2(cx, cz), Vector2(2.7, 2.7), 0.0, 0.16, 8, m["concrete"], 1.0, PI / 8.0, true, false)
	mb.add_prism(Vector2(cx, cz), Vector2(2.55, 2.55), 0.16, 0.36, 8, m["wood"], 1.0, PI / 8.0, true, false)
	_col(body, Vector3(cx, 0.18, cz), Vector3(4.5, 0.36, 4.5))
	var r := 2.3
	for k in 8:
		var a := TAU * float(k) / 8.0 + PI / 8.0
		var px := cx + cos(a) * r
		var pz := cz + sin(a) * r
		mb.add_box(Vector3(px, 1.63, pz), Vector3(0.12, 2.54, 0.12), m["wood_lt"])
		_col(body, Vector3(px, 1.4, pz), Vector3(0.18, 2.8, 0.18))
		var a2 := TAU * float(k + 1) / 8.0 + PI / 8.0
		var qx := cx + cos(a2) * r
		var qz := cz + sin(a2) * r
		var mid_ang := (a + a2) * 0.5
		if absf(angle_difference(mid_ang, -PI * 0.5)) < 0.4:
			continue
		mb.add_beam(Vector3(px, 1.12, pz), Vector3(qx, 1.12, qz), 0.07, 0.07, m["wood"])
		mb.add_beam(Vector3(px, 0.72, pz), Vector3(qx, 0.72, qz), 0.05, 0.05, m["wood"])
	mb.add_box(Vector3(cx, 0.15, cz - 2.85), Vector3(1.8, 0.30, 0.6), m["wood_lt"])
	# шатровая крыша с белым снежным коньком
	mb.add_prism(Vector2(cx, cz), Vector2(3.15, 3.15), 2.88, 3.08, 8, m["wood_dk"], 1.0, PI / 8.0, true, false)
	mb.add_prism(Vector2(cx, cz), Vector2(3.1, 3.1), 3.08, 3.55, 8, m["wood_dk"], 0.66, PI / 8.0, true, false)
	mb.add_prism(Vector2(cx, cz), Vector2(2.05, 2.05), 3.55, 4.0, 8, m["wood_dk"], 0.62, PI / 8.0, true, false)
	mb.add_prism(Vector2(cx, cz), Vector2(1.27, 1.27), 4.0, 4.4, 8, m["snow"], 0.5, PI / 8.0, true, false)
	mb.add_prism(Vector2(cx, cz), Vector2(0.64, 0.64), 4.4, 4.72, 8, m["wood_dk"], 0.22, PI / 8.0, true, false)
	mb.add_sphere_low(Vector3(cx, 4.86, cz), Vector3(0.12, 0.16, 0.12), 5, 8, m["gold"])
	WorldLandmarks._add_bench(world, mb, Vector3(cx, 0.36, cz + 1.05), PI, Color(0.40, 0.28, 0.16))


# ==================== СПОРТИВНАЯ ПЛОЩАДКА (фото 10) ====================

static func _build_sports_ground(world: WorldBuilder, mb: MeshBatch, body: StaticBody3D, m: Dictionary) -> void:
	var cx := SPORTS_C.x
	var cz := SPORTS_C.y
	var hw := SPORTS_W * 0.5
	var hd := SPORTS_D * 0.5
	WorldGround.add_polygon_flat(mb, [[cx - hw + 0.3, cz - hd + 0.3], [cx + hw - 0.3, cz - hd + 0.3], [cx + hw - 0.3, cz + hd - 0.3], [cx - hw + 0.3, cz + hd - 0.3]], 0.054, m["rubber"])
	_fence_rect(world, mb, body, cx, cz, SPORTS_W, SPORTS_D, 2.25, m["green_f"], m["green_f"], "bars", 3.2)
	# шведские стенки с красными перекладинами у западной стороны
	for p in 2:
		var pz := cz - 2.3 + float(p) * 4.6
		var px := cx - hw + 0.95
		for sz in [-0.95, 0.95]:
			mb.add_box(Vector3(px, 1.25, pz + float(sz)), Vector3(0.09, 2.3, 0.09), m["red"])
		for r in 6:
			mb.add_box(Vector3(px, 0.45 + float(r) * 0.34, pz), Vector3(0.07, 0.07, 1.95), m["red"])
		_col(body, Vector3(px, 1.2, pz), Vector3(0.25, 2.4, 2.1))
	# баскетбольный щит с кольцом
	var bx := cx + 3.6
	var bz := cz - hd + 0.8
	mb.add_box(Vector3(bx, 1.55, bz), Vector3(0.12, 3.1, 0.12), m["green_f"])
	mb.add_box(Vector3(bx, 3.05, bz + 0.55), Vector3(1.35, 0.9, 0.06), m["green_f"])
	mb.add_box(Vector3(bx, 2.88, bz + 0.59), Vector3(0.55, 0.36, 0.03), m["white"])
	mb.add_beam(Vector3(bx, 2.76, bz + 0.6), Vector3(bx, 2.72, bz + 0.62), 0.05, 0.05, m["orange"])
	for k in 10:
		var a0 := TAU * float(k) / 10.0
		var a1 := TAU * float(k + 1) / 10.0
		mb.add_beam(Vector3(bx + cos(a0) * 0.23, 2.72, bz + 0.62 + sin(a0) * 0.23), Vector3(bx + cos(a1) * 0.23, 2.72, bz + 0.62 + sin(a1) * 0.23), 0.035, 0.035, m["orange"])
	_col(body, Vector3(bx, 1.6, bz), Vector3(0.25, 3.2, 0.25))
	# турник
	var ux := cx + 4.6
	var uz := cz + 2.8
	for dz in [-0.7, 0.7]:
		mb.add_box(Vector3(ux, 1.15, uz + float(dz)), Vector3(0.1, 2.3, 0.1), m["red"])
	mb.add_box(Vector3(ux, 2.25, uz), Vector3(0.08, 0.08, 1.5), m["red"])
	_col(body, Vector3(ux, 1.1, uz), Vector3(0.3, 2.2, 1.6))
	WorldLandmarks._add_bench(world, mb, Vector3(cx - 2.8, 0.0, cz - hd - 1.3), 0.0, Color(0.36, 0.25, 0.15))


# ==================== ДЕТСКИЙ ПАРОВОЗИК (фото 13) ====================

static func _build_kids_train(world: WorldBuilder, mb: MeshBatch, body: StaticBody3D, m: Dictionary) -> void:
	var cx := TRAIN_C.x
	var cz := TRAIN_C.y
	var ring_pts: Array = []
	for k in 20:
		var a := TAU * float(k) / 20.0
		ring_pts.append([cx + cos(a) * 4.4, cz + sin(a) * 4.4])
	WorldGround.add_polygon_flat(mb, ring_pts, 0.044, m["sand"])
	for rr in [3.25, 3.62]:
		var prev := Vector3(cx + rr, 0.06, cz)
		for k in range(1, 25):
			var a := TAU * float(k) / 24.0
			var pt := Vector3(cx + cos(a) * rr, 0.06, cz + sin(a) * rr)
			mb.add_beam(prev, pt, 0.055, 0.05, m["metal"])
			prev = pt
	_train_car(world, mb, body, m, Vector3(cx + cos(0.5) * 3.43, 0.08, cz + sin(0.5) * 3.43), 0.5 + PI * 0.5, 0, true)
	_train_car(world, mb, body, m, Vector3(cx + cos(1.25) * 3.43, 0.08, cz + sin(1.25) * 3.43), 1.25 + PI * 0.5, 1, false)
	_train_car(world, mb, body, m, Vector3(cx + cos(1.9) * 3.43, 0.08, cz + sin(1.9) * 3.43), 1.9 + PI * 0.5, 2, false)
	# столбы с гирляндами тёплых огоньков
	var tops: Array = []
	for k in 4:
		var a2 := PI * 0.25 + float(k) * PI * 0.5
		var px := cx + cos(a2) * 5.4
		var pz := cz + sin(a2) * 5.4
		mb.add_box(Vector3(px, 1.65, pz), Vector3(0.09, 3.3, 0.09), m["steel"])
		_col(body, Vector3(px, 1.5, pz), Vector3(0.16, 3.0, 0.16))
		tops.append(Vector3(px, 3.25, pz))
	for k in 4:
		var pa: Vector3 = tops[k]
		var pb2: Vector3 = tops[(k + 1) % 4]
		var prev2 := pa
		for j in range(1, 13):
			var t := float(j) / 12.0
			var lp := pa.lerp(pb2, t)
			lp.y -= sin(t * PI) * 0.55
			mb.add_beam(prev2, lp, 0.02, 0.02, m["steel"])
			mb.add_sphere_low(lp + Vector3(0.0, -0.07, 0.0), Vector3(0.065, 0.065, 0.065), 4, 6, m["glow"] if j % 3 != 0 else m["glow_white"])
			prev2 = lp


static func _train_car(world: WorldBuilder, mb: MeshBatch, body: StaticBody3D, m: Dictionary, pos: Vector3, yaw: float, kind: int, loco: bool) -> void:
	var b := Basis(Vector3.UP, yaw)
	if loco:
		mb.add_box_basis(pos + Vector3(0.0, 0.42, 0.0), Vector3(1.55, 0.34, 0.72), b, m["red"])
		mb.add_box_basis(pos + b * Vector3(0.52, 0.80, 0.0), Vector3(0.62, 0.78, 0.70), b, m["blue_lt"])
		mb.add_box_basis(pos + b * Vector3(0.52, 1.24, 0.0), Vector3(0.80, 0.09, 0.84), b, m["white"])
		mb.add_box_basis(pos + b * Vector3(-0.15, 0.86, 0.0), Vector3(0.85, 0.52, 0.60), b, m["red"])
		mb.add_box_basis(pos + b * Vector3(-0.15, 1.16, 0.0), Vector3(0.70, 0.10, 0.50), b, m["gold"])
		var np := pos + b * Vector3(-0.55, 0.0, 0.0)
		mb.add_prism(Vector2(np.x, np.z), Vector2(0.11, 0.11), pos.y + 1.0, pos.y + 1.42, 8, m["dark"], 0.8, 0.0, true, true)
		mb.add_sphere_low(pos + b * Vector3(-0.62, 0.58, 0.0), Vector3(0.16, 0.16, 0.16), 5, 8, m["gold"])
		mb.add_box_basis(pos + b * Vector3(0.52, 0.92, 0.355), Vector3(0.30, 0.26, 0.03), b, m["glow_white"])
		mb.add_box_basis(pos + b * Vector3(0.52, 0.92, -0.355), Vector3(0.30, 0.26, 0.03), b, m["glow_white"])
		for sx in [-0.55, -0.05, 0.45]:
			for sz in [-0.40, 0.40]:
				mb.add_sphere_low(pos + b * Vector3(float(sx), 0.26, float(sz)), Vector3(0.16, 0.16, 0.07), 5, 8, m["dark"])
		_col_box(body, pos + Vector3(0.0, 0.7, 0.0), Vector3(1.6, 1.4, 0.85), yaw)
	else:
		var col: Material = m["yellow"] if kind == 1 else m["blue_lt"]
		mb.add_box_basis(pos + Vector3(0.0, 0.42, 0.0), Vector3(1.15, 0.32, 0.68), b, col)
		mb.add_box_basis(pos + b * Vector3(0.0, 0.66, 0.0), Vector3(1.0, 0.16, 0.60), b, m["white"])
		for sx in [-0.42, 0.0, 0.42]:
			for sz in [-0.38, 0.38]:
				mb.add_box_basis(pos + b * Vector3(float(sx), 0.86, float(sz)), Vector3(0.05, 0.42, 0.05), b, m["white"])
		mb.add_box_basis(pos + b * Vector3(0.0, 1.09, 0.0), Vector3(1.10, 0.06, 0.74), b, m["red"] if kind == 1 else m["gold"])
		for sx in [-0.36, 0.36]:
			for sz in [-0.38, 0.38]:
				mb.add_sphere_low(pos + b * Vector3(float(sx), 0.26, float(sz)), Vector3(0.15, 0.15, 0.07), 5, 8, m["dark"])
		_col_box(body, pos + Vector3(0.0, 0.55, 0.0), Vector3(1.2, 1.1, 0.8), yaw)


# ==================== КАФЕ «СОФОРА» (фото 18) ====================

static func _build_cafe_decor(world: WorldBuilder, mb: MeshBatch, body: StaticBody3D, m: Dictionary) -> void:
	var cyaw := 0.25159
	var b := Basis(Vector3.UP, cyaw)
	var c := Vector3(CAFE_C.x, 0.0, CAFE_C.y)
	# вывеска над входом (главный фасад смотрит в парк)
	var lbl := Label3D.new()
	lbl.text = "СОФОРА"
	lbl.font_size = 150
	lbl.pixel_size = 0.0050
	lbl.modulate = Color(0.97, 0.91, 0.78)
	lbl.outline_size = 12
	lbl.outline_modulate = Color(0.16, 0.09, 0.05, 0.9)
	lbl.shaded = false
	lbl.double_sided = true
	var fdir: Vector3 = b * Vector3(-1.0, 0.0, 0.0)
	lbl.position = c + b * Vector3(-6.455 - 0.16, 4.55, 0.0)
	lbl.rotation.y = atan2(fdir.x, fdir.z)
	world.get_chunk_at(CAFE_C.x, CAFE_C.y).add_child(lbl)
	# деревянный козырёк над входом, крыльцо и столбики
	mb.add_box_basis(c + b * Vector3(-7.25, 3.05, 0.0), Vector3(1.55, 0.12, 3.8), b, m["wood_dk"])
	mb.add_box_basis(c + b * Vector3(-7.98, 1.55, 1.72), Vector3(0.14, 3.0, 0.14), b, m["wood_dk"])
	mb.add_box_basis(c + b * Vector3(-7.98, 1.55, -1.72), Vector3(0.14, 3.0, 0.14), b, m["wood_dk"])
	mb.add_box_basis(c + b * Vector3(-7.05, 0.09, 0.0), Vector3(1.1, 0.18, 2.9), b, m["concrete"])
	mb.add_box_basis(c + b * Vector3(-7.75, 0.06, 0.0), Vector3(0.5, 0.12, 2.6), b, m["concrete"])
	_col_box(body, c + b * Vector3(-7.98, 1.5, 1.72), Vector3(0.2, 3.0, 0.2), cyaw)
	_col_box(body, c + b * Vector3(-7.98, 1.5, -1.72), Vector3(0.2, 3.0, 0.2), cyaw)
	# фонари у входа
	for sz in [-2.5, 2.5]:
		var lp := c + b * Vector3(-8.6, 0.0, float(sz))
		mb.add_prism(Vector2(lp.x, lp.z), Vector2(0.075, 0.075), 0.0, 2.25, 8, m["steel"], 0.8, 0.0, true, false)
		mb.add_box(Vector3(lp.x, 2.42, lp.z), Vector3(0.24, 0.32, 0.24), m["glow"])
		mb.add_prism(Vector2(lp.x, lp.z), Vector2(0.2, 0.2), 2.6, 2.72, 4, m["steel"], 0.3, PI * 0.25, true, true)
		_col(body, Vector3(lp.x, 1.2, lp.z), Vector3(0.2, 2.4, 0.2))
