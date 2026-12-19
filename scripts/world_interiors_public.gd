class_name WorldInteriorsPublic
extends RefCounted
## Планировки общественных интерьеров: магазины, аптеки, администрация, кафе, больница, кинотеатр, РДК, почта, банк, школа, музей.


static func _partition(b: InteriorBuilder, tint: Color = Color(0.93, 0.90, 0.82)) -> Material:
	return MatLib.world_material("wallpaper_b", tint, 0.9, 0.95)


static func _stool(b: InteriorBuilder, u: float, v: float, h: float = 0.68, seat_mat: Material = null) -> void:
	if seat_mat == null:
		seat_mat = b.furn["wood_mid"]
	var p := b.uv_local(u, v)
	b.mb.add_prism(Vector2(p.x, p.y), Vector2(0.18, 0.18), 0.02, 0.045, 8, b.furn["steel_dark"], 1.0, 0.0, true, false)
	b.mb.add_prism(Vector2(p.x, p.y), Vector2(0.035, 0.035), 0.04, h - 0.05, 8, b.furn["metal"], 0.9, 0.0, true, false)
	b.mb.add_prism(Vector2(p.x, p.y), Vector2(0.19, 0.19), h - 0.05, h + 0.02, 10, seat_mat, 1.0, 0.0, true, true)


static func _register(b: InteriorBuilder, u: float, v: float, y: float = 0.95) -> void:
	b.cbox(u - 0.18, u + 0.18, v - 0.15, v + 0.15, y, y + 0.13, b.furn["plastic"], false)
	b.cbox(u - 0.04, u + 0.04, v - 0.05, v + 0.05, y + 0.13, y + 0.27, b.furn["steel_dark"], false)
	b.cbox(u - 0.20, u + 0.20, v - 0.03, v + 0.03, y + 0.26, y + 0.50, b.furn["black"], false)
	b.cbox(u - 0.165, u + 0.165, v - 0.038, v - 0.03, y + 0.30, y + 0.46, b.furn["screen"], false)


static func _goods_cluster(b: InteriorBuilder, u: float, v: float, y: float, mat_key: String, count: int = 5, spread: float = 0.35) -> void:
	for i in count:
		var du := (float(i % 3) - 1.0) * spread * 0.42 + (0.05 if i >= 3 else 0.0)
		var dv := (float((i / 3) % 2) - 0.4) * spread * 0.45
		var p := b.uv_local(u + du, v + dv)
		var r := 0.06 + float(i % 2) * 0.02
		b.mb.add_prism(Vector2(p.x, p.y), Vector2(r, r), y, y + 0.16 + float(i % 3) * 0.04, 7, b.furn[mat_key], 0.85, 0.0, true, false)


static func _bench_at(b: InteriorBuilder, u: float, v: float, tint: Color = Color(0.30, 0.36, 0.42)) -> void:
	var bp := b.uv_local(u, v)
	var bx := b.cbasis * Vector3(1, 0, 0)
	WorldLandmarks._add_bench(b.world, b.mb, Vector3(bp.x, 0.0, bp.y), atan2(bx.x, bx.z), tint)


# ==================== МАГАЗИН (пропорциональный: Пятёрочка, Виктория, Универмаг) ====================
static func layout_store(b: InteriorBuilder) -> void:
	var IW := b.IW
	var ID := b.ID
	var hw := IW * 0.5
	var part := _partition(b, Color(0.92, 0.90, 0.85))
	var part_v := clampf(ID * 0.64, 6.4, ID - 3.6)
	var gap_l := -clampf(hw * 0.62, 3.0, 12.0)
	var gap_r := clampf(hw * 0.28, 1.8, 5.5)
	WorldInteriors._wall_gaps_u(b, part_v, part_v + 0.12, -hw, hw, [gap_l, gap_r], 1.1, part, 2.62)
	WorldInteriors._wall_gaps_v(b, 0.0, 0.12, part_v + 0.12, ID, [(part_v + ID) * 0.5], 1.0, part, 2.62)
	# --- кассы у входа ---
	var reg_u := clampf(hw * 0.22, 2.2, 3.7)
	for su in [-1.0, 1.0]:
		var cu: float = su * reg_u
		b.cbox(cu - 0.36, cu + 0.36, 1.75, 3.25, 0.02, 0.96, b.furn["white"], true)
		b.cbox(cu - 0.42, cu + 0.42, 1.68, 3.32, 0.96, 1.02, b.furn["wood_mid"], false)
		b.cbox(cu - 0.27, cu + 0.27, 1.92, 3.05, 1.02, 1.05, b.furn["black"], false)
		_register(b, cu, 2.50, 1.05)
		b.cbox(cu - 0.33, cu - 0.31, 1.80, 3.20, 1.02, 1.70, MatLib.flat_material(Color(0.75, 0.85, 0.88), 0.15, 0.1, Color.BLACK, 0.0, true), false)
		b.add_label("КАССА", cu, 3.45, 2.34, 0.0, -1.0, 74, 0.0028, Color(0.98, 0.94, 0.82))
	# --- стеллажи торгового зала ---
	var aisle_w := clampf((hw - 2.6) * 0.72, 3.2, 10.2)
	var aisle_c := clampf(hw * 0.52, aisle_w * 0.5 + 1.5, hw - aisle_w * 0.5 - 1.2)
	var row_start := 4.2
	var row_end := part_v - 1.35
	var n_rows := maxi(2, mini(4, int((row_end - row_start) / 1.45) + 1))
	for ri in n_rows:
		var rv := row_start if n_rows == 1 else lerpf(row_start, row_end, float(ri) / float(n_rows - 1))
		for su in [-1.0, 1.0]:
			var gkey := "goods_%d" % ((ri * 2 + (0 if su < 0 else 3)) % 6)
			b.f_shelf(su * aisle_c, rv, aisle_w, 0.62, 1.66, b.furn["white"] if ri % 2 == 0 else b.furn["wood_light"], true, 4)
			var end_u: float = su * (aisle_c + aisle_w * 0.5 + 0.08)
			if absf(end_u) < hw - 0.4:
				b.cbox(end_u - 0.03, end_u + 0.03, rv - 0.25, rv + 0.25, 0.90, 1.22, b.furn[gkey], false)
	# холодильные витрины у дальней стены торгового зала
	var n_fridges := maxi(2, mini(4, int((hw - 2.0) / 2.6)))
	for k in n_fridges:
		var fu := -hw + 1.8 + float(k) * 2.35
		if fu > -1.4:
			break
		b.cbox(fu - 1.0, fu + 1.0, part_v - 0.85, part_v - 0.16, 0.02, 1.92, b.furn["white"], true)
		b.cbox(fu - 0.88, fu + 0.88, part_v - 0.90, part_v - 0.84, 0.84, 1.70, b.furn["screen"], false)
		b.cbox(fu - 1.02, fu + 1.02, part_v - 0.87, part_v - 0.14, 1.92, 2.02, b.furn["steel_dark"], false)
	if n_fridges >= 2:
		b.add_label("МОЛОКО И ЗАМОРОЗКА", -hw * 0.55, part_v - 0.92, 2.25, 0.0, -1.0, 68, 0.0026, Color(0.92, 0.96, 1.0))
	# овощной стол справа у входа
	if hw > 7.5:
		var pu := clampf(hw * 0.62, 5.2, 8.8)
		b.cbox(pu - 1.2, pu + 1.2, 1.65, 2.55, 0.02, 0.82, b.furn["wood_mid"], true)
		b.cbox(pu - 1.25, pu + 1.25, 1.60, 2.60, 0.82, 0.88, b.furn["wood_light"], false)
		_goods_cluster(b, pu - 0.6, 2.10, 0.88, "goods_2", 6, 0.85)
		_goods_cluster(b, pu + 0.4, 2.10, 0.88, "goods_0", 6, 0.85)
	var title_lbl := b.sign_text if b.sign_text != "" else "ПРОДУКТЫ"
	b.add_label(title_lbl, 0.0, part_v - 0.14, 2.34, 0.0, -1.0, 90, 0.0034, Color(0.98, 0.94, 0.82))
	# --- подсобка и персонал ---
	var back_v := (part_v + ID) * 0.5
	b.f_shelf(-hw * 0.55, ID - 0.50, minf(2.8, hw * 0.55), 0.60, 2.05, b.furn["metal"], true, 5)
	b.f_table(hw * 0.52, back_v, minf(1.7, hw * 0.5), 0.82, 0.76, b.furn["wood_mid"])
	b.f_chair(hw * 0.52, back_v - 0.72, 0.0, 1.0)
	b.f_fridge(clampf(hw * 0.82, 2.0, hw - 0.6), ID - 0.50, 0.64, 0.64, 1.8)
	b.add_ceiling_lamp(-hw * 0.5, back_v, 0.95, 6.2, Color(1.0, 0.88, 0.72))
	b.add_ceiling_lamp(hw * 0.5, back_v, 0.95, 6.2, Color(1.0, 0.88, 0.72))
	for lu in [-hw * 0.58, 0.0, hw * 0.58]:
		for lv in [2.2, part_v * 0.62]:
			b.add_ceiling_lamp(lu, lv, 1.15, 8.8, Color(1.0, 0.91, 0.78))


# ==================== АПТЕКА (пропорциональная: Аптека 36,6, Аптека Апрель) ====================
static func layout_pharmacy(b: InteriorBuilder) -> void:
	var IW := b.IW
	var ID := b.ID
	var hw := IW * 0.5
	var part := _partition(b, Color(0.84, 0.93, 0.88))
	var part_v := clampf(ID * 0.64, 6.2, 9.6)
	WorldInteriors._wall_gaps_u(b, part_v, part_v + 0.12, -hw, hw, [0.0], 1.05, part, 2.62)
	WorldInteriors._wall_gaps_v(b, -0.06, 0.06, part_v + 0.12, ID, [], 1.0, part, 2.62)
	var cnt_w := minf(3.3, hw - 2.2)
	var cnt_v := clampf(ID * 0.34, 3.4, 4.7)
	b.cbox(-cnt_w, cnt_w, cnt_v, cnt_v + 0.66, 0.02, 1.04, b.furn["white"], true)
	b.cbox(-cnt_w - 0.1, cnt_w + 0.1, cnt_v - 0.07, cnt_v + 0.70, 1.04, 1.10, MatLib.world_material("wood", Color(0.92, 0.98, 0.94), 1.2, 0.78), false)
	_register(b, -cnt_w * 0.55, cnt_v + 0.33, 1.10)
	_register(b, cnt_w * 0.55, cnt_v + 0.33, 1.10)
	b.cbox(-minf(1.1, cnt_w * 0.35), minf(1.1, cnt_w * 0.35), cnt_v + 0.12, cnt_v + 0.54, 1.10, 1.42, MatLib.flat_material(Color(0.72, 0.86, 0.84), 0.15, 0.1, Color.BLACK, 0.0, true), false)
	b.f_shelf(-minf(2.6, hw * 0.45), part_v - 0.42, minf(2.5, hw * 0.65), 0.55, 2.0, b.furn["white"], true, 5)
	b.f_shelf(minf(2.6, hw * 0.45), part_v - 0.42, minf(2.5, hw * 0.65), 0.55, 2.0, b.furn["white"], true, 5)
	b.f_shelf(-hw + 0.40, clampf(part_v * 0.45, 2.0, 4.2), 0.55, minf(2.3, part_v - 2.2), 1.95, b.furn["white"], true, 5)
	b.f_shelf(hw - 0.40, clampf(part_v * 0.45, 2.0, 4.2), 0.55, minf(2.3, part_v - 2.2), 1.95, b.furn["white"], true, 5)
	_bench_at(b, -minf(3.4, hw * 0.55), 1.25, Color(0.24, 0.44, 0.34))
	b.f_plant(minf(3.2, hw - 0.8), 1.0, 0.65)
	# вывеска и крест
	b.cbox(-0.6, 0.6, part_v - 0.05, part_v - 0.01, 1.82, 2.42, MatLib.flat_material(Color(0.10, 0.45, 0.28), 0.5), false)
	b.cbox(-0.15, 0.15, part_v - 0.06, part_v - 0.02, 1.86, 2.38, b.furn["white"], false)
	b.cbox(-0.38, 0.38, part_v - 0.06, part_v - 0.02, 2.04, 2.20, b.furn["white"], false)
	var ph_title := b.sign_text if b.sign_text != "" else "АПТЕКА"
	b.add_label(ph_title, 0.0, part_v - 0.08, 2.22, 0.0, -1.0, 74, 0.0028, Color(0.94, 0.98, 0.90))
	# склад и кабинет
	var bv := (part_v + ID) * 0.5
	b.f_shelf(-hw * 0.5, ID - 0.5, minf(3.0, hw * 0.65), 0.58, 2.05, b.furn["metal"], true, 5)
	b.f_table(hw * 0.5, bv, minf(1.5, hw * 0.45), 0.76, 0.76, b.furn["wood_mid"])
	b.f_chair(hw * 0.5, bv - 0.72, 0.0, 1.0)
	b.f_fridge(hw - 0.65, part_v + 0.75, 0.60, 0.60, 1.72)
	for lv in [2.1, part_v * 0.72]:
		b.add_ceiling_lamp(-hw * 0.45, lv, 1.1, 6.8, Color(0.94, 0.99, 0.95))
		b.add_ceiling_lamp(hw * 0.45, lv, 1.1, 6.8, Color(0.94, 0.99, 0.95))
	b.add_ceiling_lamp(-hw * 0.45, bv, 0.9, 6.2, Color(1.0, 0.90, 0.78))
	b.add_ceiling_lamp(hw * 0.45, bv, 0.9, 6.2, Color(1.0, 0.90, 0.78))


# ==================== АДМИНИСТРАЦИЯ / СОЦЗАЩИТА ====================
static func layout_admin(b: InteriorBuilder) -> void:
	var IW := b.IW
	var ID := b.ID
	var hw := IW * 0.5
	var part := _partition(b, Color(0.94, 0.90, 0.79))
	var part_v := clampf(ID * 0.44, 5.2, 8.2)
	var u_div := clampf(hw * 0.34, 2.6, 5.2)
	WorldInteriors._wall_gaps_u(b, part_v, part_v + 0.12, -hw, hw, [-(hw + u_div) * 0.5, 0.0, (hw + u_div) * 0.5], 1.05, part, 2.62)
	WorldInteriors._wall_gaps_v(b, -u_div - 0.06, -u_div + 0.06, part_v + 0.12, ID, [], 1.0, part, 2.62)
	WorldInteriors._wall_gaps_v(b, u_div - 0.06, u_div + 0.06, part_v + 0.12, ID, [], 1.0, part, 2.62)
	# приёмная
	b.cbox(-minf(2.9, hw * 0.32), minf(2.9, hw * 0.32), 2.85, 3.55, 0.02, 1.02, b.furn["wood_mid"], true)
	b.cbox(-minf(3.05, hw * 0.34), minf(3.05, hw * 0.34), 2.78, 3.62, 1.02, 1.09, b.furn["wood_dark"], false)
	_register(b, 1.2, 3.20, 1.09)
	b.add_label("ПРИЁМ ГРАЖДАН", 0.0, 3.65, 2.30, 0.0, -1.0, 72, 0.0030, Color(0.96, 0.92, 0.80))
	for su in [-1.0, 1.0]:
		_bench_at(b, su * minf(6.2, hw * 0.62), 1.35, Color(0.32, 0.36, 0.44))
	# флагшток с флагом РФ
	var fp := b.uv_local(-minf(4.2, hw * 0.42), 1.1)
	b.mb.add_prism(Vector2(fp.x, fp.y), Vector2(0.24, 0.24), 0.02, 0.10, 8, b.furn["wood_dark"], 0.8, 0.0, true, true)
	b.mb.add_prism(Vector2(fp.x, fp.y), Vector2(0.035, 0.035), 0.10, 2.62, 8, b.furn["metal"], 0.8, 0.0, true, true)
	var b_f = b.cbasis
	var flag_base := b.uv_y(-minf(4.2, hw * 0.42), 1.1, 2.55)
	for i in 3:
		var col: Material = MatLib.flat_material([Color(0.92, 0.92, 0.90), Color(0.12, 0.24, 0.56), Color(0.74, 0.12, 0.12)][i], 0.85, 0.0, Color.BLACK, 0.0, true)
		var c: Vector3 = flag_base + b_f * Vector3(0.52, 0.0, 0.0) + Vector3(0, -0.16 - float(i) * 0.32, 0)
		b.mb.add_box_basis(c, Vector3(1.0, 0.31, 0.025), Basis(b_f.x, Vector3.UP, b_f.x.cross(Vector3.UP)), col)
	b.f_plant(-hw + 0.8, 0.85, 0.72)
	b.f_plant(hw - 0.8, 0.85, 0.72)
	var adm_title := b.sign_text if b.sign_text != "" else "АДМИНИСТРАЦИЯ"
	b.add_label(adm_title, 0.0, part_v - 0.12, 2.34, 0.0, -1.0, 86, 0.0034, Color(0.96, 0.92, 0.80))
	var offices := [
		[-hw + 0.2, -u_div - 0.1],
		[-u_div + 0.1, u_div - 0.1],
		[u_div + 0.1, hw - 0.2],
	]
	for oi in offices.size():
		var u0: float = offices[oi][0]
		var u1: float = offices[oi][1]
		var cu := (u0 + u1) * 0.5
		var dv := clampf((part_v + ID) * 0.5, part_v + 1.8, ID - 1.8)
		var dw := clampf((u1 - u0) * 0.42, 1.35, 2.0)
		b.f_table(cu, dv, dw, 0.82, 0.77, b.furn["wood_dark"])
		b.f_chair(cu, dv + 0.78, 0.0, -1.0, 0.48, b.furn["plastic"])
		b.f_chair(cu, dv - 0.78, 0.0, 1.0, 0.46, b.furn["fabric_blue"])
		_register(b, cu - dw * 0.26, dv, 0.77)
		b.f_shelf(cu, ID - 0.50, minf(2.4, (u1 - u0) - 0.8), 0.55, 2.05, b.furn["wood_mid"], true, 4)
		b.add_ceiling_lamp(cu, dv - 0.8, 1.05, 6.8, Color(1.0, 0.88, 0.74))
	for lu in [-hw * 0.55, 0.0, hw * 0.55]:
		b.add_ceiling_lamp(lu, part_v * 0.48, 1.15, 8.2, Color(1.0, 0.90, 0.76))


# ==================== КАФЕ «СОФОРА» ====================
static func layout_cafe(b: InteriorBuilder) -> void:
	var IW := b.IW
	var ID := b.ID
	var part := _partition(b, Color(0.92, 0.82, 0.68))
	var part_v := 7.6
	WorldInteriors._wall_gaps_u(b, part_v, part_v + 0.12, -IW * 0.5, IW * 0.5, [-2.35], 1.05, part, 2.62)
	b.cbox(0.15, 3.35, 6.30, 6.92, 0.02, 1.06, b.furn["wood_dark"], true)
	b.cbox(0.05, 3.45, 5.95, 6.98, 1.06, 1.13, b.furn["wood_mid"], false)
	_register(b, 0.75, 6.60, 1.13)
	b.cbox(2.10, 2.78, 6.38, 6.82, 1.13, 1.52, b.furn["metal"], false)
	b.cbox(1.0, 1.85, 6.40, 6.82, 1.13, 1.48, MatLib.flat_material(Color(0.82, 0.74, 0.62), 0.16, 0.1, Color.BLACK, 0.0, true), false)
	for k in 4:
		_goods_cluster(b, 1.15 + float(k) * 0.17, 6.60, 1.16, "goods_1" if k % 2 == 0 else "goods_4", 2, 0.25)
	for su in [0.65, 1.35, 2.05, 2.75]:
		_stool(b, su, 5.72, 0.72, b.furn["wood_mid"])
	b.f_shelf(1.1, part_v - 0.34, 1.35, 0.42, 1.95, b.furn["wood_mid"], true, 4)
	b.f_shelf(2.65, part_v - 0.34, 1.25, 0.42, 1.95, b.furn["wood_mid"], true, 4)
	var tables := [
		[-2.10, 2.25, 0.80, "fabric_red", 1], [1.95, 2.30, 0.85, "fabric_green", 1],
		[-2.00, 4.70, 0.80, "fabric_blue", 2], [1.65, 4.55, 0.75, "fabric_beige", 2],
	]
	for tb in tables:
		var tu: float = tb[0]
		var tv: float = tb[1]
		b.f_table(tu, tv, tb[2], tb[2], 0.74, b.furn["wood_light"])
		b.cbox(tu - 0.22, tu + 0.22, tv - 0.22, tv + 0.22, 0.74, 0.748, b.furn[tb[3]], false)
		var vp := b.uv_local(tu + 0.05, tv)
		b.mb.add_prism(Vector2(vp.x, vp.y), Vector2(0.055, 0.055), 0.748, 0.86, 8, b.furn["white"], 0.8, 0.0, true, true)
		b.mb.add_box(Vector3(vp.x, 0.94, vp.y), Vector3(0.10, 0.17, 0.10), b.furn["plant"])
		if int(tb[4]) >= 1:
			b.f_chair(tu - 0.20, tv - 0.66, 0.0, 1.0)
			b.f_chair(tu + 0.20, tv + 0.66, 0.0, -1.0)
		if int(tb[4]) >= 2:
			b.f_chair(tu - 0.68, tv + 0.02, 1.0, 0.0)
			b.f_chair(tu + 0.68, tv - 0.02, -1.0, 0.0)
	b.f_carpet(-0.55, 0.55, 0.45, 5.2, b.furn["rug_red"])
	b.f_plant(-3.05, 0.55, 0.68)
	b.f_plant(-3.1, 6.8, 0.72)
	b.add_label("МЕНЮ", 0.72, 6.02, 2.28, 0.0, -1.0, 80, 0.0032, Color(0.96, 0.90, 0.76))
	b.f_kitchen_run(-1.8, 3.3, ID - 0.78, ID - 0.16, -0.6, 1.4)
	b.f_fridge(-3.1, ID - 0.48, 0.66, 0.66, 1.86)
	b.f_table(0.55, 10.15, 1.45, 0.72, 0.82, b.furn["metal"])
	b.add_ceiling_lamp(0.9, 10.0, 0.95, 6.0, Color(0.96, 0.96, 0.9))
	for lp in [[-2.0, 2.0], [1.9, 2.3], [-1.8, 4.9], [1.6, 4.8], [0.8, 6.2]]:
		b.add_ceiling_lamp(lp[0], lp[1], 1.05, 5.6, Color(1.0, 0.82, 0.58))


# ==================== ПОЛИКЛИНИКА / ОТРАДНЕНСКАЯ ЦРБ ====================
static func layout_hospital(b: InteriorBuilder) -> void:
	var IW := b.IW
	var ID := b.ID
	var hw := IW * 0.5
	var part := _partition(b, Color(0.88, 0.94, 0.95))
	var cool := Color(0.90, 0.96, 1.0)
	var lobby_v := clampf(ID * 0.34, 5.2, 8.2)
	var red_mat := MatLib.flat_material(Color(0.82, 0.16, 0.16), 0.45, 0.0, Color(0.5, 0.08, 0.08), 0.25)
	var med_mat := MatLib.flat_material(Color(0.82, 0.92, 0.94), 0.65)
	# регистратура прямо от входа
	var rw := minf(3.2, hw * 0.40)
	b.cbox(-rw, rw, 2.95, 3.65, 0.02, 1.02, b.furn["white"], true)
	b.cbox(-rw - 0.1, rw + 0.1, 2.88, 3.72, 1.02, 1.09, med_mat, false)
	_register(b, -rw * 0.45, 3.30, 1.09)
	_register(b, rw * 0.45, 3.30, 1.09)
	b.add_label("РЕГИСТРАТУРА", 0.0, 3.76, 2.34, 0.0, -1.0, 82, 0.0032, Color(0.10, 0.36, 0.50))
	# красный крест на задней стене вестибюля
	b.cbox(-0.52, 0.52, lobby_v - 0.06, lobby_v - 0.02, 1.65, 2.65, b.furn["white"], false)
	b.cbox(-0.14, 0.14, lobby_v - 0.07, lobby_v - 0.03, 1.78, 2.52, red_mat, false)
	b.cbox(-0.38, 0.38, lobby_v - 0.07, lobby_v - 0.03, 2.01, 2.29, red_mat, false)
	# скамейки ожидания
	for su in [-1.0, 1.0]:
		var bu: float = float(su) * minf(6.0, hw * 0.62)
		if absf(bu) > rw + 1.2:
			_bench_at(b, bu, 1.5, Color(0.28, 0.44, 0.52))
	b.f_plant(-hw + 0.9, 1.0, 0.72)
	b.f_plant(hw - 0.9, 1.0, 0.72)
	# центральный коридор и кабинеты врачей
	var ceil1 := 2.62
	var cor_half := minf(1.85, hw * 0.24)
	var n_cab := clampi(int((ID - lobby_v - 1.5) / 5.4), 2, 4)
	var cab_gaps: Array = []
	for ci in n_cab:
		cab_gaps.append(lerpf(lobby_v + 2.5, ID - 2.5, (float(ci) + 0.5) / float(n_cab)))
	WorldInteriors._wall_gaps_u(b, lobby_v, lobby_v + 0.12, -hw, hw, [0.0], 2.2, part, ceil1)
	if hw > 6.0:
		WorldInteriors._wall_gaps_v(b, -cor_half - 0.12, -cor_half, lobby_v + 0.12, ID, cab_gaps, 1.05, part, ceil1)
		WorldInteriors._wall_gaps_v(b, cor_half, cor_half + 0.12, lobby_v + 0.12, ID, cab_gaps, 1.05, part, ceil1)
		for ci in range(1, n_cab):
			var pv := lerpf(lobby_v, ID, float(ci) / float(n_cab))
			WorldInteriors._wall_gaps_u(b, pv, pv + 0.10, -hw, -cor_half - 0.12, [], 1.0, part, ceil1)
			WorldInteriors._wall_gaps_u(b, pv, pv + 0.10, cor_half + 0.12, hw, [], 1.0, part, ceil1)
		for ci in n_cab:
			var cv := float(cab_gaps[ci])
			for su in [-1.0, 1.0]:
				var cu: float = su * (cor_half + hw) * 0.5
				# смотровая кушетка + стол врача + шкаф
				b.f_bed(cu + su * minf(1.4, (hw - cor_half) * 0.24), cv + 0.7, 1.85, 0.78, "u-", b.furn["bed_sheet"])
				b.f_table(cu - su * minf(0.8, (hw - cor_half) * 0.14), cv - 0.9, 1.35, 0.72, 0.76, b.furn["white"])
				b.f_chair(cu - su * minf(0.8, (hw - cor_half) * 0.14), cv - 1.55, 0.0, 1.0, 0.46, b.furn["fabric_blue"])
				_register(b, cu - su * minf(0.8, (hw - cor_half) * 0.14), cv - 0.9, 0.76)
				b.add_ceiling_lamp(cu, cv, 1.05, 7.6, cool, ceil1)
			b.add_ceiling_lamp(0.0, cv, 0.95, 7.2, cool, ceil1)
	b.add_ceiling_lamp(0.0, lobby_v * 0.5, 1.35, 10.5, cool, ceil1)
	b.add_ceiling_lamp(-hw * 0.55, lobby_v * 0.5, 1.15, 9.0, cool, ceil1)
	b.add_ceiling_lamp(hw * 0.55, lobby_v * 0.5, 1.15, 9.0, cool, ceil1)
	if b.levels >= 2:
		b.add_label("2 ЭТАЖ — ОТДЕЛЕНИЯ", 0.0, lobby_v - 0.14, 2.38, 0.0, -1.0, 62, 0.0026, Color(0.14, 0.34, 0.48))
		b.add_floor2_with_hole(-1.4, 1.4, lobby_v - 4.2, lobby_v - 0.4, 2.70)
		b.add_stairs(-1.4, 1.4, lobby_v - 4.2, lobby_v - 0.4, 2.70, 14)


# ==================== КИНОТЕАТР «ЗАРЯ» ====================
static func layout_cinema(b: InteriorBuilder) -> void:
	var IW := b.IW
	var ID := b.ID
	var hw := IW * 0.5
	var foyer_v := clampf(ID * 0.24, 5.2, 7.6)
	var warm := Color(1.0, 0.80, 0.56)
	var part := _partition(b, Color(0.32, 0.22, 0.24))
	var red_seat: Material = b.furn["fabric_red"]
	# фойе: касса, буфет с попкорном, ковровая дорожка
	b.f_carpet(-1.6, 1.6, 0.4, ID - 2.6, b.furn["rug_red"])
	b.cbox(-hw * 0.55 - 1.5, -hw * 0.55 + 1.5, 2.4, 3.1, 0.02, 1.04, b.furn["wood_dark"], true)
	_register(b, -hw * 0.55, 2.75, 1.04)
	b.add_label("КАССА", -hw * 0.55, 3.22, 2.34, 0.0, -1.0, 84, 0.0034, Color(1.0, 0.90, 0.62))
	b.cbox(hw * 0.52 - 1.8, hw * 0.52 + 1.8, 2.4, 3.1, 0.02, 1.04, b.furn["wood_dark"], true)
	b.cbox(hw * 0.52 - 1.2, hw * 0.52 + 1.2, 2.5, 3.0, 1.04, 1.52, MatLib.flat_material(Color(0.88, 0.72, 0.22), 0.45), false)
	b.add_label("ПОПКОРН И НАПИТКИ", hw * 0.52, 3.22, 2.34, 0.0, -1.0, 66, 0.0028, Color(1.0, 0.92, 0.68))
	b.f_plant(-hw + 0.9, 1.0, 0.78)
	b.f_plant(hw - 0.9, 1.0, 0.78)
	WorldInteriors._wall_gaps_u(b, foyer_v, foyer_v + 0.14, -hw, hw, [0.0], 2.4, part, b.ceiling_h)
	# большой экран у дальней стены
	var scr_w := minf(hw * 1.45, 16.0)
	b.cbox(-scr_w * 0.5 - 0.2, scr_w * 0.5 + 0.2, ID - 0.65, ID - 0.45, 0.75, 4.45, b.furn["black"], false)
	b.cbox(-scr_w * 0.5, scr_w * 0.5, ID - 0.70, ID - 0.62, 0.92, 4.25, MatLib.flat_material(Color(0.86, 0.90, 0.96), 0.35, 0.0, Color(0.32, 0.44, 0.62), 0.65), false)
	b.add_label("КИНОТЕАТР «ЗАРЯ»", 0.0, ID - 0.75, 4.78, 0.0, -1.0, 92, 0.0040, Color(1.0, 0.90, 0.64))
	# ряды кресел с проходом в центре
	var row_start := foyer_v + 2.4
	var row_end := ID - 4.2
	var n_rows := maxi(3, mini(7, int((row_end - row_start) / 2.0)))
	for ri in n_rows:
		var rv := lerpf(row_start, row_end, float(ri) / float(maxi(1, n_rows - 1)))
		for su in [-1.0, 1.0]:
			var u_in := 2.0
			var u_out := hw - 1.8
			var cnt := maxi(2, mini(7, int((u_out - u_in) / 1.15)))
			for k in cnt:
				var cu: float = su * lerpf(u_in + 0.4, u_out - 0.4, float(k) / float(maxi(1, cnt - 1)))
				b.cbox(cu - 0.34, cu + 0.34, rv - 0.30, rv + 0.30, 0.02, 0.44, red_seat, true)
				b.cbox(cu - 0.34, cu + 0.34, rv - 0.34, rv - 0.20, 0.44, 0.92, red_seat, false)
	b.add_ceiling_lamp(0.0, foyer_v * 0.5, 1.3, 9.5, warm, b.ceiling_h)
	b.add_ceiling_lamp(-hw * 0.5, foyer_v * 0.5, 1.0, 8.0, warm, b.ceiling_h)
	b.add_ceiling_lamp(hw * 0.5, foyer_v * 0.5, 1.0, 8.0, warm, b.ceiling_h)
	b.add_ceiling_lamp(-hw * 0.4, (foyer_v + ID) * 0.5, 0.75, 12.0, Color(0.55, 0.65, 0.90), b.ceiling_h)
	b.add_ceiling_lamp(hw * 0.4, (foyer_v + ID) * 0.5, 0.75, 12.0, Color(0.55, 0.65, 0.90), b.ceiling_h)


# ==================== РДК (РАЙОННЫЙ ДОМ КУЛЬТУРЫ) ====================
static func layout_rdk(b: InteriorBuilder) -> void:
	var IW := b.IW
	var ID := b.ID
	var hw := IW * 0.5
	var lobby_v := clampf(ID * 0.26, 5.2, 7.8)
	var part := _partition(b, Color(0.94, 0.89, 0.78))
	var warm := Color(1.0, 0.86, 0.64)
	var curtain := MatLib.flat_material(Color(0.58, 0.12, 0.14), 0.92)
	b.f_carpet(-2.0, 2.0, 0.4, ID - 4.8, b.furn["rug_red"])
	b.f_plant(-hw + 1.0, 1.1, 0.82)
	b.f_plant(hw - 1.0, 1.1, 0.82)
	_bench_at(b, -hw * 0.55, 2.2, Color(0.42, 0.24, 0.20))
	_bench_at(b, hw * 0.55, 2.2, Color(0.42, 0.24, 0.20))
	b.add_label("ДОМ КУЛЬТУРЫ", 0.0, lobby_v - 0.14, 2.55, 0.0, -1.0, 92, 0.0038, Color(0.98, 0.90, 0.68))
	WorldInteriors._wall_gaps_u(b, lobby_v, lobby_v + 0.14, -hw, hw, [-hw * 0.45, 0.0, hw * 0.45], 2.0, part, 2.68)
	# сцена в глубине с кулисами
	var st_v0 := ID - 5.2
	var st_w := minf(hw * 1.4, 18.0)
	b.cbox(-st_w * 0.5, st_w * 0.5, st_v0, ID - 0.2, 0.02, 0.82, b.furn["wood_mid"], true)
	# красные кулисы по бокам и занавес
	b.cbox(-st_w * 0.5, -st_w * 0.34, st_v0 + 0.1, st_v0 + 0.45, 0.82, b.ceiling_h - 0.2, curtain, false)
	b.cbox(st_w * 0.34, st_w * 0.5, st_v0 + 0.1, st_v0 + 0.45, 0.82, b.ceiling_h - 0.2, curtain, false)
	b.cbox(-st_w * 0.5, st_w * 0.5, ID - 0.55, ID - 0.25, 0.82, b.ceiling_h - 0.2, curtain, false)
	b.cbox(-st_w * 0.5, st_w * 0.5, st_v0, st_v0 + 0.55, b.ceiling_h - 0.85, b.ceiling_h - 0.15, curtain, false)
	# зрительный зал
	var n_rows := maxi(3, mini(6, int((st_v0 - lobby_v - 3.6) / 2.0)))
	for ri in n_rows:
		var rv := lerpf(lobby_v + 2.2, st_v0 - 2.0, float(ri) / float(maxi(1, n_rows - 1)))
		for su in [-1.0, 1.0]:
			var u_in := 2.4
			var u_out := hw - 2.4
			var cnt := maxi(3, mini(7, int((u_out - u_in) / 1.25)))
			for k in cnt:
				var cu: float = su * lerpf(u_in + 0.4, u_out - 0.4, float(k) / float(maxi(1, cnt - 1)))
				b.cbox(cu - 0.32, cu + 0.32, rv - 0.26, rv + 0.26, 0.02, 0.44, b.furn["fabric_red"], true)
				b.cbox(cu - 0.32, cu + 0.32, rv - 0.30, rv - 0.18, 0.44, 0.90, b.furn["fabric_red"], false)
	for lu in [-hw * 0.5, 0.0, hw * 0.5]:
		b.add_ceiling_lamp(lu, lobby_v * 0.5, 1.3, 10.0, warm, b.ceiling_h)
		b.add_ceiling_lamp(lu, (lobby_v + st_v0) * 0.5, 1.1, 10.5, warm, b.ceiling_h)
	b.add_ceiling_lamp(0.0, st_v0 + 1.8, 1.6, 11.0, Color(1.0, 0.92, 0.72), b.ceiling_h)


# ==================== ПОЧТА РОССИИ ====================
static func layout_post(b: InteriorBuilder) -> void:
	var IW := b.IW
	var ID := b.ID
	var hw := IW * 0.5
	var part := _partition(b, Color(0.88, 0.92, 0.98))
	var blue := MatLib.flat_material(Color(0.08, 0.26, 0.58), 0.5)
	var part_v := clampf(ID * 0.62, 6.2, ID - 3.6)
	WorldInteriors._wall_gaps_u(b, part_v, part_v + 0.12, -hw, hw, [-hw * 0.45], 1.1, part, 2.62)
	var cw := minf(6.5, hw - 2.0)
	b.cbox(-cw, cw, 4.2, 4.9, 0.02, 1.04, blue, true)
	b.cbox(-cw - 0.1, cw + 0.1, 4.12, 4.96, 1.04, 1.10, b.furn["white"], false)
	b.cbox(-cw, cw, 4.25, 4.30, 1.10, 1.82, MatLib.flat_material(Color(0.76, 0.86, 0.94), 0.15, 0.1, Color.BLACK, 0.0, true), false)
	for k in 3:
		_register(b, lerpf(-cw + 1.2, cw - 1.2, float(k) / 2.0), 4.55, 1.10)
	b.add_label("ПОЧТА РОССИИ · ПОСЫЛКИ · ПИСЬМА", 0.0, part_v - 0.14, 2.34, 0.0, -1.0, 74, 0.0030, Color(0.08, 0.26, 0.58))
	_bench_at(b, -minf(4.5, hw * 0.55), 1.4, Color(0.12, 0.28, 0.54))
	_bench_at(b, minf(4.5, hw * 0.55), 1.4, Color(0.12, 0.28, 0.54))
	# стеллажи с посылками в сортировочной
	for k in 3:
		b.f_shelf(lerpf(-hw + 2.4, hw - 2.4, float(k) / 2.0), ID - 0.55, minf(3.0, hw * 0.45), 0.62, 2.05, b.furn["metal"], true, 4)
	for lu in [-hw * 0.5, 0.0, hw * 0.5]:
		b.add_ceiling_lamp(lu, 2.6, 1.15, 8.2, Color(0.96, 0.98, 1.0))
		b.add_ceiling_lamp(lu, part_v + 1.8, 1.0, 7.6, Color(0.96, 0.98, 1.0))


# ==================== СБЕРБАНК ====================
static func layout_bank(b: InteriorBuilder) -> void:
	var IW := b.IW
	var ID := b.ID
	var hw := IW * 0.5
	var green := MatLib.flat_material(Color(0.08, 0.46, 0.22), 0.5)
	var cool := Color(0.94, 1.0, 0.95)
	# банкоматы слева у входа
	for k in 3:
		var au := -hw + 1.2
		var av := 1.8 + float(k) * 1.4
		if av > ID - 1.5:
			break
		b.cbox(au - 0.35, au + 0.35, av - 0.38, av + 0.38, 0.02, 1.65, green, true)
		b.cbox(au + 0.35, au + 0.38, av - 0.24, av + 0.24, 0.98, 1.38, b.furn["screen"], false)
	# стойка обслуживания
	var cw := minf(4.2, hw - 2.8)
	b.cbox(-cw, cw, ID - 3.6, ID - 2.9, 0.02, 1.04, green, true)
	b.cbox(-cw - 0.1, cw + 0.1, ID - 3.68, ID - 2.82, 1.04, 1.10, b.furn["white"], false)
	_register(b, -cw * 0.5, ID - 3.25, 1.10)
	_register(b, cw * 0.5, ID - 3.25, 1.10)
	b.add_label("СБЕРБАНК", 0.0, ID - 0.14, 2.38, 0.0, -1.0, 90, 0.0036, Color(0.08, 0.46, 0.22))
	# зона ожидания
	b.f_sofa(hw - 1.8, ID * 0.42, minf(2.2, ID * 0.35), 0.88, true, b.furn["fabric_green"])
	b.f_table(hw - 1.8, ID * 0.42 + 1.05, 0.95, 0.55, 0.44, b.furn["wood_light"])
	b.f_plant(hw - 0.9, 1.0, 0.72)
	for lu in [-hw * 0.45, hw * 0.45]:
		b.add_ceiling_lamp(lu, ID * 0.35, 1.2, 8.2, cool)
		b.add_ceiling_lamp(lu, ID * 0.75, 1.1, 8.0, cool)


# ==================== ШКОЛА ИСКУССТВ ====================
static func layout_school(b: InteriorBuilder) -> void:
	var IW := b.IW
	var ID := b.ID
	var hw := IW * 0.5
	var warm := Color(1.0, 0.92, 0.76)
	var board := MatLib.flat_material(Color(0.14, 0.26, 0.20), 0.85)
	# доска и пианино у дальней стены
	b.cbox(-2.4, 2.4, ID - 0.12, ID - 0.04, 0.95, 2.15, board, false)
	b.cbox(-hw + 0.6, -hw + 2.1, ID - 1.0, ID - 0.35, 0.02, 1.22, b.furn["black"], true)
	b.cbox(-hw + 0.65, -hw + 2.05, ID - 1.22, ID - 0.95, 0.66, 0.74, b.furn["white"], false)
	b.add_label("ШКОЛА ИСКУССТВ", 0.0, ID - 0.14, 2.38, 0.0, -1.0, 80, 0.0030, Color(0.32, 0.18, 0.36))
	# парты в два ряда
	for rv in [3.2, 5.8, 8.2]:
		if rv > ID - 2.6:
			break
		for su in [-1.0, 1.0]:
			var tu: float = su * minf(2.4, hw * 0.45)
			b.f_table(tu, rv, 1.35, 0.68, 0.74, b.furn["wood_light"])
			b.f_chair(tu - 0.32, rv - 0.62, 0.0, 1.0)
			b.f_chair(tu + 0.32, rv - 0.62, 0.0, 1.0)
	b.f_plant(hw - 0.8, 0.9, 0.68)
	b.add_ceiling_lamp(-hw * 0.4, ID * 0.35, 1.15, 7.6, warm)
	b.add_ceiling_lamp(hw * 0.4, ID * 0.35, 1.15, 7.6, warm)
	b.add_ceiling_lamp(0.0, ID * 0.72, 1.15, 8.0, warm)


# ==================== КРАЕВЕДЧЕСКИЙ МУЗЕЙ ====================
static func layout_museum(b: InteriorBuilder) -> void:
	var IW := b.IW
	var ID := b.ID
	var hw := IW * 0.5
	var warm := Color(1.0, 0.90, 0.72)
	b.f_carpet(-1.2, 1.2, 0.4, ID - 1.2, b.furn["rug_red"])
	b.f_table(-hw + 1.8, 2.0, 1.4, 0.72, 0.78, b.furn["wood_dark"])
	b.add_label("БИЛЕТЫ", -hw + 1.8, 2.45, 2.15, 0.0, -1.0, 68, 0.0028, Color(0.96, 0.90, 0.76))
	b.add_label("ИСТОРИЯ СТАНИЦЫ ОТРАДНАЯ", 0.0, ID - 0.14, 2.38, 0.0, -1.0, 74, 0.0030, Color(0.18, 0.24, 0.38))
	# витринные подиумы с экспонатами
	for su in [-1.0, 1.0]:
		for pv in [4.2, 8.2]:
			if pv > ID - 2.4:
				continue
			var pu: float = su * minf(3.8, hw * 0.48)
			b.cbox(pu - 0.65, pu + 0.65, pv - 0.65, pv + 0.65, 0.02, 0.96, b.furn["wood_dark"], true)
			b.cbox(pu - 0.56, pu + 0.56, pv - 0.56, pv + 0.56, 0.96, 1.72, MatLib.flat_material(Color(0.76, 0.86, 0.92), 0.15, 0.1, Color.BLACK, 0.0, true), false)
			b.cbox(pu - 0.24, pu + 0.24, pv - 0.24, pv + 0.24, 0.96, 1.42, b.furn["goods_1"], false)
	# картины вдоль стен
	for pv in [3.2, 6.8, 10.2]:
		if pv > ID - 1.8:
			continue
		b.f_picture(-hw + 0.10, pv, 1.0, 0.0, 1.35, 0.90, MatLib.local_material("wallpaper_a", Color(0.56, 0.44, 0.32), 1.4, 0.95), 1.75)
		b.f_picture(hw - 0.10, pv, -1.0, 0.0, 1.35, 0.90, MatLib.local_material("wallpaper_b", Color(0.36, 0.48, 0.42), 1.4, 0.95), 1.75)
	b.f_plant(-hw + 0.9, ID - 0.9, 0.72)
	b.f_plant(hw - 0.9, ID - 0.9, 0.72)
	for lu in [-hw * 0.45, hw * 0.45]:
		for lv in [ID * 0.32, ID * 0.70]:
			b.add_ceiling_lamp(lu, lv, 1.15, 8.2, warm)
