class_name Animal
extends CharacterBody3D
## Домашние животные станицы: куры, коровы, собаки. Процедурные меши и простое блуждание по двору.

var world: WorldBuilder
var kind: String = "chicken"
var home: Vector3 = Vector3.ZERO
var roam_radius: float = 10.0
var move_speed: float = 1.0
var visual: Node3D
var legs: Array = []
var tail_node: Node3D
var head_node: Node3D
var rng: RandomNumberGenerator
var target: Vector3 = Vector3.ZERO
var state: String = "idle"
var idle_timer: float = 1.0
var phase: float = 0.0
var sound_timer: float = 4.0
var leg_amp: float = 0.45
var leg_freq: float = 12.0
var sound_name: String = ""
var sound_count: int = 1
var sound_volume: float = -9.0
var _stuck_check: float = 0.0
var _last_pos: Vector3 = Vector3.ZERO


func setup(w: WorldBuilder, kind_name: String, pos: Vector3, roam: float, seed_val: int) -> void:
	world = w
	kind = kind_name
	home = pos
	roam_radius = roam
	name = "Animal_%s_%d" % [kind, seed_val]
	rng = RandomNumberGenerator.new()
	rng.seed = seed_val * 104729 + 7
	collision_layer = 8
	collision_mask = 1
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.3
	visual = Node3D.new()
	visual.name = "Visual"
	add_child(visual)
	match kind:
		"cow":
			_build_cow()
			move_speed = 0.52
			leg_amp = 0.20
			leg_freq = 4.5
			sound_name = "cow_0"
			sound_count = 1
			sound_volume = -7.0
		"dog":
			_build_dog()
			move_speed = 1.9
			leg_amp = 0.55
			leg_freq = 16.0
			sound_name = "dog"
			sound_count = 2
			sound_volume = -6.0
		_:
			_build_chicken()
			move_speed = 0.85
			leg_amp = 0.6
			leg_freq = 18.0
			sound_name = "chicken"
			sound_count = 3
			sound_volume = -10.0
	global_position = pos + Vector3(0.0, 0.05, 0.0)
	idle_timer = rng.randf_range(0.5, 4.0)
	sound_timer = rng.randf_range(2.0, 9.0)
	visual.rotation.y = rng.randf_range(-PI, PI)
	_last_pos = global_position
	set_physics_process(true)


# ---------- части тела ----------

func _sphere(parent: Node3D, dims: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 14
	mesh.rings = 8
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = dims
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


func _box(parent: Node3D, dims: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dims
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


func _cyl(parent: Node3D, r_bottom: float, r_top: float, height: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, segs: int = 10) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = r_bottom
	mesh.top_radius = r_top
	mesh.height = height
	mesh.radial_segments = segs
	mesh.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


func _add_leg(pivot_pos: Vector3, r: float, h: float, mat: Material, foot_mat: Material, foot_size: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pivot_pos
	visual.add_child(pivot)
	_cyl(pivot, r, r * 0.85, h, Vector3(0.0, -h * 0.5, 0.0), mat, Vector3.ZERO, 8)
	_box(pivot, foot_size, Vector3(0.0, -h - foot_size.y * 0.5 + 0.005, -foot_size.z * 0.18), foot_mat)
	legs.append(pivot)
	return pivot


# ---------- курица ----------

func _build_chicken() -> void:
	var breed := rng.randi() % 3
	var feather: Material
	var feather_light: Material
	if breed == 0:
		feather = MatLib.flat_material(Color(0.62, 0.42, 0.23), 0.9)
		feather_light = MatLib.flat_material(Color(0.74, 0.54, 0.32), 0.9)
	elif breed == 1:
		feather = MatLib.flat_material(Color(0.90, 0.87, 0.80), 0.9)
		feather_light = MatLib.flat_material(Color(0.96, 0.94, 0.89), 0.9)
	else:
		feather = MatLib.flat_material(Color(0.30, 0.23, 0.18), 0.9)
		feather_light = MatLib.flat_material(Color(0.46, 0.34, 0.24), 0.9)
	var beak_mat := MatLib.flat_material(Color(0.93, 0.66, 0.16), 0.6)
	var comb_mat := MatLib.flat_material(Color(0.78, 0.12, 0.10), 0.65)
	var leg_mat := MatLib.flat_material(Color(0.88, 0.62, 0.22), 0.7)
	var eye_mat := MatLib.flat_material(Color(0.03, 0.03, 0.03), 0.25)

	_add_leg(Vector3(-0.055, 0.21, 0.0), 0.014, 0.19, leg_mat, leg_mat, Vector3(0.055, 0.018, 0.09))
	_add_leg(Vector3(0.055, 0.21, 0.0), 0.014, 0.19, leg_mat, leg_mat, Vector3(0.055, 0.018, 0.09))

	_sphere(visual, Vector3(0.25, 0.27, 0.38), Vector3(0.0, 0.32, 0.0), feather)
	_sphere(visual, Vector3(0.20, 0.22, 0.22), Vector3(0.0, 0.31, -0.10), feather_light)
	_sphere(visual, Vector3(0.065, 0.18, 0.26), Vector3(-0.115, 0.33, 0.02), feather_light, Vector3(0, 0, -8))
	_sphere(visual, Vector3(0.065, 0.18, 0.26), Vector3(0.115, 0.33, 0.02), feather_light, Vector3(0, 0, 8))

	head_node = Node3D.new()
	head_node.position = Vector3(0.0, 0.45, -0.15)
	visual.add_child(head_node)
	_sphere(head_node, Vector3(0.14, 0.15, 0.15), Vector3.ZERO, feather)
	_box(head_node, Vector3(0.028, 0.065, 0.105), Vector3(0.0, 0.095, 0.0), comb_mat)
	_box(head_node, Vector3(0.026, 0.04, 0.05), Vector3(0.0, 0.075, -0.045), comb_mat)
	_cyl(head_node, 0.030, 0.0, 0.075, Vector3(0.0, 0.005, -0.108), beak_mat, Vector3(-90, 0, 0), 8)
	_sphere(head_node, Vector3(0.036, 0.052, 0.036), Vector3(0.0, -0.05, -0.07), comb_mat)
	_sphere(head_node, Vector3(0.024, 0.024, 0.024), Vector3(-0.058, 0.035, -0.055), eye_mat)
	_sphere(head_node, Vector3(0.024, 0.024, 0.024), Vector3(0.058, 0.035, -0.055), eye_mat)

	tail_node = Node3D.new()
	tail_node.position = Vector3(0.0, 0.43, 0.17)
	visual.add_child(tail_node)
	_box(tail_node, Vector3(0.035, 0.20, 0.09), Vector3(0.0, 0.07, 0.03), feather, Vector3(32, 0, 0))
	_box(tail_node, Vector3(0.03, 0.17, 0.08), Vector3(-0.035, 0.05, 0.03), feather_light, Vector3(38, 0, -16))
	_box(tail_node, Vector3(0.03, 0.17, 0.08), Vector3(0.035, 0.05, 0.03), feather_light, Vector3(38, 0, 16))

	var shape := CapsuleShape3D.new()
	shape.radius = 0.16
	shape.height = 0.5
	var cs := CollisionShape3D.new()
	cs.name = "BodyShape"
	cs.shape = shape
	cs.position = Vector3(0.0, 0.3, 0.0)
	add_child(cs)


# ---------- корова ----------

func _build_cow() -> void:
	var brown := rng.randf() < 0.55
	var base_col := Color(0.42, 0.26, 0.15) if brown else Color(0.89, 0.85, 0.76)
	var patch_col := Color(0.92, 0.88, 0.80) if brown else Color(0.28, 0.17, 0.10)
	var base: Material = MatLib.flat_material(base_col, 0.88)
	var patch: Material = MatLib.flat_material(patch_col, 0.88)
	var muzzle: Material = MatLib.flat_material(Color(0.76, 0.56, 0.52), 0.7)
	var dark: Material = MatLib.flat_material(Color(0.07, 0.065, 0.06), 0.6)
	var horn: Material = MatLib.flat_material(Color(0.86, 0.82, 0.68), 0.45)
	var pink: Material = MatLib.flat_material(Color(0.82, 0.56, 0.56), 0.75)
	var eye: Material = MatLib.flat_material(Color(0.025, 0.02, 0.02), 0.2)

	# ноги
	var leg_pos := [Vector3(-0.27, 0.63, -0.52), Vector3(0.27, 0.63, -0.52), Vector3(-0.27, 0.63, 0.50), Vector3(0.27, 0.63, 0.50)]
	for lp in leg_pos:
		_add_leg(lp, 0.075, 0.55, base, dark, Vector3(0.16, 0.11, 0.19))

	_sphere(visual, Vector3(0.84, 0.90, 1.56), Vector3(0.0, 0.98, 0.02), base)
	# пятна
	_sphere(visual, Vector3(0.34, 0.42, 0.50), Vector3(-0.40, 1.08, -0.28), patch)
	_sphere(visual, Vector3(0.36, 0.40, 0.46), Vector3(0.38, 1.02, 0.22), patch)
	_sphere(visual, Vector3(0.38, 0.30, 0.52), Vector3(0.06, 1.40, 0.16), patch)
	_sphere(visual, Vector3(0.30, 0.32, 0.30), Vector3(-0.20, 0.86, 0.66), patch)

	head_node = Node3D.new()
	head_node.position = Vector3(0.0, 1.08, -0.80)
	visual.add_child(head_node)
	_sphere(head_node, Vector3(0.38, 0.44, 0.52), Vector3.ZERO, base)
	_sphere(head_node, Vector3(0.20, 0.30, 0.28), Vector3(0.0, 0.05, -0.21), patch if brown else base)
	_box(head_node, Vector3(0.30, 0.22, 0.20), Vector3(0.0, -0.11, -0.26), muzzle)
	_sphere(head_node, Vector3(0.055, 0.045, 0.04), Vector3(-0.075, -0.09, -0.365), dark)
	_sphere(head_node, Vector3(0.055, 0.045, 0.04), Vector3(0.075, -0.09, -0.365), dark)
	_sphere(head_node, Vector3(0.055, 0.055, 0.04), Vector3(-0.155, 0.06, -0.135), eye)
	_sphere(head_node, Vector3(0.055, 0.055, 0.04), Vector3(0.155, 0.06, -0.135), eye)
	_sphere(head_node, Vector3(0.24, 0.09, 0.13), Vector3(-0.25, 0.13, 0.02), base, Vector3(0, 0, 20))
	_sphere(head_node, Vector3(0.24, 0.09, 0.13), Vector3(0.25, 0.13, 0.02), base, Vector3(0, 0, -20))
	_cyl(head_node, 0.035, 0.014, 0.22, Vector3(-0.13, 0.27, 0.02), horn, Vector3(0, 0, -28), 7)
	_cyl(head_node, 0.035, 0.014, 0.22, Vector3(0.13, 0.27, 0.02), horn, Vector3(0, 0, 28), 7)

	# вымя
	_sphere(visual, Vector3(0.30, 0.24, 0.34), Vector3(0.0, 0.50, 0.46), pink)
	for i in 4:
		var tx := -0.07 if i % 2 == 0 else 0.07
		var tz := 0.40 if i < 2 else 0.53
		_cyl(visual, 0.016, 0.014, 0.08, Vector3(tx, 0.365, tz), pink, Vector3.ZERO, 6)

	tail_node = Node3D.new()
	tail_node.position = Vector3(0.0, 1.00, 0.80)
	visual.add_child(tail_node)
	_cyl(tail_node, 0.024, 0.018, 0.62, Vector3(0.0, -0.30, 0.04), base, Vector3(-10, 0, 0), 6)
	_sphere(tail_node, Vector3(0.08, 0.16, 0.08), Vector3(0.0, -0.63, 0.09), dark)

	var shape := BoxShape3D.new()
	shape.size = Vector3(0.90, 1.35, 1.90)
	var cs := CollisionShape3D.new()
	cs.name = "BodyShape"
	cs.shape = shape
	cs.position = Vector3(0.0, 0.80, 0.0)
	add_child(cs)


# ---------- собака ----------

func _build_dog() -> void:
	var coat_col := Color(0.55, 0.38, 0.22)
	if rng.randf() < 0.35:
		coat_col = Color(0.22, 0.19, 0.17)
	elif rng.randf() < 0.3:
		coat_col = Color(0.78, 0.70, 0.58)
	var coat: Material = MatLib.flat_material(coat_col, 0.9)
	var coat_dark: Material = MatLib.flat_material(coat_col.darkened(0.30), 0.9)
	var coat_light: Material = MatLib.flat_material(coat_col.lightened(0.28), 0.9)
	var nose: Material = MatLib.flat_material(Color(0.03, 0.03, 0.035), 0.35)
	var eye: Material = MatLib.flat_material(Color(0.02, 0.02, 0.02), 0.15)
	var collar: Material = MatLib.flat_material(Color(0.62, 0.10, 0.10), 0.55)
	var paw: Material = MatLib.flat_material(coat_col.darkened(0.15), 0.88)

	var lp := [Vector3(-0.105, 0.31, -0.22), Vector3(0.105, 0.31, -0.22), Vector3(-0.105, 0.31, 0.22), Vector3(0.105, 0.31, 0.22)]
	for p in lp:
		_add_leg(p, 0.040, 0.27, coat, paw, Vector3(0.11, 0.045, 0.15))

	_sphere(visual, Vector3(0.31, 0.33, 0.68), Vector3(0.0, 0.45, 0.02), coat)
	_sphere(visual, Vector3(0.29, 0.31, 0.33), Vector3(0.0, 0.44, -0.20), coat_light)
	_sphere(visual, Vector3(0.26, 0.22, 0.28), Vector3(0.0, 0.42, 0.16), coat_dark)

	head_node = Node3D.new()
	head_node.position = Vector3(0.0, 0.62, -0.33)
	visual.add_child(head_node)
	_sphere(head_node, Vector3(0.27, 0.25, 0.27), Vector3.ZERO, coat)
	_box(head_node, Vector3(0.145, 0.115, 0.19), Vector3(0.0, -0.045, -0.185), coat_light)
	_sphere(head_node, Vector3(0.075, 0.06, 0.06), Vector3(0.0, -0.015, -0.282), nose)
	_sphere(head_node, Vector3(0.028, 0.03, 0.028), Vector3(-0.08, 0.042, -0.108), eye)
	_sphere(head_node, Vector3(0.028, 0.03, 0.028), Vector3(0.08, 0.042, -0.108), eye)
	_box(head_node, Vector3(0.075, 0.16, 0.055), Vector3(-0.115, 0.145, 0.015), coat_dark, Vector3(0, 0, 16))
	_box(head_node, Vector3(0.075, 0.16, 0.055), Vector3(0.115, 0.145, 0.015), coat_dark, Vector3(0, 0, -16))
	# ошейник
	var col_mesh := CylinderMesh.new()
	col_mesh.top_radius = 0.145
	col_mesh.bottom_radius = 0.160
	col_mesh.height = 0.055
	col_mesh.radial_segments = 12
	var col_mi := MeshInstance3D.new()
	col_mi.mesh = col_mesh
	col_mi.material_override = collar
	col_mi.position = Vector3(0.0, -0.14, 0.075)
	col_mi.rotation_degrees = Vector3(-62.0, 0.0, 0.0)
	head_node.add_child(col_mi)

	tail_node = Node3D.new()
	tail_node.position = Vector3(0.0, 0.52, 0.33)
	tail_node.rotation_degrees = Vector3(-58.0, 0.0, 0.0)
	visual.add_child(tail_node)
	_cyl(tail_node, 0.032, 0.018, 0.34, Vector3(0.0, 0.17, 0.0), coat, Vector3.ZERO, 8)
	_sphere(tail_node, Vector3(0.07, 0.10, 0.07), Vector3(0.0, 0.35, 0.0), coat_light)

	var shape := BoxShape3D.new()
	shape.size = Vector3(0.36, 0.66, 0.92)
	var cs := CollisionShape3D.new()
	cs.name = "BodyShape"
	cs.shape = shape
	cs.position = Vector3(0.0, 0.36, 0.0)
	add_child(cs)


# ---------- поведение ----------

func _in_water(x: float, z: float) -> bool:
	for wp in world.data["water_polygons"]:
		var pts: Array = wp["pts"]
		var pv := PackedVector2Array()
		for p in pts:
			pv.append(Vector2(float(p[0]), float(p[1])))
		if pv.size() >= 3 and Geometry2D.is_point_in_polygon(Vector2(x, z), pv):
			return true
	return false


func _pick_target() -> void:
	for attempt in 10:
		var ang := rng.randf_range(0.0, TAU)
		var dist := rng.randf_range(roam_radius * 0.25, roam_radius)
		var tx := home.x + cos(ang) * dist
		var tz := home.z + sin(ang) * dist
		if world.is_clear_of_buildings(tx, tz, 0.9) and not _in_water(tx, tz):
			var nr := world.nearest_road_point(tx, tz)
			if float(nr["dist"]) > float(nr["width"]) * 0.5 + 1.2:
				target = Vector3(tx, global_position.y, tz)
				state = "walk"
				return
	state = "idle"
	idle_timer = 1.5


func _physics_process(delta: float) -> void:
	if world == null:
		return
	sound_timer -= delta
	if sound_timer <= 0.0 and sound_name != "":
		sound_timer = rng.randf_range(7.0, 18.0)
		var player := get_tree().get_first_node_in_group("player") as Node3D
		if player != null and player.global_position.distance_to(global_position) < 28.0:
			var sname := sound_name
			if sound_count > 1:
				sname = "%s_%d" % [sound_name, rng.randi_range(0, sound_count - 1)]
			Sfx.play_3d(self, sname, Vector3(0.0, 0.5, 0.0), sound_volume, rng.randf_range(0.92, 1.08), 30.0)

	var moving := false
	if state == "idle":
		idle_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, 6.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 6.0 * delta)
		if idle_timer <= 0.0:
			_pick_target()
	else:
		var d := Vector2(target.x - global_position.x, target.z - global_position.z)
		var dist := d.length()
		if dist < 0.55:
			state = "idle"
			idle_timer = rng.randf_range(2.5, 8.0)
		else:
			var dir := d / dist
			velocity.x = move_toward(velocity.x, dir.x * move_speed, 5.0 * delta)
			velocity.z = move_toward(velocity.z, dir.y * move_speed, 5.0 * delta)
			var target_yaw := atan2(-dir.x, -dir.y)
			visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw, clampf(delta * 5.0, 0.0, 1.0))
			moving = true

	if not is_on_floor():
		velocity.y -= 20.0 * delta
	else:
		velocity.y = 0.0
	move_and_slide()

	var spd := Vector2(velocity.x, velocity.z).length()
	if moving and spd > 0.05:
		phase += delta * leg_freq * clampf(spd / move_speed, 0.3, 1.4)
		var factor := clampf(spd / move_speed, 0.0, 1.0)
		for i in legs.size():
			var lp := legs[i] as Node3D
			var sign_off := 1.0 if i % 2 == 0 else -1.0
			if i >= 2:
				sign_off = -sign_off
			lp.rotation.x = sin(phase + (0.0 if sign_off > 0.0 else PI)) * leg_amp * factor
	else:
		for lp in legs:
			var n := lp as Node3D
			n.rotation.x = lerpf(n.rotation.x, 0.0, clampf(delta * 8.0, 0.0, 1.0))
	if tail_node != null and kind == "dog":
		tail_node.rotation.y = sin(phase * 0.9 + Time.get_ticks_msec() * 0.004) * 0.55
	if head_node != null and kind == "chicken" and moving:
		head_node.position.y = 0.45 + sin(phase * 0.7) * 0.012

	_stuck_check += delta
	if _stuck_check >= 2.0:
		var moved := Vector2(global_position.x - _last_pos.x, global_position.z - _last_pos.z).length()
		_last_pos = global_position
		_stuck_check = 0.0
		if state == "walk" and moved < 0.2:
			_pick_target()
