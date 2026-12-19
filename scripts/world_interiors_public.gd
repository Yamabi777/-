class_name WorldInteriorsPublic
extends RefCounted
## Планировки общественных интерьеров: магазин, аптека, администрация, кафе.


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


# ==================== МАГАЗИН ====================
static func layout_store(b: InteriorBuilder) -> void:
	var IW := b.IW
	var ID := b.ID
	var part := _partition(b, Color(0.92, 0.90, 0.85))
	var part_v := 9.25
	WorldInteriors._wall_gaps_u(b, part_v, part_v + 0.12, -IW * 0.5, IW * 0.5, [-13.0, 5.5], 1.1, part, 2.62)
	WorldInteriors._wall_gaps_v(b, 2.0, 2.12, part_v + 0.12, ID, [12.0], 1.0, part, 2.62)
	# --- кассы у входа ---
	for su in [-1.0, 1.0]:
		var cu: float = su * 3.7
		b.cbox(cu - 0.36, cu + 0.36, 1.75, 3.35, 0.02, 0.96, b.furn["white"], true)
		b.cbox(cu - 0.42, cu + 0.42, 1.68, 3.42, 0.96, 1.02, b.furn["wood_mid"], false)
		b.cbox(cu - 0.27, cu + 0.27, 1.95, 3.12, 1.02, 1.05, b.furn["black"], false)
		b.cbox(cu - 0.02, cu + 0.02, 1.86, 3.25, 0.08, 0.92, b.furn["metal"], false)
		_register(b, cu, 2.55, 1.05)
		# защитный экран кассы
		b.cbox(cu - 0.33, cu - 0.31, 1.80, 3.30, 1.02, 1.72, MatLib.flat_material(Color(0.75, 0.85, 0.88), 0.15, 0.1, Color.BLACK, 0.0, true), false)
		b.add_label("КАССА", cu, 3.55, 2.38, 0.0, -1.0, 76, 0.0030, Color(0.98, 0.94, 0.82))
	# стойки с мелочами у входа
	for su in [-1.0, 1.0]:
		b.f_shelf(su * 1.55, 2.05, 0.55, 0.85, 1.38, b.furn["wood_mid"], true, 3)
	# --- стеллажи торгового зала ---
	var rows := [3.95, 5.40, 6.85, 8.20]
	for ri in rows.size():
		var rv: float = rows[ri]
		for su in [-1.0, 1.0]:
			var gkey := "goods_%d" % ((ri * 2 + (0 if su < 0 else 3)) % 6)
			b.f_shelf(su * 11.0, rv, 10.6, 0.64, 1.66, b.furn["white"] if ri % 2 == 0 else b.furn["wood_light"], true, 4)
			# торцевые ценники
			var end_u: float = su * (11.0 + 5.42)
			b.cbox(end_u - 0.03, end_u + 0.03, rv - 0.26, rv + 0.26, 0.90, 1.22, b.furn[gkey], false)
	# акцентные стойки в центре и у стен
	b.f_shelf(-17.4, 6.2, 0.55, 2.2, 1.72, b.furn["wood_light"], true, 4)
	b.f_shelf(17.4, 6.2, 0.55, 2.2, 1.72, b.furn["wood_light"], true, 4)
	# холодильные витрины у дальней стены торгового зала
	for k in 4:
		var fu := -16.4 + float(k) * 2.35
		b.cbox(fu - 1.05, fu + 1.05, 8.35, 9.05, 0.02, 1.95, b.furn["white"], true)
		b.cbox(fu - 0.92, fu + 0.92, 8.30, 8.36, 0.86, 1.72, b.furn["screen"], false)
		b.cbox(fu - 0.05, fu + 0.05, 8.28, 8.33, 0.86, 1.72, b.furn["white"], false)
		b.cbox(fu - 1.07, fu + 1.07, 8.33, 9.07, 1.95, 2.05, b.furn["steel_dark"], false)
	b.add_label("МОЛОКО И ЗАМОРОЗКА", -12.9, 8.30, 2.27, 0.0, -1.0, 70, 0.0028, Color(0.92, 0.96, 1.0))
	# овощные столы справа у входа
	for k in 2:
		var pu := 7.2 + float(k) * 2.9
		b.cbox(pu - 1.25, pu + 1.25, 1.65, 2.55, 0.02, 0.82, b.furn["wood_mid"], true)
		b.cbox(pu - 1.30, pu + 1.30, 1.60, 2.60, 0.82, 0.88, b.furn["wood_light"], false)
		_goods_cluster(b, pu - 0.72, 2.10, 0.88, "goods_2" if k == 0 else "goods_1", 7, 1.0)
		_goods_cluster(b, pu + 0.10, 2.10, 0.88, "goods_0" if k == 0 else "goods_3", 7, 1.0)
		_goods_cluster(b, pu + 0.86, 2.10, 0.88, "goods_4" if k == 0 else "goods_2", 5, 0.6)
	# центральные указатели
	b.add_label("ПРОДУКТЫ", 0.0, 8.55, 2.36, 0.0, -1.0, 92, 0.0034, Color(0.98, 0.94, 0.82))
	b.add_label("СВЕЖИЕ ОВОЩИ И ФРУКТЫ", 8.65, 3.25, 2.35, 0.0, -1.0, 64, 0.0026, Color(0.96, 0.90, 0.74))
	b.add_label("АКЦИЯ", -11.0, 3.55, 2.25, 0.0, -1.0, 92, 0.0036, Color(0.95, 0.36, 0.28))
	# --- подсобка ---
	var stock_u0 := -IW * 0.5 + 0.2
	var stock_u1 := 1.85
	b.f_shelf(-12.5, ID - 0.48, 2.8, 0.62, 2.15, b.furn["metal"], true, 5)
	b.f_shelf(-6.5, ID - 0.48, 2.8, 0.62, 2.15, b.furn["metal"], true, 5)
	b.f_shelf(-2.0, 12.0, 0.65, 2.4, 2.1, b.furn["metal"], true, 5)
	for k in 5:
		var uu := -15.2 + float(k) * 1.1
		var vv := 10.4 + float(k % 2) * 0.9
		b.cbox(uu - 0.4, uu + 0.4, vv - 0.35, vv + 0.35, 0.02, 0.62, b.furn["wood_mid"], true)
		b.cbox(uu - 0.36, uu + 0.36, vv - 0.31, vv + 0.31, 0.62, 0.94, b.furn["wood_light"], false)
	b.add_ceiling_lamp(-13.0, 12.2, 1.0, 6.5, Color(1.0, 0.88, 0.72))
	b.add_ceiling_lamp(-2.5, 12.2, 0.95, 6.0, Color(1.0, 0.88, 0.72))
	# --- комната персонала ---
	b.f_table(11.6, 12.5, 1.7, 0.85, 0.76, b.furn["wood_mid"])
	for k in 3:
		b.f_chair(10.95 + float(k) * 0.65, 11.75, 0.0, 1.0)
	b.f_shelf(16.5, ID - 0.45, 2.3, 0.55, 1.9, b.furn["wood_mid"], false, 3)
	b.f_fridge(4.0, ID - 0.45, 0.66, 0.66, 1.8)
	b.f_sofa(6.8, ID - 0.60, 1.65, 0.8, true, b.furn["fabric_gray"])
	b.add_label("КОМНАТА ПЕРСОНАЛА", 10.6, part_v + 0.14, 2.25, 0.0, 1.0, 56, 0.0024, Color(0.30, 0.28, 0.25))
	b.add_ceiling_lamp(10.5, 12.4, 0.95, 6.4, Color(1.0, 0.88, 0.72))
	# --- свет торгового зала ---
	for lu in [-13.0, 0.0, 13.0]:
		for lv in [2.0, 5.2, 8.0]:
			b.add_ceiling_lamp(lu + (1.6 if lv > 4.0 and lu != 0.0 else 0.0), lv, 1.15, 9.0, Color(1.0, 0.91, 0.78))


# ==================== АПТЕКА ====================
static func layout_pharmacy(b: InteriorBuilder) -> void:
	var IW := b.IW
	var ID := b.ID
	var part := _partition(b, Color(0.84, 0.93, 0.88))
	var part_v := 9.55
	WorldInteriors._wall_gaps_u(b, part_v, part_v + 0.12, -IW * 0.5, IW * 0.5, [0.0], 1.05, part, 2.62)
	WorldInteriors._wall_gaps_v(b, -0.06, 0.06, part_v + 0.12, ID, [], 1.0, part, 2.62)
	# аптечная стойка
	b.cbox(-3.3, 3.3, 4.25, 4.92, 0.02, 1.04, b.furn["white"], true)
	b.cbox(-3.40, 3.40, 4.18, 4.96, 1.04, 1.10, MatLib.world_material("wood", Color(0.92, 0.98, 0.94), 1.2, 0.78), false)
	b.cbox(-3.36, 3.36, 4.18, 4.22, 1.10, 1.13, b.furn["metal"], false)
	_register(b, -1.9, 4.58, 1.10)
	_register(b, 1.9, 4.58, 1.10)
	# витрина под стеклом на прилавке
	b.cbox(-1.15, 1.15, 4.38, 4.80, 1.10, 1.42, MatLib.flat_material(Color(0.72, 0.86, 0.84), 0.15, 0.1, Color.BLACK, 0.0, true), false)
	for k in 4:
		var du := -0.85 + float(k) * 0.56
		_goods_cluster(b, du, 4.58, 1.44, "goods_%d" % (k % 6), 3, 0.32)
	# стеллажи за спиной фармацевта и у стен
	b.f_shelf(-2.9, part_v - 0.42, 2.5, 0.55, 2.02, b.furn["white"], true, 5)
	b.f_shelf(2.9, part_v - 0.42, 2.5, 0.55, 2.02, b.furn["white"], true, 5)
	b.f_shelf(-IW * 0.5 + 0.38, 2.1, 0.58, 2.3, 1.95, b.furn["white"], true, 5)
	b.f_shelf(-IW * 0.5 + 0.38, 6.6, 0.58, 2.1, 1.95, b.furn["white"], true, 5)
	# витрины-прилавки у правой стены (витамины, косметика)
	for k in 2:
		var cv := 1.65 + float(k) * 3.2
		b.cbox(IW * 0.5 - 0.72, IW * 0.5 - 0.10, cv, cv + 2.7, 0.02, 0.86, b.furn["white"], true)
		b.cbox(IW * 0.5 - 0.76, IW * 0.5 - 0.06, cv - 0.04, cv + 2.74, 0.86, 0.93, MatLib.flat_material(Color(0.72, 0.86, 0.84), 0.2, 0.1, Color.BLACK, 0.0, true), false)
		for j in 4:
			_goods_cluster(b, IW * 0.5 - 0.42, cv + 0.35 + float(j) * 0.62, 0.93, "goods_%d" % ((j + k) % 6), 3, 0.34)
	# скамейка ожидания слева у входа
	var bp := b.uv_local(-3.6, 1.1)
	WorldLandmarks._add_bench(b.world, b.mb, Vector3(bp.x, 0.0, bp.y), atan2((b.cbasis * Vector3(1, 0, 0)).x, (b.cbasis * Vector3(1, 0, 0)).z), Color(0.30, 0.44, 0.38))
	b.f_plant(-3.4, 0.65, 0.62)
	b.f_plant(3.45, 8.8, 0.7)
	# вывеска и указатели
	b.cbox(-0.6, 0.6, part_v - 0.04, part_v - 0.01, 1.82, 2.42, MatLib.flat_material(Color(0.10, 0.45, 0.28), 0.5), false)
	b.cbox(-0.16, 0.16, part_v - 0.05, part_v - 0.02, 1.86, 2.38, b.furn["white"], false)
	b.cbox(-0.38, 0.38, part_v - 0.05, part_v - 0.02, 2.04, 2.20, b.furn["white"], false)
	b.add_label("АПТЕКА 36,6", 0.0, part_v - 0.05, 2.16, 0.0, -1.0, 76, 0.0030, Color(0.94, 0.98, 0.90))
	b.add_label("РЕЦЕПТУРНЫЙ ОТДЕЛ", -2.0, 4.18, 1.82, 0.0, -1.0, 58, 0.0025, Color(0.18, 0.36, 0.26))
	b.add_label("ВИТАМИНЫ И КОСМЕТИКА", IW * 0.5 - 0.50, 5.5, 2.28, -1.0, 0.0, 56, 0.0024, Color(0.22, 0.44, 0.32))
	# склад слева в глубине
	b.f_shelf(-2.9, ID - 0.5, 3.6, 0.62, 2.1, b.furn["metal"], true, 5)
	b.f_shelf(-2.9, 14.2, 0.6, 2.6, 2.0, b.furn["metal"], true, 4)
	for k in 4:
		var bu := -4.6 + float(k % 2) * 1.0
		var bv := 12.2 + float(k / 2) * 1.1
		b.cbox(bu - 0.4, bu + 0.4, bv - 0.35, bv + 0.35, 0.02, 0.58, b.furn["wood_mid"], true)
	# кабинет заведующей справа в глубине
	b.f_table(2.9, 12.4, 1.55, 0.78, 0.76, b.furn["wood_mid"])
	b.f_chair(2.55, 11.6, 0.0, 1.0)
	b.f_chair(3.25, 13.25, 0.0, -1.0)
	b.f_shelf(2.9, ID - 0.48, 2.8, 0.58, 1.95, b.furn["wood_mid"], true, 4)
	b.f_fridge(4.9, 11.0, 0.62, 0.62, 1.72)
	b.f_plant(5.1, 17.8, 0.65)
	# свет
	for lv in [2.1, 7.4]:
		b.add_ceiling_lamp(-2.8, lv, 1.1, 6.6, Color(0.94, 0.98, 0.94))
		b.add_ceiling_lamp(2.8, lv, 1.1, 6.6, Color(0.94, 0.98, 0.94))
	b.add_ceiling_lamp(-2.7, 13.2, 0.9, 6.2, Color(1.0, 0.88, 0.72))
	b.add_ceiling_lamp(-2.7, 17.4, 0.85, 5.8, Color(1.0, 0.88, 0.72))
	b.add_ceiling_lamp(2.8, 14.3, 0.9, 6.2, Color(1.0, 0.88, 0.72))



# ==================== АДМИНИСТРАЦИЯ ====================
static func layout_admin(b: InteriorBuilder) -> void:
	var IW := b.IW
	var ID := b.ID
	var part := _partition(b, Color(0.94, 0.90, 0.79))
	var part_v := 6.45
	WorldInteriors._wall_gaps_u(b, part_v, part_v + 0.12, -IW * 0.5, IW * 0.5, [-8.5, -0.45, 8.0], 1.05, part, 2.62)
	WorldInteriors._wall_gaps_v(b, -3.0, -2.88, part_v + 0.12, ID, [], 1.0, part, 2.62)
	WorldInteriors._wall_gaps_v(b, 2.0, 2.12, part_v + 0.12, ID, [], 1.0, part, 2.62)
	# --- приёмная ---
	b.cbox(-2.9, 2.9, 2.95, 3.62, 0.02, 1.02, b.furn["wood_mid"], true)
	b.cbox(-3.05, 3.05, 2.88, 3.68, 1.02, 1.09, b.furn["wood_dark"], false)
	b.cbox(-2.9, 2.9, 2.92, 2.96, 0.08, 0.96, b.furn["wood_light"], false)
	_register(b, 1.4, 3.3, 1.09)
	b.cbox(-0.25, 0.25, 3.15, 3.40, 1.09, 1.22, b.furn["paper"], false)
	b.add_label("ПРИЁМ ГРАЖДАН", 0.0, 3.72, 2.30, 0.0, -1.0, 72, 0.0030, Color(0.96, 0.92, 0.80))
	# скамейки ожидания и столик
	for su in [-1.0, 1.0]:
		var bp := b.uv_local(su * 8.0, 1.15)
		var bx := b.cbasis * Vector3(1, 0, 0)
		WorldLandmarks._add_bench(b.world, b.mb, Vector3(bp.x, 0.0, bp.y), atan2(bx.x, bx.z), Color(0.32, 0.36, 0.44))
		b.cbox(su * 8.0 - 0.9, su * 8.0 + 0.9, 1.50, 1.95, 0.02, 0.42, b.furn["wood_mid"], true)
	# государственная символика: флагшток с флагом РФ
	var fp := b.uv_local(-5.2, 1.0)
	b.mb.add_prism(Vector2(fp.x, fp.y), Vector2(0.24, 0.24), 0.02, 0.10, 8, b.furn["wood_dark"], 0.8, 0.0, true, true)
	b.mb.add_prism(Vector2(fp.x, fp.y), Vector2(0.035, 0.035), 0.10, 2.65, 8, b.furn["metal"], 0.8, 0.0, true, true)
	# полотнище из трёх горизонтальных полос
	var b_f = b.cbasis
	var flag_base := b.uv_y(-5.2, 1.0, 2.58)
	for i in 3:
		var col: Material = MatLib.flat_material([Color(0.92, 0.92, 0.90), Color(0.12, 0.24, 0.56), Color(0.74, 0.12, 0.12)][i], 0.85, 0.0, Color.BLACK, 0.0, true)
		var c: Vector3 = flag_base + b_f * Vector3(0.52, 0.0, 0.0) + Vector3(0, -0.16 - float(i) * 0.32, 0)
		b.mb.add_box_basis(c, Vector3(1.0, 0.31, 0.025), Basis(b_f.x, Vector3.UP, b_f.x.cross(Vector3.UP)), col)
	# растения и стенды
	b.f_plant(-12.4, 0.75, 0.7)
	b.f_plant(12.4, 0.75, 0.7)
	b.f_shelf(-12.6, 3.8, 0.55, 2.0, 1.85, b.furn["wood_light"], true, 3)
	b.f_shelf(12.6, 3.8, 0.55, 2.0, 1.85, b.furn["wood_light"], true, 3)
	for su in [-1.0, 1.0]:
		b.f_picture(su * 5.5, part_v - 0.12, 0.0, -1.0, 1.35, 0.85, MatLib.local_material("wallpaper_a", Color(0.42, 0.50, 0.42) if su < 0 else Color(0.50, 0.42, 0.36), 1.4, 0.95), 1.72)
	b.add_label("АДМИНИСТРАЦИЯ", 0.0, part_v - 0.12, 2.34, 0.0, -1.0, 86, 0.0034, Color(0.96, 0.92, 0.80))
	# --- кабинеты в глубине ---
	var offices := [
		{"u0": -IW * 0.5 + 0.3, "u1": -3.1, "du": -8.3, "tint": "fabric_blue"},
		{"u0": -2.8, "u1": 1.95, "du": -0.45, "tint": "fabric_green"},
		{"u0": 2.22, "u1": IW * 0.5 - 0.3, "du": 8.0, "tint": "fabric_red"},
	]
	for oi in offices.size():
		var off: Dictionary = offices[oi]
		var u0: float = off["u0"]
		var u1: float = off["u1"]
		var du: float = off["du"]
		var width := u1 - u0
		var dv := (part_v + 0.12 + ID) * 0.5 + 0.2
		var dw := clampf(width * 0.30, 1.45, 2.0)
		b.f_table(du, dv + 0.35, dw, 0.82, 0.77, b.furn["wood_dark"])
		b.f_chair(du, dv + 1.15, 0.0, -1.0, 0.48, b.furn["plastic"])
		b.f_chair(du, dv - 0.45, 0.0, 1.0, 0.46, b.furn["fabric_blue"] if oi != 2 else b.furn["fabric_green"])
		if width >= 5.5:
			if width >= 7.0:
				b.f_chair(du + (0.72 if oi != 1 else -0.6), dv + 1.15, 0.0, -1.0, 0.48, b.furn["plastic"])
		_register(b, du - dw * 0.28, dv + 0.42, 0.77)
		b.cbox(du + dw * 0.22, du + dw * 0.22 + 0.32, dv + 0.25, dv + 0.62, 0.77, 0.785, b.furn["paper"], false)
		# шкаф/стеллаж у задней стены
		var sh_u := clampf((u0 + u1) * 0.5, u0 + 1.5, u1 - 1.5)
		if width > 2.6:
			b.f_shelf(sh_u, ID - 0.48, minf(2.4, width - 0.8), 0.58, 2.1, b.furn["wood_mid"], true, 4)
		b.add_ceiling_lamp((u0 + u1) * 0.5, part_v + 1.6, 1.05, 6.4, Color(1.0, 0.88, 0.72))
	# --- свет приёмной ---
	for lu in [-9.0, 0.0, 9.0]:
		for lv in [1.9, 4.9]:
			b.add_ceiling_lamp(lu + (1.8 if lu == 0.0 and lv > 3.0 else 0.0), lv, 1.15, 8.2, Color(1.0, 0.90, 0.76))


# ==================== КАФЕ ====================
static func layout_cafe(b: InteriorBuilder) -> void:
	var IW := b.IW
	var ID := b.ID
	var part := _partition(b, Color(0.92, 0.82, 0.68))
	var part_v := 7.6
	WorldInteriors._wall_gaps_u(b, part_v, part_v + 0.12, -IW * 0.5, IW * 0.5, [-2.35], 1.05, part, 2.62)
	# барная стойка
	b.cbox(0.15, 3.35, 6.30, 6.92, 0.02, 1.06, b.furn["wood_dark"], true)
	b.cbox(0.05, 3.45, 5.95, 6.98, 1.06, 1.13, b.furn["wood_mid"], false)
	b.cbox(0.15, 3.35, 6.25, 6.32, 0.12, 1.02, b.furn["wood_light"], false)
	_register(b, 0.75, 6.60, 1.13)
	# кофемашина
	b.cbox(2.10, 2.78, 6.38, 6.82, 1.13, 1.52, b.furn["metal"], false)
	b.cbox(2.16, 2.72, 6.36, 6.40, 1.20, 1.46, b.furn["black"], false)
	b.cbox(2.20, 2.68, 6.20, 6.36, 1.13, 1.18, b.furn["steel_dark"], false)
	for k in 5:
		b.mb.add_prism(Vector2(b.uv_local(2.95, 6.55).x, b.uv_local(2.95, 6.55).y), Vector2(0.05, 0.05), 1.13, 1.30, 8, b.furn["white"], 0.8, 0.0, true, true)
	# выпечка под стеклом
	b.cbox(1.0, 1.85, 6.40, 6.82, 1.13, 1.48, MatLib.flat_material(Color(0.82, 0.74, 0.62), 0.16, 0.1, Color.BLACK, 0.0, true), false)
	for k in 4:
		_goods_cluster(b, 1.15 + float(k) * 0.17, 6.60, 1.16, "goods_1" if k % 2 == 0 else "goods_4", 2, 0.25)
	# барные табуреты
	for su in [0.65, 1.35, 2.05, 2.75]:
		_stool(b, su, 5.72, 0.72, b.furn["wood_mid"])
	# полки за баром
	b.f_shelf(1.1, part_v - 0.34, 1.35, 0.42, 1.95, b.furn["wood_mid"], true, 4)
	b.f_shelf(2.65, part_v - 0.34, 1.25, 0.42, 1.95, b.furn["wood_mid"], true, 4)
	# столики в зале
	var tables := [
		[-2.10, 2.25, 0.80, "fabric_red", 1], [1.95, 2.30, 0.85, "fabric_green", 1],
		[-2.00, 4.70, 0.80, "fabric_blue", 2], [1.65, 4.55, 0.75, "fabric_beige", 2],
	]
	for ti in tables.size():
		var tb: Array = tables[ti]
		var tu: float = tb[0]
		var tv: float = tb[1]
		b.f_table(tu, tv, tb[2], tb[2], 0.74, b.furn["wood_light"])
		# скатерть/салфетка и вазочка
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
	b.f_shelf(-IW * 0.5 + 0.36, 3.2, 0.55, 1.9, 1.85, b.furn["wood_mid"], true, 3)
	b.f_picture(-0.1, part_v - 0.08, 0.0, -1.0, 1.25, 0.8, MatLib.local_material("wallpaper_a", Color(0.62, 0.46, 0.28), 1.3, 0.95), 1.78)
	b.add_label("МЕНЮ", 0.72, 6.02, 2.28, 0.0, -1.0, 80, 0.0032, Color(0.96, 0.90, 0.76))
	b.add_label("КОФЕ · ВЫПЕЧКА · ЗАВТРАКИ", 1.75, part_v - 0.12, 2.32, 0.0, -1.0, 62, 0.0026, Color(0.96, 0.90, 0.76))
	# --- кухня ---
	b.f_kitchen_run(-1.8, 3.3, ID - 0.78, ID - 0.16, -0.6, 1.4)
	b.f_fridge(-3.1, ID - 0.48, 0.66, 0.66, 1.86)
	b.f_table(0.55, 10.15, 1.45, 0.72, 0.82, b.furn["metal"])
	b.f_shelf(2.9, 9.2, 0.55, 1.5, 1.95, b.furn["metal"], true, 4)
	b.f_shelf(-1.4, 9.0, 1.6, 0.52, 1.9, b.furn["wood_mid"], true, 4)
	b.add_ceiling_lamp(0.9, 10.0, 0.95, 6.0, Color(0.96, 0.96, 0.9))
	# свет зала
	for lp in [[-2.0, 2.0], [1.9, 2.3], [-1.8, 4.9], [1.6, 4.8], [0.8, 6.2], [-2.4, 7.1]]:
		b.add_ceiling_lamp(lp[0], lp[1], 1.05, 5.6, Color(1.0, 0.82, 0.58))
