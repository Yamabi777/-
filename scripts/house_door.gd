class_name HouseDoor
extends Node3D
## Распашная дверь с анимацией, звуком и коллизией. Входная точка — петля двери.

var title: String = "Дверь"
var is_open: bool = false
var swing_angle: float = -1.82
var swing_holder: Node3D
var panel_mesh: MeshInstance3D
var body: StaticBody3D
var _tween: Tween
var duration: float = 0.55
var door_color: Color = Color(0.32, 0.22, 0.15)
var leaf_width: float = 1.0


func setup(width: float, height: float, door_title: String, color: Color, open_angle: float, trans: Transform3D) -> void:
	title = door_title
	leaf_width = width
	swing_angle = open_angle
	door_color = color
	transform = trans
	name = "Door_%d" % absi(door_title.hash() % 100000)
	swing_holder = Node3D.new()
	swing_holder.name = "Swing"
	add_child(swing_holder)
	var mb := MeshBatch.new()
	var mat: Material = MatLib.local_material("wood", door_color, 1.8, 0.86)
	var mat_dark: Material = MatLib.local_material("wood", door_color.darkened(0.25), 1.8, 0.86)
	var trim: Material = MatLib.flat_material(door_color.lightened(0.22), 0.72)
	var metal: Material = MatLib.flat_material(Color(0.72, 0.58, 0.24), 0.30, 0.84)
	var hx := width * 0.5
	var cy := height * 0.5 + 0.01
	mb.add_box(Vector3(hx, cy, 0.0), Vector3(width - 0.02, height - 0.02, 0.07), mat)
	# филёнки с обеих сторон
	for zs in [0.044, -0.044]:
		mb.add_box(Vector3(hx, height * 0.72, zs), Vector3(width * 0.66, height * 0.28, 0.026), trim)
		mb.add_box(Vector3(hx, height * 0.31, zs), Vector3(width * 0.66, height * 0.32, 0.026), trim)
		mb.add_box(Vector3(hx, height * 0.50, zs), Vector3(width * 0.72, 0.035, 0.030), mat_dark)
	# ручки с обеих сторон
	for zs in [0.075, -0.075]:
		mb.add_box(Vector3(width - 0.125, height * 0.50, zs), Vector3(0.14, 0.035, 0.035), metal)
		mb.add_box(Vector3(width - 0.165, height * 0.50, zs * 1.20), Vector3(0.055, 0.13, 0.045), metal)
	# нижняя накладка
	mb.add_box(Vector3(hx, 0.14, 0.040), Vector3(width * 0.88, 0.18, 0.024), mat_dark)
	panel_mesh = MeshInstance3D.new()
	panel_mesh.name = "DoorLeaf"
	panel_mesh.mesh = mb.commit_mesh()
	swing_holder.add_child(panel_mesh)
	body = StaticBody3D.new()
	body.name = "DoorCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	swing_holder.add_child(body)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, height, 0.14)
	cs.shape = box
	cs.position = Vector3(hx, cy, 0.0)
	body.add_child(cs)
	add_to_group("doors")


func open_door() -> void:
	if is_open:
		return
	is_open = true
	_swing(swing_angle)
	Sfx.play_3d(self, "door_open", Vector3.ZERO, -5.0, randf_range(0.92, 1.08), 28.0)


func close_door() -> void:
	if not is_open:
		return
	is_open = false
	_swing(0.0)
	Sfx.play_3d(self, "door_close", Vector3.ZERO, -4.0, randf_range(0.94, 1.06), 28.0)


func toggle() -> void:
	if is_open:
		close_door()
	else:
		open_door()


func _swing(target: float) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(swing_holder, "rotation:y", target, duration)


func get_prompt() -> String:
	return "%s — %s" % [title, "закрыть" if is_open else "открыть"]


func get_interact_point() -> Vector3:
	return global_transform * Vector3(leaf_width * 0.5, 1.0, 0.0)
