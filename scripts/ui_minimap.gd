class_name UiMinimap
extends Control
## Мини-карта и большая интерактивная карта (M) в стиле GTA 5:
## чёткие иконки мест, карточка объекта при клике, пользовательская метка и линия GPS-маршрута.

signal marker_selected(marker: Dictionary, dist_m: int)
signal waypoint_updated(active: bool, world_pos: Vector2, label: String)
signal waypoint_arrived(label: String)

const GPS_COLOR := Color(0.76, 0.42, 1.0, 0.96)
const GPS_OUTLINE := Color(0.14, 0.05, 0.24, 0.92)

var tex: Texture2D
var bounds: Dictionary = {}
var half_span: float = 190.0
var center_world: Vector2 = Vector2.ZERO
var heading_yaw: float = 0.0
var markers: Array = []
var vehicles: Array = []
var show_grid: bool = true
var area_label: String = ""
var interactive: bool = false
var selected_idx: int = -1

# Общая GPS-метка между миникартой и большой картой
static var waypoint_active: bool = false
static var waypoint_pos: Vector2 = Vector2.ZERO
static var waypoint_label: String = ""

var _view_cx: float = 0.0
var _view_cz: float = 0.0
var _view_hw: float = 190.0
var _view_hh: float = 190.0


func setup(b: Dictionary, span: float = 190.0, texture_path: String = "res://assets/ui/map_otradnaya_mini.png", is_interactive: bool = false) -> void:
	bounds = b
	half_span = span
	interactive = is_interactive
	tex = load(texture_path)
	if tex == null:
		tex = load("res://assets/ui/map_otradnaya_small.png")
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	if interactive:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func set_waypoint(world_pos: Vector2, label: String = "Метка на карте") -> void:
	waypoint_active = true
	waypoint_pos = world_pos
	waypoint_label = label
	waypoint_updated.emit(true, world_pos, label)
	queue_redraw()


func clear_waypoint() -> void:
	waypoint_active = false
	waypoint_label = ""
	waypoint_updated.emit(false, Vector2.ZERO, "")
	queue_redraw()


func update_view(world_pos: Vector3, yaw: float, vehicles_list: Array = [], area_name: String = "") -> void:
	center_world = Vector2(world_pos.x, world_pos.z)
	heading_yaw = yaw
	vehicles = vehicles_list
	area_label = area_name
	# Автоматическое снятие метки при прибытии
	if not interactive and waypoint_active:
		if center_world.distance_to(waypoint_pos) < 14.0:
			var lbl := waypoint_label
			waypoint_active = false
			waypoint_label = ""
			waypoint_arrived.emit(lbl)
	queue_redraw()


func _world_to_px(wx: float, wz: float) -> Vector2:
	var px := size.x * 0.5 + (wx - _view_cx) / (2.0 * _view_hw) * size.x
	var py := size.y * 0.5 + (wz - _view_cz) / (2.0 * _view_hh) * size.y
	return Vector2(px, py)


func _px_to_world(p: Vector2) -> Vector2:
	var wx := _view_cx + (p.x - size.x * 0.5) / maxf(1.0, size.x) * (2.0 * _view_hw)
	var wz := _view_cz + (p.y - size.y * 0.5) / maxf(1.0, size.y) * (2.0 * _view_hh)
	return Vector2(wx, wz)


func _gui_input(event: InputEvent) -> void:
	if not interactive or bounds.is_empty():
		return
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		var lp := mb.position
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			clear_waypoint()
			accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			# Проверяем клик по иконке места
			var best_i := -1
			var best_d := 16.0
			for i in markers.size():
				var m: Dictionary = markers[i]
				if float(m.get("min_span", 0.0)) > half_span:
					continue
				var mp: Vector2 = m["pos"]
				var sp := _world_to_px(mp.x, mp.y)
				var dd := sp.distance_to(lp)
				if dd < best_d:
					best_d = dd
					best_i = i
			if best_i >= 0:
				selected_idx = best_i
				var m_sel: Dictionary = markers[best_i]
				var dist_m := int(round(center_world.distance_to(m_sel["pos"])))
				marker_selected.emit(m_sel, dist_m)
				queue_redraw()
			else:
				selected_idx = -1
				var wp := _px_to_world(lp)
				set_waypoint(wp, "Метка на карте")
			accept_event()


func _draw_icon(pos: Vector2, icon: String, col: Color, r: float, is_major: bool) -> void:
	# Тёмный круг-подложка + цветной ободок как в GTA 5
	draw_circle(pos, r + 2.2, Color(0.04, 0.05, 0.07, 0.92))
	draw_circle(pos, r, col)
	var ink := Color(0.99, 0.98, 0.95, 0.98)
	var dark := Color(0.06, 0.07, 0.09, 0.95)
	match icon:
		"hospital":
			var a := r * 0.62
			var b := r * 0.24
			draw_rect(Rect2(pos.x - b, pos.y - a, b * 2.0, a * 2.0), ink, true)
			draw_rect(Rect2(pos.x - a, pos.y - b, a * 2.0, b * 2.0), ink, true)
		"pharmacy":
			var a := r * 0.58
			var b := r * 0.22
			draw_rect(Rect2(pos.x - b, pos.y - a, b * 2.0, a * 2.0), ink, true)
			draw_rect(Rect2(pos.x - a, pos.y - b, a * 2.0, b * 2.0), ink, true)
		"church":
			var a := r * 0.62
			draw_line(pos + Vector2(0, -a), pos + Vector2(0, a), dark, 2.0)
			draw_line(pos + Vector2(-a * 0.65, -a * 0.25), pos + Vector2(a * 0.65, -a * 0.25), dark, 2.0)
		"store":
			var s := r * 0.52
			draw_rect(Rect2(pos.x - s, pos.y - s * 0.6, s * 2.0, s * 1.4), dark, true)
			draw_arc(pos + Vector2(0, -s * 0.6), s * 0.55, PI, TAU, 8, dark, 1.6)
		"cinema", "rdk":
			draw_colored_polygon(PackedVector2Array([pos + Vector2(-r * 0.35, -r * 0.5), pos + Vector2(r * 0.55, 0), pos + Vector2(-r * 0.35, r * 0.5)]), ink)
		"post":
			var s := r * 0.55
			draw_rect(Rect2(pos.x - s, pos.y - s * 0.65, s * 2.0, s * 1.3), ink, false, 1.4)
			draw_line(pos + Vector2(-s, -s * 0.6), pos + Vector2(0, s * 0.15), ink, 1.4)
			draw_line(pos + Vector2(s, -s * 0.6), pos + Vector2(0, s * 0.15), ink, 1.4)
		"bank":
			var s := r * 0.50
			draw_rect(Rect2(pos.x - s, pos.y - s, s * 2.0, s * 2.0), ink, false, 1.5)
			draw_circle(pos, r * 0.22, ink)
		"school":
			draw_colored_polygon(PackedVector2Array([pos + Vector2(0, -r * 0.62), pos + Vector2(r * 0.62, 0), pos + Vector2(0, r * 0.62), pos + Vector2(-r * 0.62, 0)]), ink)
		"cafe":
			var s := r * 0.45
			draw_rect(Rect2(pos.x - s, pos.y - s * 0.4, s * 1.6, s * 1.1), ink, true)
		"memorial":
			draw_colored_polygon(PackedVector2Array([pos + Vector2(0, -r * 0.68), pos + Vector2(r * 0.42, r * 0.18), pos + Vector2(0, r * 0.55), pos + Vector2(-r * 0.42, r * 0.18)]), ink)
		"secret":
			draw_string(ThemeDB.fallback_font, pos + Vector2(-3.5, 4.2), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, dark)
		_:
			if is_major:
				draw_circle(pos, r * 0.34, ink)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.07, 0.08, 0.95), true)
	if tex == null or bounds.is_empty():
		return
	var min_x := float(bounds["min_x"])
	var max_x := float(bounds["max_x"])
	var min_z := float(bounds["min_z"])
	var max_z := float(bounds["max_z"])
	var tex_w := float(tex.get_width())
	var tex_h := float(tex.get_height())
	var full := half_span >= 400.0
	_view_hw = half_span
	_view_hh = half_span
	_view_cx = center_world.x
	_view_cz = center_world.y
	if full:
		draw_texture_rect(tex, Rect2(Vector2.ZERO, size), false, Color.WHITE)
		_view_cx = (min_x + max_x) * 0.5
		_view_cz = (min_z + max_z) * 0.5
		_view_hw = (max_x - min_x) * 0.5
		_view_hh = (max_z - min_z) * 0.5
	else:
		var aspect := float(size.y) / maxf(1.0, float(size.x))
		_view_hh = half_span * aspect
		_view_cx = clampf(center_world.x, min_x + half_span * 0.5, max_x - half_span * 0.5)
		_view_cz = clampf(center_world.y, min_z + _view_hh * 0.5, max_z - _view_hh * 0.5)
		var u0 := (_view_cx - half_span - min_x) / (max_x - min_x) * tex_w
		var u1 := (_view_cx + half_span - min_x) / (max_x - min_x) * tex_w
		var v0 := (_view_cz - _view_hh - min_z) / (max_z - min_z) * tex_h
		var v1 := (_view_cz + _view_hh - min_z) / (max_z - min_z) * tex_h
		draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), Rect2(u0, v0, u1 - u0, v1 - v0), Color(0.95, 0.96, 0.94, 1.0))

	# --- Линия GPS-маршрута к метке (как в GTA 5) ---
	if waypoint_active:
		var p_start := _world_to_px(center_world.x, center_world.y)
		var p_end := _world_to_px(waypoint_pos.x, waypoint_pos.y)
		draw_line(p_start, p_end, GPS_OUTLINE, 6.0 if full else 5.0, true)
		draw_line(p_start, p_end, GPS_COLOR, 3.0 if full else 2.6, true)

	# --- Иконки мест ---
	var font := ThemeDB.fallback_font
	for i in markers.size():
		var m: Dictionary = markers[i]
		if float(m.get("min_span", 0.0)) > half_span:
			continue
		var mp: Vector2 = m["pos"]
		var sp := _world_to_px(mp.x, mp.y)
		if sp.x < -14.0 or sp.y < -14.0 or sp.x > size.x + 14.0 or sp.y > size.y + 14.0:
			continue
		var col: Color = m["color"]
		var is_major := bool(m.get("major", false))
		var icon := String(m.get("icon", ""))
		var rad := (8.5 if is_major else 6.5) if full else (6.5 if is_major else 5.0)
		if full and i == selected_idx:
			draw_circle(sp, rad + 6.0, Color(1.0, 0.86, 0.34, 0.45))
			draw_arc(sp, rad + 5.5, 0.0, TAU, 24, Color(1.0, 0.88, 0.40, 0.95), 2.0)
		_draw_icon(sp, icon, col, rad, is_major)
		# На миникарте без шума — только короткие подписи важных мест рядом; на большой карте — подпись при выборе
		if full and i == selected_idx:
			var label: String = str(m["label"])
			draw_string_outline(font, sp + Vector2(rad + 6.0, 4.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0.03, 0.04, 0.05, 0.95))
			draw_string(font, sp + Vector2(rad + 6.0, 4.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.94, 0.72))

	# --- Автомобили ---
	for v in vehicles:
		if not is_instance_valid(v):
			continue
		var vp: Vector3 = v.global_position
		var sp := _world_to_px(vp.x, vp.z)
		if sp.x < 0.0 or sp.y < 0.0 or sp.x > size.x or sp.y > size.y:
			continue
		draw_circle(sp, 4.2, Color(0.05, 0.05, 0.05, 0.9))
		draw_circle(sp, 2.8, Color(1.0, 0.78, 0.25, 1.0))

	# --- Пользовательская GPS-метка (фиолетовый пин) ---
	if waypoint_active:
		var wp_px := _world_to_px(waypoint_pos.x, waypoint_pos.y)
		var clamped := Vector2(clampf(wp_px.x, 12.0, size.x - 12.0), clampf(wp_px.y, 12.0, size.y - 12.0))
		var pin_r := 8.5 if full else 7.0
		draw_circle(clamped, pin_r + 2.5, GPS_OUTLINE)
		draw_circle(clamped, pin_r, GPS_COLOR)
		draw_circle(clamped, pin_r * 0.42, Color(0.99, 0.98, 1.0))

	# --- Стрелка игрока ---
	var ctr := _world_to_px(center_world.x, center_world.y)
	var fwd := Vector2(-sin(heading_yaw), -cos(heading_yaw))
	var right := Vector2(-fwd.y, fwd.x)
	var scl := 1.05 if not full else 1.45
	var tip := ctr + fwd * 9.5 * scl
	var bl := ctr - fwd * 6.0 * scl + right * 5.6 * scl
	var br := ctr - fwd * 6.0 * scl - right * 5.6 * scl
	var tail := ctr - fwd * 3.2 * scl
	draw_colored_polygon(PackedVector2Array([tip, bl, tail, br]), Color(0.08, 0.08, 0.10, 0.95))
	draw_polyline(PackedVector2Array([tip, bl, tail, br, tip]), Color(1.0, 0.94, 0.74), 2.0 * scl, true)
	draw_colored_polygon(PackedVector2Array([ctr + fwd * 6.3 * scl, ctr - fwd * 3.6 * scl + right * 3.4 * scl, ctr - fwd * 3.6 * scl - right * 3.4 * scl]), Color(1.0, 0.84, 0.34, 1.0))

	# --- Рамка, Север и плашка локации / GPS ---
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.86, 0.80, 0.62, 0.88), false, 2.0)
	if not full:
		draw_circle(Vector2(size.x - 14.0, 14.0), 10.0, Color(0.05, 0.07, 0.09, 0.88))
		draw_string(font, Vector2(size.x - 18.5, 18.5), "С", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.90, 0.54))
		var bottom_txt := ""
		if waypoint_active:
			var dist_m := int(round(center_world.distance_to(waypoint_pos)))
			bottom_txt = "GPS · %d м" % dist_m
		elif area_label != "":
			bottom_txt = area_label.substr(0, 1).to_upper() + area_label.substr(1)
		if bottom_txt != "":
			var ts := font.get_string_size(bottom_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
			var pw := minf(ts.x + 16.0, size.x - 16.0)
			var ph := 22.0
			var pr := Rect2(8.0, size.y - ph - 8.0, pw, ph)
			draw_rect(pr, Color(0.05, 0.07, 0.08, 0.88), true)
			draw_rect(pr, GPS_COLOR if waypoint_active else Color(0.86, 0.80, 0.62, 0.82), false, 1.5)
			draw_string(font, Vector2(pr.position.x + 8.0, pr.position.y + 15.5), bottom_txt, HORIZONTAL_ALIGNMENT_LEFT, pw - 12.0, 12, Color(0.98, 0.96, 0.90))
