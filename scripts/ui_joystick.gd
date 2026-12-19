class_name UiJoystick
extends Control
## Виртуальный джойстик для тачскрина и мыши. Значение в диапазоне [-1, 1] по обеим осям.

var value: Vector2 = Vector2.ZERO
var active: bool = false
var knob_radius: float = 30.0
var base_radius: float = 68.0
var max_travel: float = 52.0
var _touch_idx: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(164.0, 164.0)
	size = Vector2(164.0, 164.0)


func reset() -> void:
	value = Vector2.ZERO
	active = false
	_touch_idx = -1
	queue_redraw()


func _update_from_pos(local_pos: Vector2) -> void:
	var ctr := size * 0.5
	var off := local_pos - ctr
	if off.length() > max_travel:
		off = off.normalized() * max_travel
	value = off / max_travel
	active = true
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				active = true
				_update_from_pos(mb.position)
			else:
				reset()
			accept_event()
	elif event is InputEventMouseMotion and active:
		var mm := event as InputEventMouseMotion
		_update_from_pos(mm.position)
		accept_event()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and not active:
			_touch_idx = st.index
			active = true
			_update_from_pos(st.position)
			accept_event()
		elif not st.pressed and st.index == _touch_idx:
			reset()
			accept_event()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _touch_idx and active:
			_update_from_pos(sd.position)
			accept_event()


func _draw() -> void:
	var ctr := size * 0.5
	draw_circle(ctr, base_radius, Color(0.06, 0.08, 0.09, 0.34))
	draw_arc(ctr, base_radius, 0.0, TAU, 48, Color(0.90, 0.85, 0.70, 0.55), 2.5, true)
	draw_arc(ctr, base_radius * 0.55, 0.0, TAU, 36, Color(0.90, 0.85, 0.70, 0.22), 1.5, true)
	for i in 4:
		var a := float(i) * PI * 0.5
		var dir := Vector2(cos(a), sin(a))
		draw_line(ctr + dir * (base_radius - 12.0), ctr + dir * (base_radius - 5.0), Color(0.90, 0.85, 0.70, 0.7), 2.0, true)
	var knob := ctr + value * max_travel
	draw_circle(knob + Vector2(0, 3), knob_radius, Color(0.0, 0.0, 0.0, 0.28))
	draw_circle(knob, knob_radius, Color(0.90, 0.80, 0.54, 0.88) if active else Color(0.78, 0.76, 0.68, 0.72))
	draw_arc(knob, knob_radius, 0.0, TAU, 32, Color(1.0, 0.96, 0.86, 0.9), 2.0, true)
	draw_circle(knob, knob_radius * 0.28, Color(0.25, 0.22, 0.16, 0.55))
