class_name UiRadialMenu
extends Control
## Радиальное меню эмоций: 8 секторов, выбор мышью, клавишами 1–8, стиком геймпада или тачем.

signal emotion_chosen(emotion: String)
signal menu_closed

const ITEMS := ["joy", "sad", "angry", "surprise", "laugh", "greet", "dance", "bow", "vibe"]
const NAMES := {
	"joy": "Радость", "sad": "Грусть", "angry": "Злость", "surprise": "Удивление",
	"laugh": "Смех", "greet": "Привет", "dance": "Танец", "bow": "Поклон", "vibe": "Тренд",
}
const NUM_KEYS := ["1", "2", "3", "4", "5", "6", "7", "8", "9"]
const KEYCODES := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9]

var is_open: bool = false
var hover_idx: int = -1
var textures: Dictionary = {}
var _anim: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	for e in ITEMS:
		var p := "res://assets/textures/emotions/bubble_%s.png" % e
		if ResourceLoader.exists(p):
			textures[e] = load(p)


func is_modal_open() -> bool:
	return is_open


func open_menu() -> void:
	if is_open:
		return
	is_open = true
	visible = true
	hover_idx = -1
	_anim = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	queue_redraw()


func close_menu(silent: bool = true) -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	hover_idx = -1
	if not silent:
		menu_closed.emit()


func _block_hud_input() -> void:
	var h := get_tree().get_first_node_in_group("hud")
	if h != null and h.has_method("block_input_this_frame"):
		h.call("block_input_this_frame")


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		for i in ITEMS.size():
			if kc == KEYCODES[i]:
				_block_hud_input()
				_choose(i)
				get_viewport().set_input_as_handled()
				return
		if kc == KEY_ESCAPE or event.is_action_pressed("emote_menu"):
			_block_hud_input()
			_cancel()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_block_hud_input()
			if hover_idx >= 0:
				_choose(hover_idx)
			else:
				_cancel()
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_block_hud_input()
			_cancel()
			get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed:
		var jb := event as InputEventJoypadButton
		if jb.button_index == JOY_BUTTON_B:
			_block_hud_input()
			_cancel()
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not is_open:
		return
	_anim += delta
	var vec := Vector2.ZERO
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if stick.length() > 0.35:
		vec = stick
	else:
		var ctr := size * 0.5
		var mp := get_local_mouse_position()
		vec = mp - ctr
		if vec.length() < 34.0:
			vec = Vector2.ZERO
	if vec.length() > 0.1:
		var ang := atan2(vec.y, vec.x)
		var n := ITEMS.size()
		var step := TAU / float(n)
		var rel := fposmod(ang + PI * 0.5 + TAU, TAU)
		hover_idx = int(floor((rel + step * 0.5) / step)) % n
	else:
		hover_idx = -1
	queue_redraw()


func _choose(idx: int) -> void:
	if idx < 0 or idx >= ITEMS.size():
		return
	var em: String = ITEMS[idx]
	close_menu(true)
	emotion_chosen.emit(em)


func _cancel() -> void:
	close_menu(false)


func _draw_string_centered(font: Font, text: String, center: Vector2, fs: int, color: Color, outline: int = 0) -> void:
	var sz := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var pos := Vector2(center.x - sz.x * 0.5, center.y + sz.y * 0.3)
	if outline > 0:
		draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, outline, Color(0.03, 0.04, 0.05, 0.9))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)


func _draw() -> void:
	if not is_open:
		return
	var font := ThemeDB.fallback_font
	var ctr := size * 0.5
	var appear := clampf(_anim / 0.16, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.04, 0.45 * appear), true)
	draw_circle(ctr, 228.0, Color(0.06, 0.075, 0.085, 0.86 * appear))
	draw_arc(ctr, 226.0, 0.0, TAU, 72, Color(0.86, 0.80, 0.62, 0.9), 3.0, true)
	draw_arc(ctr, 76.0, 0.0, TAU, 48, Color(0.86, 0.80, 0.62, 0.45), 2.0, true)
	_draw_string_centered(font, "ЭМОЦИИ", ctr + Vector2(0, -24), 19, Color(0.98, 0.93, 0.80), 0)
	if hover_idx >= 0:
		_draw_string_centered(font, str(NAMES[ITEMS[hover_idx]]), ctr + Vector2(0, 4), 17, Color(1.0, 0.82, 0.38), 0)
	else:
		_draw_string_centered(font, "выберите", ctr + Vector2(0, 4), 14, Color(0.80, 0.80, 0.74, 0.9), 0)
	_draw_string_centered(font, "1–9 · клик · стик", ctr + Vector2(0, 32), 11, Color(0.70, 0.72, 0.70, 0.9), 0)

	var step := TAU / float(ITEMS.size())
	for i in ITEMS.size():
		var ang := -PI * 0.5 + float(i) * step
		var pos := ctr + Vector2(cos(ang), sin(ang)) * 146.0
		var em: String = ITEMS[i]
		var hov := i == hover_idx
		var rad := 46.0 if hov else 41.0
		draw_circle(pos, rad * appear + 2.0, Color(0.85, 0.77, 0.56, 0.95) if hov else Color(0.82, 0.78, 0.68, 0.55))
		draw_circle(pos, (rad - 2.0) * appear, Color(0.20, 0.24, 0.26, 0.96) if hov else Color(0.11, 0.14, 0.16, 0.94))
		if textures.has(em):
			var sz := 58.0 if hov else 50.0
			draw_texture_rect(textures[em], Rect2(pos - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), false, Color(1, 1, 1, 1.0 if hov else 0.9))
		# номер
		var badge := pos + Vector2(-32.0, -32.0)
		draw_circle(badge, 12.0, Color(0.08, 0.09, 0.10, 0.95))
		draw_arc(badge, 12.0, 0.0, TAU, 20, Color(0.86, 0.80, 0.62, 0.9), 1.5, true)
		_draw_string_centered(font, NUM_KEYS[i], badge + Vector2(0, 1), 14, Color(0.98, 0.94, 0.82))
		# название
		var name_y := pos + Vector2(0, rad + 18.0)
		_draw_string_centered(font, str(NAMES[em]), name_y, 14, Color(1.0, 0.86, 0.42) if hov else Color(0.96, 0.93, 0.84), 4)
