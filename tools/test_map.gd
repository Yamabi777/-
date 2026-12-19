extends SceneTree
## Проверка карты и мини-карты: текстуры, соответствие воды/парка/полей координатам мира, загрузка в UiMinimap.
## Запуск: --headless --path . --script res://tools/test_map.gd

var fails: int = 0
var bounds: Dictionary = {}


func _check(title: String, ok: bool, info: String = "") -> void:
	print(("OK " if ok else "FAIL ") + title + (" " + info if info != "" else ""))
	if not ok:
		fails += 1


func _init() -> void:
	call_deferred("_run")


func _px(img: Image, wx: float, wz: float) -> Color:
	var u := (wx - float(bounds["min_x"])) / (float(bounds["max_x"]) - float(bounds["min_x"]))
	var v := (wz - float(bounds["min_z"])) / (float(bounds["max_z"]) - float(bounds["min_z"]))
	var x := clampi(int(u * img.get_width()), 0, img.get_width() - 1)
	var y := clampi(int(v * img.get_height()), 0, img.get_height() - 1)
	return img.get_pixel(x, y)


func _is_blue(c: Color) -> bool:
	return c.b > c.r + 0.12 and c.b > c.g + 0.03


func _is_green(c: Color) -> bool:
	return c.g > c.r + 0.06 and c.g > c.b + 0.04


func _is_gold(c: Color) -> bool:
	return c.r > c.b + 0.12 and c.g > c.b + 0.10 and c.r > c.g


func _run() -> void:
	print("MAP TEST start")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_data.json"))
	bounds = data["bounds"]
	var big_tex: Texture2D = load("res://assets/ui/map_otradnaya.png")
	var small_tex: Texture2D = load("res://assets/ui/map_otradnaya_small.png")
	var mini_tex: Texture2D = load("res://assets/ui/map_otradnaya_mini.png")
	_check("big map loaded", big_tex != null and big_tex.get_width() == 1700 and big_tex.get_height() == 1959,
		"size=" + str(big_tex.get_width()) + "x" + str(big_tex.get_height()) if big_tex != null else "null")
	_check("small map loaded", small_tex != null and small_tex.get_width() == 850 and small_tex.get_height() == 980)
	_check("mini map loaded", mini_tex != null and mini_tex.get_width() == 1700 and mini_tex.get_height() == 1959)
	if big_tex == null or mini_tex == null:
		quit(1)
		return
	var big: Image = big_tex.get_image()
	var mini: Image = mini_tex.get_image()
	if big.is_compressed():
		big.decompress()
	if mini.is_compressed():
		mini.decompress()

	# парк: зелёный газон внутри полигона OSM-парка, а не на улицах
	var park_pts: Array = data["parks"][0]["pts"]
	var min_x := float(bounds["min_x"])
	var max_x := float(bounds["max_x"])
	var min_z := float(bounds["min_z"])
	var max_z := float(bounds["max_z"])
	var in_park := 0
	var green_in_park := 0
	var green_outside := 0
	var outside_total := 0
	for iz in 40:
		for ix in 40:
			var wx := min_x + (max_x - min_x) * (float(ix) + 0.5) / 40.0
			var wz := min_z + (max_z - min_z) * (float(iz) + 0.5) / 40.0
			var is_inside := Geometry2D.is_point_in_polygon(Vector2(wx, wz), _to_poly(park_pts))
			if is_inside:
				in_park += 1
				if _is_green(_px(mini, wx, wz)):
					green_in_park += 1
			elif wz > 100.0 and wz < 430.0 and wx > -480.0 and wx < 420.0:
				outside_total += 1
				if _is_green(_px(mini, wx, wz)):
					green_outside += 1
	var park_ratio := float(green_in_park) / float(maxi(1, in_park))
	var out_ratio := float(green_outside) / float(maxi(1, outside_total))
	_check("park is green on mini map", park_ratio > 0.5, "ratio=" + str(snappedf(park_ratio, 0.01)) + " samples=" + str(in_park))
	_check("park greener than blocks around", park_ratio >= 0.85 and park_ratio > out_ratio + 0.1, "park=" + str(snappedf(park_ratio, 0.01)) + " around=" + str(snappedf(out_ratio, 0.01)))

	# вода: Уруп, старицы, пруд и озеро — синие на подложке мини-карты и на большой карте
	var water_pts := [
		["Уруп z=300", 792.0, 300.0], ["Уруп z=0", 672.0, 0.0], ["Уруп z=900", 790.0, 900.0],
		["старица z=574", 725.0, 574.0], ["старица z=470", 700.0, 470.0], ["пруд у парка", 509.0, 238.0],
		["озеро-старица", 272.0, -693.0],
	]
	for wp in water_pts:
		var c := _px(mini, float(wp[1]), float(wp[2]))
		_check("water " + str(wp[0]), _is_blue(c), "rgb=" + str(c.r8) + "," + str(c.g8) + "," + str(c.b8))
	var cu := _px(big, 792.0, 300.0)
	_check("water on big map", _is_blue(cu) or (cu.r + cu.g + cu.b > 0.25 and cu.b > cu.r), "rgb=" + str(cu.r8) + "," + str(cu.g8) + "," + str(cu.b8))

	# поля из world_ground.FIELD_RECTS — золотистые на своих местах
	var fields := [
		["подсолнухи юг", 613.0, 645.0], ["пшеница юг", 621.0, 895.0], ["пшеница север", 392.0, -300.0],
	]
	for f in fields:
		var cf := _px(mini, float(f[1]), float(f[2]))
		_check("field " + str(f[0]), _is_gold(cf), "rgb=" + str(cf.r8) + "," + str(cf.g8) + "," + str(cf.b8))
	# на месте старой ошибочной подписи «Поля подсолнухов» (верх карты) поля нет
	var wrong := _px(mini, 538.0, -880.0)
	_check("no fake field at old spot", not _is_gold(wrong), "rgb=" + str(wrong.r8) + "," + str(wrong.g8) + "," + str(wrong.b8))

	# большая карта: подписи вшиты (в зоне плашки парка иначе, чем на чистой подложке), мини — без них
	var pb := _px(big, 10.0, 207.0)
	var pm := _px(mini, 10.0, 207.0)
	_check("big map has park plate, mini is clean", pb.get_luminance() < 0.25 and pm.get_luminance() >= 0.1 or (not pb.is_equal_approx(pm)),
		"big=" + str(pb.r8) + "," + str(pb.g8) + "," + str(pb.b8) + " mini=" + str(pm.r8) + "," + str(pm.g8) + "," + str(pm.b8))

	# UiMinimap: мини-карта использует чистую подложку, большая карта — подробную с подписями
	var mm := UiMinimap.new()
	root.add_child(mm)
	mm.size = Vector2(232.0, 268.0)
	mm.setup(bounds, 190.0)
	_check("minimap uses mini texture", mm.tex != null and mm.tex.resource_path.ends_with("map_otradnaya_mini.png"), "path=" + (mm.tex.resource_path if mm.tex != null else "null"))
	mm.update_view(Vector3(-72.0, 0.1, 355.0), 0.0, [], "парк Японской софоры")
	_check("minimap area label set", mm.area_label == "парк Японской софоры")
	await process_frame
	await process_frame
	var big_map := UiMinimap.new()
	root.add_child(big_map)
	big_map.size = Vector2(540.0, 622.0)
	big_map.setup(bounds, 1200.0, "res://assets/ui/map_otradnaya.png")
	_check("big map uses detailed texture", big_map.tex != null and big_map.tex.resource_path.ends_with("map_otradnaya.png") and not big_map.tex.resource_path.ends_with("mini.png"), "path=" + (big_map.tex.resource_path if big_map.tex != null else "null"))
	big_map.update_view(Vector3(-72.0, 0.1, 355.0), 0.0, [], "парк Японской софоры")
	await process_frame
	_check("big map loads", big_map.half_span >= 400.0)
	print("MAP TEST done fails=", fails)
	quit(1 if fails > 0 else 0)


func _to_poly(pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(Vector2(float(p[0]), float(p[1])))
	return out
