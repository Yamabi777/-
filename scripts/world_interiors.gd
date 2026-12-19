class_name WorldInteriors
extends RefCounted
## Строит 25 зданий с интерьерами: магазины, аптеки, поликлиника, ЦРБ, кинотеатр, РДК, почта, Сбербанк, школа искусств, музей, администрация, кафе и 8 домов.

const STYLE_CFG := {
	"store": {"role": "store", "facade": "plaster_cream", "trim": "white", "roof_kind": "flat", "roof_mat": "flat", "roof_h": 0.4,
		"floor": "tile", "door_total": 2.2, "door_color": Color(0.16, 0.22, 0.30), "sign_color": Color(0.55, 0.12, 0.14),
		"sign_width": 12.5, "sign_y": 3.32, "sign_font": 150, "wallpaper_tint": Color(0.94, 0.92, 0.86)},
	"victoria": {"role": "store", "facade": "plaster_cream", "trim": "white", "roof_kind": "hip", "roof_mat": "metal_red", "roof_h": 1.8,
		"floor": "tile", "door_total": 2.2, "door_color": Color(0.16, 0.24, 0.36), "sign_color": Color(0.12, 0.34, 0.66),
		"sign_width": 10.5, "sign_y": 3.5, "sign_font": 130, "wallpaper_tint": Color(0.96, 0.93, 0.86), "blue_band": true},
	"dept_store": {"role": "store", "facade": "plaster_olive", "trim": "white", "roof_kind": "gable", "roof_mat": "metal_brown", "roof_h": 2.2,
		"floor": "tile", "door_total": 2.2, "door_color": Color(0.24, 0.22, 0.18), "sign_color": Color(0.18, 0.28, 0.42),
		"sign_width": 11.0, "sign_y": 3.2, "sign_font": 130, "wallpaper_tint": Color(0.92, 0.92, 0.86)},
	"pharmacy": {"role": "pharmacy", "facade": "plaster_white", "trim": "white", "roof_kind": "gable", "roof_mat": "slate", "roof_h": 2.0,
		"floor": "tile", "door_total": 1.12, "door_color": Color(0.13, 0.30, 0.23), "sign_color": Color(0.08, 0.34, 0.22),
		"sign_width": 6.8, "sign_y": 2.95, "sign_font": 104, "wallpaper_tint": Color(0.86, 0.94, 0.90), "cross_color": Color(0.12, 0.72, 0.36)},
	"pharmacy_green": {"role": "pharmacy", "facade": "plaster_olive", "trim": "white", "roof_kind": "hip", "roof_mat": "metal_green", "roof_h": 2.2,
		"floor": "tile", "door_total": 1.25, "door_color": Color(0.10, 0.32, 0.20), "sign_color": Color(0.08, 0.44, 0.22),
		"sign_width": 9.2, "sign_y": 2.95, "sign_font": 104, "wallpaper_tint": Color(0.86, 0.95, 0.90), "cross_color": Color(0.16, 0.82, 0.40)},
	"admin": {"role": "admin", "facade": "plaster_cream", "trim": "white", "roof_kind": "hip", "roof_mat": "metal_green", "roof_h": 2.35,
		"floor": "wood", "door_total": 1.8, "door_color": Color(0.26, 0.19, 0.13), "sign_color": Color(0.10, 0.22, 0.38),
		"sign_width": 10.0, "sign_y": 3.25, "sign_font": 112, "wallpaper_tint": Color(0.95, 0.90, 0.78)},
	"socprotect": {"role": "admin", "facade": "brick_light", "trim": "white", "roof_kind": "hip", "roof_mat": "slate", "roof_h": 1.8,
		"floor": "tile", "door_total": 1.8, "door_color": Color(0.20, 0.24, 0.30), "sign_color": Color(0.12, 0.26, 0.44),
		"sign_width": 9.0, "sign_y": 3.10, "sign_font": 110, "wallpaper_tint": Color(0.92, 0.92, 0.88)},
	"cafe": {"role": "cafe", "facade": "plaster_beige", "trim": "wood", "roof_kind": "gable", "roof_mat": "metal_brown", "roof_h": 2.1,
		"floor": "wood", "door_total": 1.3, "door_color": Color(0.32, 0.19, 0.11), "sign_color": Color(0.34, 0.17, 0.10),
		"sign_width": 6.6, "sign_y": 2.95, "sign_font": 100, "wallpaper_tint": Color(0.94, 0.84, 0.68)},
	"clinic": {"role": "hospital", "facade": "plaster_white", "trim": "white", "roof_kind": "flat", "roof_mat": "flat", "roof_h": 0.4,
		"floor": "tile", "door_total": 2.2, "door_color": Color(0.18, 0.34, 0.44), "sign_color": Color(0.10, 0.34, 0.50),
		"sign_width": 10.5, "sign_y": 4.95, "sign_font": 120, "wallpaper_tint": Color(0.88, 0.94, 0.96), "cross_color": Color(0.84, 0.16, 0.16), "portico": true},
	"hospital": {"role": "hospital", "facade": "plaster_beige", "trim": "white", "roof_kind": "hip", "roof_mat": "metal_blue", "roof_h": 2.2,
		"floor": "tile", "door_total": 2.4, "door_color": Color(0.18, 0.34, 0.42), "sign_color": Color(0.10, 0.30, 0.48),
		"sign_width": 12.0, "sign_y": 4.95, "sign_font": 124, "wallpaper_tint": Color(0.90, 0.95, 0.96), "cross_color": Color(0.86, 0.16, 0.16), "portico": true},
	"hospital_b": {"role": "hospital", "facade": "plaster_white", "trim": "white", "roof_kind": "gable", "roof_mat": "metal_blue", "roof_h": 2.0,
		"floor": "tile", "door_total": 2.0, "door_color": Color(0.20, 0.36, 0.42), "sign_color": Color(0.12, 0.36, 0.48),
		"sign_width": 9.8, "sign_y": 3.15, "sign_font": 110, "wallpaper_tint": Color(0.90, 0.95, 0.95), "cross_color": Color(0.84, 0.16, 0.16)},
	"cinema": {"role": "cinema", "facade": "plaster_cream", "trim": "white", "roof_kind": "hip", "roof_mat": "metal_red", "roof_h": 2.6,
		"floor": "tile", "door_total": 2.4, "door_color": Color(0.36, 0.14, 0.14), "sign_color": Color(0.62, 0.12, 0.14),
		"sign_width": 10.0, "sign_y": 4.90, "sign_font": 136, "wallpaper_tint": Color(0.28, 0.24, 0.26), "portico": true},
	"rdk": {"role": "rdk", "facade": "plaster_beige", "trim": "white", "roof_kind": "hip", "roof_mat": "metal_brown", "roof_h": 2.4,
		"floor": "wood", "door_total": 2.4, "door_color": Color(0.34, 0.20, 0.12), "sign_color": Color(0.42, 0.18, 0.16),
		"sign_width": 10.8, "sign_y": 4.95, "sign_font": 124, "wallpaper_tint": Color(0.94, 0.89, 0.78), "portico": true},
	"post": {"role": "post", "facade": "plaster_lightblue", "trim": "white", "roof_kind": "gable", "roof_mat": "metal_blue", "roof_h": 2.1,
		"floor": "tile", "door_total": 1.8, "door_color": Color(0.10, 0.26, 0.50), "sign_color": Color(0.08, 0.26, 0.58),
		"sign_width": 9.8, "sign_y": 3.05, "sign_font": 116, "wallpaper_tint": Color(0.90, 0.93, 0.98)},
	"bank": {"role": "bank", "facade": "plaster_white", "trim": "white", "roof_kind": "hip", "roof_mat": "metal_green", "roof_h": 2.0,
		"floor": "tile", "door_total": 1.8, "door_color": Color(0.10, 0.36, 0.20), "sign_color": Color(0.08, 0.44, 0.22),
		"sign_width": 8.6, "sign_y": 4.85, "sign_font": 128, "wallpaper_tint": Color(0.90, 0.95, 0.91)},
	"art_school": {"role": "school", "facade": "brick_red", "trim": "white", "roof_kind": "gable", "roof_mat": "tile", "roof_h": 2.2,
		"floor": "wood", "door_total": 1.6, "door_color": Color(0.32, 0.20, 0.12), "sign_color": Color(0.32, 0.18, 0.36),
		"sign_width": 9.2, "sign_y": 3.05, "sign_font": 100, "wallpaper_tint": Color(0.96, 0.92, 0.84)},
	"museum": {"role": "museum", "facade": "plaster_cream", "trim": "white", "roof_kind": "hip", "roof_mat": "metal_brown", "roof_h": 2.2,
		"floor": "wood", "door_total": 1.8, "door_color": Color(0.30, 0.20, 0.12), "sign_color": Color(0.12, 0.28, 0.50),
		"sign_width": 7.6, "sign_y": 3.05, "sign_font": 120, "wallpaper_tint": Color(0.96, 0.91, 0.80), "blue_band": true, "portico": true},
	"house_a": {"role": "house", "facade": "brick_red", "trim": "white", "roof_kind": "gable", "roof_mat": "slate", "roof_h": 2.1,
		"floor": "wood", "door_color": Color(0.36, 0.22, 0.13), "wallpaper_tint": Color(0.95, 0.86, 0.72)},
	"house_b": {"role": "house", "facade": "plaster_olive", "trim": "white", "roof_kind": "hip", "roof_mat": "metal_green", "roof_h": 2.3,
		"floor": "wood", "door_color": Color(0.30, 0.24, 0.16), "wallpaper_tint": Color(0.82, 0.90, 0.86)},
	"house_c": {"role": "house", "facade": "plaster_cream", "trim": "wood", "roof_kind": "gable", "roof_mat": "metal_brown", "roof_h": 2.1,
		"floor": "wood", "door_color": Color(0.42, 0.26, 0.14), "wallpaper_tint": Color(0.96, 0.88, 0.74)},
	"house_d": {"role": "house", "facade": "wood", "trim": "wood", "roof_kind": "gable", "roof_mat": "slate", "roof_h": 2.0,
		"floor": "wood", "door_color": Color(0.30, 0.20, 0.12), "wallpaper_tint": Color(0.92, 0.84, 0.72)},
	"house_e": {"role": "house", "facade": "brick_light", "trim": "white", "roof_kind": "gable", "roof_mat": "metal_red", "roof_h": 2.2,
		"floor": "wood", "door_color": Color(0.28, 0.20, 0.14), "wallpaper_tint": Color(0.88, 0.88, 0.92)},
	"house_f": {"role": "house", "facade": "plaster_pink", "trim": "white", "roof_kind": "hip", "roof_mat": "metal_brown", "roof_h": 2.1,
		"floor": "wood", "door_color": Color(0.38, 0.24, 0.15), "wallpaper_tint": Color(0.96, 0.86, 0.82)},
	"house_g": {"role": "house", "facade": "plaster_white", "trim": "white", "roof_kind": "gable", "roof_mat": "slate", "roof_h": 2.1,
		"floor": "wood", "door_color": Color(0.24, 0.20, 0.16), "wallpaper_tint": Color(0.86, 0.90, 0.92)},
	"house_h": {"role": "house", "facade": "plaster_yellow", "trim": "white", "roof_kind": "gable", "roof_mat": "metal_green", "roof_h": 2.0,
		"floor": "wood", "door_color": Color(0.34, 0.22, 0.13), "wallpaper_tint": Color(0.96, 0.90, 0.76)},
}


static func build(world: WorldBuilder) -> void:
	for id in world.ENTERABLES.keys():
		var info: Dictionary = world.ENTERABLES[id]
		if not world.building_by_id.has(int(id)):
			continue
		var bd: Dictionary = world.building_by_id[int(id)]
		var cfg: Dictionary = STYLE_CFG.get(info["style"], STYLE_CFG["house_a"]).duplicate(true)
		cfg["sign"] = info["sign"]
		cfg["levels"] = info.get("levels", 1)
		cfg["wall_h"] = info.get("wall_h", 3.2)
		if cfg["role"] == "house":
			cfg["door_total"] = 1.12
		var b := InteriorBuilder.new()
		b.setup(world, cfg, bd)
		b._build_shell()
		b._build_windows()
		match String(info["role"]):
			"store":
				WorldInteriorsPublic.layout_store(b)
			"pharmacy":
				WorldInteriorsPublic.layout_pharmacy(b)
			"admin":
				WorldInteriorsPublic.layout_admin(b)
			"cafe":
				WorldInteriorsPublic.layout_cafe(b)
			"hospital":
				WorldInteriorsPublic.layout_hospital(b)
			"cinema":
				WorldInteriorsPublic.layout_cinema(b)
			"rdk":
				WorldInteriorsPublic.layout_rdk(b)
			"post":
				WorldInteriorsPublic.layout_post(b)
			"bank":
				WorldInteriorsPublic.layout_bank(b)
			"school":
				WorldInteriorsPublic.layout_school(b)
			"museum":
				WorldInteriorsPublic.layout_museum(b)
			_:
				layout_house(b)
		b.build_roof_local()
		b.build_exterior_sign()
		b.build_doors()
		b.finish()


# ---------- перегородки с дверными проёмами ----------

static func _wall_gaps_v(b: InteriorBuilder, u0: float, u1: float, v0: float, v1: float, gap_centers: Array, gap_w: float, mat: Material, top_y: float = -1.0) -> void:
	if top_y < 0.0:
		top_y = b.ceiling_h
	var gaps: Array = gap_centers.duplicate()
	gaps.sort()
	var prev := v0
	var used: Array = []
	for c in gaps:
		var g0 := maxf(v0 + 0.05, float(c) - gap_w * 0.5)
		var g1 := minf(v1 - 0.05, float(c) + gap_w * 0.5)
		if g1 <= g0 + 0.2:
			continue
		if g0 > prev + 0.03:
			b.cbox(u0, u1, prev, g0, 0.02, top_y, mat, true)
		# перемычка над проёмом
		b.cbox(u0, u1, g0, g1, 2.08, top_y, mat, true)
		# наличник проёма
		var trim: Material = b.furn["white"]
		b.cbox(u0 - 0.02, u1 + 0.02, g0 - 0.055, g0, 0.02, 2.13, trim, false)
		b.cbox(u0 - 0.02, u1 + 0.02, g1, g1 + 0.055, 0.02, 2.13, trim, false)
		b.cbox(u0 - 0.02, u1 + 0.02, g0 - 0.055, g1 + 0.055, 2.08, 2.14, trim, false)
		used.append([g0, g1])
		prev = g1
	if prev < v1 - 0.03:
		b.cbox(u0, u1, prev, v1, 0.02, top_y, mat, true)


static func _wall_gaps_u(b: InteriorBuilder, v0: float, v1: float, u0: float, u1: float, gap_centers: Array, gap_w: float, mat: Material, top_y: float = -1.0) -> void:
	if top_y < 0.0:
		top_y = b.ceiling_h
	var gaps: Array = gap_centers.duplicate()
	gaps.sort()
	var prev := u0
	for c in gaps:
		var g0 := maxf(u0 + 0.05, float(c) - gap_w * 0.5)
		var g1 := minf(u1 - 0.05, float(c) + gap_w * 0.5)
		if g1 <= g0 + 0.2:
			continue
		if g0 > prev + 0.03:
			b.cbox(prev, g0, v0, v1, 0.02, top_y, mat, true)
		b.cbox(g0, g1, v0, v1, 2.08, top_y, mat, true)
		var trim: Material = b.furn["white"]
		b.cbox(g0 - 0.055, g0, v0 - 0.02, v1 + 0.02, 0.02, 2.13, trim, false)
		b.cbox(g1, g1 + 0.055, v0 - 0.02, v1 + 0.02, 0.02, 2.13, trim, false)
		b.cbox(g0 - 0.055, g1 + 0.055, v0 - 0.02, v1 + 0.02, 2.08, 2.14, trim, false)
		prev = g1
	if prev < u1 - 0.03:
		b.cbox(prev, u1, v0, v1, 0.02, top_y, mat, true)


# ==================== ЖИЛЫЕ ДОМА ====================

static func layout_house(b: InteriorBuilder) -> void:
	var IW := b.IW
	var ID := b.ID
	var two := b.levels >= 2
	var cw := 1.08 if two else 0.98
	var corridor_half := cw
	var wall_mat: Material = b.wallpaper_b
	var gap_w := 1.0
	var v_mid := ID * 0.5
	var vd_l1 := v_mid * 0.52
	var vd_l2 := v_mid + (ID - v_mid) * 0.50
	var vd_r1 := v_mid * 0.52
	var vd_r2 := v_mid + (ID - v_mid) * 0.50
	var hole_u0 := 0.06
	var hole_u1 := 1.12
	var hole_v0 := ID * 0.48
	var hole_v1 := hole_v0 + 3.65
	if two:
		if hole_v1 > ID - 1.5:
			hole_v1 = ID - 1.5
			hole_v0 = hole_v1 - 3.65
		# правая дверь задней комнаты не должна попадать на лестницу
		vd_r2 = hole_v1 + 0.62
		if vd_r2 > ID - 0.55:
			vd_r2 = maxf(v_mid + 0.65, hole_v0 - 0.62)
	# стены коридора
	_wall_gaps_v(b, -cw - 0.10, -cw, 0.0, ID, [vd_l1, vd_l2], gap_w, wall_mat)
	_wall_gaps_v(b, cw, cw + 0.10, 0.0, ID, [vd_r1, vd_r2], gap_w, wall_mat)
	# поперечные стены комнат
	_wall_gaps_u(b, v_mid, v_mid + 0.10, -IW * 0.5, -cw - 0.10, [], gap_w, wall_mat)
	_wall_gaps_u(b, v_mid, v_mid + 0.10, cw + 0.10, IW * 0.5, [], gap_w, wall_mat)
	# ковровая дорожка в коридоре
	b.f_carpet(-0.62, 0.62, 0.65, ID - 0.6, b.furn["rug_red"] if not two else b.furn["rug_blue"])
	# вешалка и обувница у входа
	b.f_shelf(-cw + 0.08, 1.15, 0.22, 1.1, 1.75, b.furn["wood_mid"], false, 2)
	b.cbox(-cw - 0.02, -cw - 0.005, 0.75, 1.55, 0.02, 1.95, b.furn["wood_dark"], false)
	# ==================== КОМНАТЫ ПЕРВОГО ЭТАЖА ====================
	var ceil1 := 2.58 if two else 2.62
	# --- Кухня (слева, у входа) ---
	var kl := -IW * 0.5 + 0.15
	var kr := -cw - 0.25
	var kf := 0.25
	var kb := v_mid - 0.25
	var k_u0 := kl + 1.05
	var k_u1 := minf(kr - 0.15, k_u0 + 4.1)
	if k_u1 - k_u0 > 2.0:
		b.f_kitchen_run(k_u0, k_u1, kb - 0.62, kb - 0.02, k_u0 + minf(1.25, (k_u1 - k_u0) * 0.32), k_u0 + minf(2.55, (k_u1 - k_u0) * 0.72))
		# холодильник у левой стены
		b.f_fridge(kl + 0.38, kb - 0.36, 0.62, 0.62, 1.82)
		# обеденный стол и стулья
		var tcu := (kl + kr) * 0.5
		var tcv := kf + (kb - kf) * 0.48
		b.f_table(tcu, tcv, 1.12, 0.76, 0.76, b.furn["wood_mid"])
		b.f_chair(tcu - 0.35, tcv - 0.66, 0.0, 1.0)
		b.f_chair(tcu + 0.35, tcv - 0.66, 0.0, 1.0)
		b.f_chair(tcu - 0.35, tcv + 0.66, 0.0, -1.0)
		b.f_chair(tcu + 0.35, tcv + 0.66, 0.0, -1.0)
		b.f_plant(kl + 0.30, kf + 0.35, 0.55)
		# плитка на полу кухни
		var tile_mat: Material = MatLib.world_material("paving", Color(0.86, 0.86, 0.82), 1.5, 0.72)
		b.cbox(kl - 0.05, kr + 0.02, kf - 0.05, kb + 0.02, 0.028, 0.035, tile_mat, false)
		b.add_ceiling_lamp((kl + kr) * 0.5, vd_l1 + 0.3, 1.15, 5.6, Color(1.0, 0.86, 0.68), ceil1)
	# --- Гостиная (справа, у входа) ---
	var ll := cw + 0.25
	var lr := IW * 0.5 - 0.15
	var lf := 0.25
	var lb := v_mid - 0.25
	var lcu := (ll + lr) * 0.5
	var lcv := (lf + lb) * 0.5
	b.f_carpet(lcu - 1.45, lcu + 1.45, lcv - 0.75, lcv + 1.25, b.furn["rug_blue"])
	b.f_sofa(lcu, lcv + 0.85, minf(2.1, lr - ll - 0.8), 0.90, true, b.furn["fabric_blue"])
	b.f_tv(lcu, lcv - 0.85, 1.15, 0.68)
	b.f_table(lcu, lcv + 0.05, 0.95, 0.55, 0.42, b.furn["wood_mid"])
	b.f_plant(lr - 0.33, lb - 0.35, 0.72)
	# книжный шкаф у стены коридора
	if lr - ll > 4.2:
		b.f_shelf(ll + 0.42, lcv - 0.15, 0.62, 1.5, 1.88, b.furn["wood_mid"], true, 4)
	b.f_picture(lcu, v_mid - 0.11, 0.0, 1.0, 1.15, 0.72, MatLib.local_material("wallpaper_b", Color(0.36, 0.48, 0.40), 1.6, 0.95), 1.72)
	b.add_ceiling_lamp(lcu, vd_r1 + 0.2, 1.25, 6.3, Color(1.0, 0.84, 0.64), ceil1)
	# --- Спальня 1 (слева, в глубине) ---
	var bl := -IW * 0.5 + 0.18
	var br := -cw - 0.28
	var bf := v_mid + 0.28
	var bb := ID - 0.22
	var bcu := (bl + br) * 0.5
	var bcv := (bf + bb) * 0.5
	var bed1_u := bl + minf(1.15, (br - bl) * 0.34)
	b.f_bed(bed1_u, bb - 1.15, minf(1.62, (br - bl) * 0.62), 2.05, "v+", b.furn["fabric_green"])
	b.f_carpet(bcu - 1.2, bcu + 1.2, bcv - 0.5, bcv + 1.5, b.furn["rug_red"])
	# тумбочка и светильник
	b.f_table(bed1_u + 1.15, bb - 0.36, 0.46, 0.44, 0.55, b.furn["wood_light"])
	b.add_ceiling_lamp(bcu, bcv, 1.05, 5.8, Color(1.0, 0.80, 0.58), ceil1)
	if br - bl > 4.0:
		b.f_wardrobe(br - 0.75, bb - 0.36, 1.45, 0.62, 2.08, b.furn["wood_mid"], -1.0)
		b.f_plant(bl + 0.30, bf + 0.35, 0.6)
	# --- Комната 2 (справа, в глубине) ---
	var rl := cw + 0.28
	var rr := IW * 0.5 - 0.18
	var rf := v_mid + 0.28
	var rb := ID - 0.22
	var rcu := (rl + rr) * 0.5
	var rcv := (rf + rb) * 0.5
	var bed2_u := rr - minf(0.95, (rr - rl) * 0.28)
	b.f_bed(bed2_u, rb - 1.05, minf(1.35, (rr - rl) * 0.5), 1.95, "v+", b.furn["fabric_beige"])
	b.f_carpet(rcu - 1.1, rcu + 1.1, rcv - 0.4, rcv + 1.3, b.furn["rug_blue"])
	if rr - rl > 3.7:
		b.f_table(rl + 0.95, rf + 0.55, 1.15, 0.60, 0.75, b.furn["wood_light"])
		b.f_chair(rl + 0.95, rf + 1.12, 0.0, -1.0)
		b.f_shelf(rl + 0.45, rcv + 0.45, 0.5, 1.25, 1.85, b.furn["wood_mid"], true, 4)
		b.f_plant(rr - 0.32, rf + 0.35, 0.62)
	b.f_picture(rcu, v_mid + 0.11, 0.0, -1.0, 0.95, 0.68, MatLib.local_material("wallpaper_a", Color(0.48, 0.42, 0.58), 1.5, 0.95), 1.7)
	b.add_ceiling_lamp(rcu, rcv, 1.05, 5.8, Color(1.0, 0.80, 0.58), ceil1)
	# свет в коридоре
	b.add_ceiling_lamp(0.0, minf(ID * 0.28, 2.6), 0.85, 4.6, Color(1.0, 0.86, 0.68), ceil1)
	if not two:
		b.add_ceiling_lamp(0.0, ID * 0.72, 0.8, 4.4, Color(1.0, 0.86, 0.68), 2.62)
	else:
		b.add_ceiling_lamp(-cw * 0.45, (hole_v0 + hole_v1) * 0.5, 0.75, 4.2, Color(1.0, 0.86, 0.68), ceil1)
	# ==================== ВТОРОЙ ЭТАЖ ====================
	if two:
		b.add_floor2_with_hole(hole_u0, hole_u1, hole_v0, hole_v1, 2.70)
		b.add_stairs(hole_u0, hole_u1, hole_v0, hole_v1, 2.70, 14)
		var top := 2.70
		var ceil2 := 5.30
		# верхняя спальня слева
		var ubl := -IW * 0.5 + 0.25
		var ubr := -cw - 0.35
		if ubr > ubl + 2.0:
			var ubc := (ubl + ubr) * 0.5
			b.f_bed(ubl + minf(1.0, (ubr - ubl) * 0.35), 1.35, minf(1.5, (ubr - ubl) * 0.55), 2.0, "v-", b.furn["fabric_red"])
			b.f_carpet(ubc - 1.1, ubc + 1.1, 0.6, 2.6, b.furn["rug_blue"])
			if (ubr - ubl) > 4.2:
				b.f_table(ubr - 0.55, 2.5, 0.5, 0.9, 0.76, b.furn["wood_light"])
			if ID > 5.4:
				b.f_wardrobe(ubc, minf(ID - 0.9, 4.6), minf(1.5, ubr - ubl - 0.6), 0.62, 2.05, b.furn["wood_mid"], -1.0)
			b.add_ceiling_lamp(ubc, 2.0, 1.05, 6.0, Color(1.0, 0.82, 0.60), ceil2)
		# верхняя гостиная / кабинет справа от лестницы
		var url := cw + 0.35
		var urr := IW * 0.5 - 0.30
		if urr - url > 2.5:
			var urc := (url + urr) * 0.5
			var urv := maxf(1.8, hole_v0 - 1.1)
			b.f_sofa(urc, urv, minf(1.75, urr - url - 0.5), 0.85, true, b.furn["fabric_green"])
			b.f_table(urc, urv + 0.95, 0.85, 0.5, 0.42, b.furn["wood_mid"])
			b.f_carpet(urc - 1.0, urc + 1.0, urv + 0.4, urv + 1.5, b.furn["rug_red"])
			if ID - hole_v1 > 1.0:
				b.f_shelf(urc, minf(ID - 0.45, hole_v1 + 0.25), minf(1.6, urr - url - 0.6), 0.42, 1.9, b.furn["wood_mid"], true, 4)
			b.f_plant(urr - 0.32, urv - 0.35, 0.65)
			b.add_ceiling_lamp(urc, maxf(1.8, urv), 1.0, 6.0, Color(1.0, 0.82, 0.60), ceil2)
		b.add_ceiling_lamp(0.0, minf(ID - 0.75, hole_v1 + 0.95), 0.95, 5.2, Color(1.0, 0.82, 0.60), ceil2)
