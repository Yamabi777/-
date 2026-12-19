class_name UiMinimap
extends Control
## Мини-карта: фрагмент карты Отрадной вокруг игрока, метки зданий, машин и стрелка героя.

var tex: Texture2D
var bounds: Dictionary = {}
var half_span: float = 190.0
var center_world: Vector2 = Vector2.ZERO
var heading_yaw: float = 0.0
var markers: Array = []
var vehicles: Array = []
var show_grid: bool = true
var area_label: String = ""


func setup(b: Dictionary, span: float = 190.0, texture_path: String = "res://assets/ui/map_otradnaya_mini.png") -> void:
	bounds = b
	half_span = span
	tex = load(texture_path)
	if tex == null:
		tex = load("res://assets/ui/map_otradnaya_small.png")
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func update_view(world_pos: Vector3, yaw: float, vehicles_list: Array = [], area_name: String = "") -> void:
	center_world = Vector2(world_pos.x, world_pos.z)
	heading_yaw = yaw
	vehicles = vehicles_list
	area_label = area_name
	queue_redraw()


func world_to_map(wx: float, wz: float) -> Vector2:
	if bounds.is_empty():
		return Vector2.ZERO
	var min_x := float(bounds["min_x"])
	var max_x := float(bounds["max_x"])
	var min_z := float(bounds["min_z"])
	var max_z := float(bounds["max_z"])
	var tex_w := float(tex.get_width())
	var tex_h := float(tex.get_height())
	var span_x := (max_x - min_x) / (2.0 * half_span) * size.x
	var span_y := (max_z - min_z) / (2.0 * half_span) * size.x
	var u := (wx - min_x) / (max_x - min_x) * tex_w
	var v := (wz - min_z) / (max_z - min_z) * tex_h
	var kx := size.x / span_x
	var ky := size.y / span_y
	return Vector2(size.x * 0.5 + (u - tex_w * 0.5) * kx, size.y * 0.5 + (v - tex_h * 0.5) * ky)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.08, 0.09, 0.92), true)
	if tex == null or bounds.is_empty():
		return
	var min_x := float(bounds["min_x"])
	var max_x := float(bounds["max_x"])
	var min_z := float(bounds["min_z"])
	var max_z := float(bounds["max_z"])
	var tex_w := float(tex.get_width())
	var tex_h := float(tex.get_height())
	var full := half_span >= 400.0
	var half_w := half_span
	var half_h := half_span
	var cx := center_world.x
	var cz := center_world.y
	if full:
		draw_texture_rect(tex, Rect2(Vector2.ZERO, size), false, Color.WHITE)
		cx = (min_x + max_x) * 0.5
		cz = (min_z + max_z) * 0.5
		half_w = (max_x - min_x) * 0.5
		half_h = (max_z - min_z) * 0.5
	else:
		var aspect := float(size.y) / maxf(1.0, float(size.x))
		half_h = half_span * aspect
		cx = clampf(center_world.x, min_x + half_span * 0.5, max_x - half_span * 0.5)
		cz = clampf(center_world.y, min_z + half_h * 0.5, max_z - half_h * 0.5)
		var u0 := (cx - half_span - min_x) / (max_x - min_x) * tex_w
		var u1 := (cx + half_span - min_x) / (max_x - min_x) * tex_w
		var v0 := (cz - half_h - min_z) / (max_z - min_z) * tex_h
		var v1 := (cz + half_h - min_z) / (max_z - min_z) * tex_h
		draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), Rect2(u0, v0, u1 - u0, v1 - v0), Color(1.0, 1.0, 1.0, 1.0))

	# метки
	var font := ThemeDB.fallback_font
	for m in markers:
		if float(m.get("min_span", 0.0)) > half_span:
			continue
		var mp: Vector2 = m["pos"]
		var px := size.x * 0.5 + (mp.x - cx) / (2.0 * half_w) * size.x
		var py := size.y * 0.5 + (mp.y - cz) / (2.0 * half_h) * size.y
		if px < -12.0 or py < -12.0 or px > size.x + 12.0 or py > size.y + 12.0:
			continue
		var col: Color = m["color"]
		var rad := 4.5 if m.get("major", false) else 3.2
		draw_circle(Vector2(px, py), rad + 1.6, Color(0.03, 0.04, 0.05, 0.85))
		draw_circle(Vector2(px, py), rad, col)
		if half_span < 400.0 and m.get("major", false):
			var label: String = str(m["label"])
			draw_string(font, Vector2(px + 7.0, py + 4.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.98, 0.96, 0.88, 0.95))
			draw_string_outline(font, Vector2(px + 7.0, py + 4.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color(0.03, 0.04, 0.05, 0.9))

	# автомобили
	for v in vehicles:
		if not is_instance_valid(v):
			continue
		var vp: Vector3 = v.global_position
		var px := size.x * 0.5 + (vp.x - cx) / (2.0 * half_w) * size.x
		var py := size.y * 0.5 + (vp.z - cz) / (2.0 * half_h) * size.y
		if px < 0.0 or py < 0.0 or px > size.x or py > size.y:
			continue
		draw_circle(Vector2(px, py), 4.2, Color(0.05, 0.05, 0.05, 0.9))
		draw_circle(Vector2(px, py), 2.8, Color(1.0, 0.78, 0.25, 1.0))

	# стрелка игрока
	var ctr := Vector2(size.x * 0.5 + (center_world.x - cx) / (2.0 * half_w) * size.x, size.y * 0.5 + (center_world.y - cz) / (2.0 * half_h) * size.y)
	var fwd := Vector2(-sin(heading_yaw), -cos(heading_yaw))
	var right := Vector2(-fwd.y, fwd.x)
	var scl := 1.0 if not full else 1.4
	var tip := ctr + fwd * 9.5 * scl
	var bl := ctr - fwd * 6.0 * scl + right * 5.6 * scl
	var br := ctr - fwd * 6.0 * scl - right * 5.6 * scl
	var tail := ctr - fwd * 3.2 * scl
	draw_colored_polygon(PackedVector2Array([tip, bl, tail, br]), Color(0.08, 0.08, 0.10, 0.95))
	draw_polyline(PackedVector2Array([tip, bl, tail, br, tip]), Color(1.0, 0.94, 0.74), 2.0 * scl, true)
	var itip := ctr + fwd * 6.3 * scl
	var ibl := ctr - fwd * 3.6 * scl + right * 3.4 * scl
	var ibr := ctr - fwd * 3.6 * scl - right * 3.4 * scl
	draw_colored_polygon(PackedVector2Array([itip, ibl, ibr]), Color(1.0, 0.84, 0.34, 1.0))

	# рамка и север
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.86, 0.80, 0.62, 0.85), false, 2.0)
	if not full:
		draw_string(font, Vector2(size.x - 18.0, 18.0), "С", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.96, 0.93, 0.82))
		draw_string_outline(font, Vector2(size.x - 18.0, 18.0), "С", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 3, Color(0.03, 0.04, 0.05, 0.9))
		# плашка с названием места, где сейчас герой (парк, река Уруп, улица…)
		if area_label != "":
			var txt := area_label.substr(0, 1).to_upper() + area_label.substr(1)
			var ts := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
			var pw := minf(ts.x + 16.0, size.x - 16.0)
			var ph := 22.0
			var pr := Rect2(8.0, size.y - ph - 8.0, pw, ph)
			draw_rect(pr, Color(0.05, 0.07, 0.08, 0.84), true)
			draw_rect(pr, Color(0.86, 0.80, 0.62, 0.8), false, 1.5)
			draw_string(font, Vector2(pr.position.x + 8.0, pr.position.y + 15.5), txt, HORIZONTAL_ALIGNMENT_LEFT, pw - 12.0, 12, Color(0.96, 0.92, 0.80, 0.98))
