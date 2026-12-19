class_name Player
extends CharacterBody3D
## Герой под управлением игрока: ходьба/бег/прыжок, камера SpringArm3D, эмоции, двери и посадка в авто.

signal radial_requested
signal dance_menu_requested
signal entered_vehicle(vehicle: Node)
signal exited_vehicle(vehicle: Node)

const WALK_SPEED := 3.1
const RUN_SPEED := 6.6
const ACCEL := 20.0
const AIR_ACCEL := 4.0
const FRICTION := 24.0
const GRAVITY := 24.0
const JUMP_VELOCITY := 7.1
const MOUSE_SENS := 0.0026
const PAD_SENS := 2.4
const COMBO_KINDS := ["punch_jab", "punch_cross", "punch_hook"]
const COMBO_DAMAGE := {"punch_jab": 14.0, "punch_cross": 18.0, "punch_hook": 26.0}
const ATTACK_GAIN := 0.3
const ATTACK_REACH := 1.95
const ATTACK_ARC_DEG := 72.0
const ATTACK_SNAP_RANGE := 2.5
const COMBO_WINDOW := 0.75
const ATTACK_HIT_FRAC := 0.42

var world: WorldBuilder
var data: CharacterData
var rig: CharacterRig
var piv: Node3D
var spring: SpringArm3D
var camera: Camera3D
var collision: CollisionShape3D
var yaw: float = 0.0
var pitch: float = -0.24
var zoom: float = 4.4
var active: bool = true
var touch_input: Vector2 = Vector2.ZERO
var vehicles: Array = []
var controlled_vehicle: Node = null
var prompt_text: String = ""
var _near_door: HouseDoor = null
var _near_vehicle: Node = null
var _near_ring: Node3D = null
var seated_on: RingSwing = null
var net: NetManager = null
var riding_vehicle: Vehicle = null
var ride_seat: int = -1
var passenger_lock: float = 0.0
var _stand_cd: float = 0.0
var _was_on_floor: bool = true
var _air_time: float = 0.0
var _fall_speed: float = 0.0
var _step_accum: float = 0.0
var _prompt_timer: float = 0.0
var _spawn: Vector3 = Vector3(-72.0, 0.05, 352.0)
var attack_active: bool = false
var attack_kind: String = ""
var attack_timer: float = 0.0
var attack_total: float = 0.0
var combo_index: int = 0
var hits_landed: int = 0
var last_hit_target: Node = null
var _combo_reset: float = 0.0
var _attack_hit_done: bool = false
var _attack_queued: bool = false
var hp: float = 100.0
var max_hp: float = 100.0
var _hurt_cd: float = 0.0


func setup(world_ref: WorldBuilder, character: CharacterData) -> void:
	world = world_ref
	data = character
	name = "Player"
	collision_layer = 2
	collision_mask = 1 | 4 | 8
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.35
	safe_margin = 0.02
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	slide_on_ceiling = true
	max_slides = 5

	collision = CollisionShape3D.new()
	collision.name = "BodyShape"
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.72
	collision.shape = cap
	collision.position = Vector3(0.0, 0.86, 0.0)
	add_child(collision)

	rig = CharacterRig.new()
	add_child(rig)
	rig.setup(data, true)

	piv = Node3D.new()
	piv.name = "CameraPivot"
	piv.position = Vector3(0.0, 1.48, 0.0)
	add_child(piv)
	spring = SpringArm3D.new()
	spring.name = "SpringArm3D"
	spring.spring_length = zoom
	spring.margin = 0.25
	spring.collision_mask = 1
	var sph := SphereShape3D.new()
	sph.radius = 0.22
	spring.shape = sph
	piv.add_child(spring)
	camera = Camera3D.new()
	camera.name = "PlayerCamera"
	camera.fov = 68.0
	camera.near = 0.16
	camera.far = 3400.0
	camera.current = true
	spring.add_child(camera)
	piv.rotation.y = yaw
	piv.rotation.x = pitch
	apply_control_settings()

	global_position = _spawn
	_was_on_floor = true


func take_damage(amount: float, from_pos: Vector3) -> void:
	if _hurt_cd > 0.0 or controlled_vehicle != null or riding_vehicle != null:
		return
	_hurt_cd = 0.45
	hp = maxf(0.0, hp - amount)
	var d := Vector3(global_position.x - from_pos.x, 0.0, global_position.z - from_pos.z)
	if d.length_squared() > 0.01:
		d = d.normalized()
		velocity.x += d.x * 3.4
		velocity.z += d.z * 3.4
	Sfx.play_3d(self, "punch_hit", Vector3(0, 1.0, 0), -2.0, 0.92, 20.0)
	if rig != null:
		rig.play_hit(false)
	var h := get_tree().get_first_node_in_group("hud") if is_inside_tree() else null
	if hp <= 0.0:
		hp = max_hp
		global_position = _spawn
		velocity = Vector3.ZERO
		if h != null and h.has_method("toast"):
			h.call("toast", "Тебя нокаутировали! Очнулся у парка.")
	elif h != null and h.has_method("toast"):
		h.call("toast", "Получил сдачи! Здоровье: %d%%" % int(round(hp)))


func apply_control_settings() -> void:
	if camera != null:
		camera.fov = clampf(float(GameSettings.get_val("fov")), 55.0, 90.0)


func get_camera() -> Camera3D:
	return camera


func set_spawn(pos: Vector3, yaw_deg: float = 0.0) -> void:
	_spawn = pos
	global_position = pos
	yaw = deg_to_rad(yaw_deg)
	piv.rotation.y = yaw


func set_active(on: bool) -> void:
	active = on
	visible = on
	set_physics_process(on)
	collision.disabled = not on
	velocity = Vector3.ZERO
	if not on:
		_cancel_attack()
	if on:
		camera.current = true


func add_vehicle(v: Node) -> void:
	if not vehicles.has(v):
		vehicles.append(v)


func play_emotion(emotion: String) -> bool:
	if controlled_vehicle != null:
		return false
	return rig.play_emotion(emotion)


func _process(_delta: float) -> void:
	if rig == null or spring == null:
		return
	var cam_dist := spring.get_hit_length()
	var want_visible := active and cam_dist > 1.05
	if rig.visible != want_visible:
		rig.visible = want_visible


func _unhandled_input(event: InputEvent) -> void:
	if not active or controlled_vehicle != null:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		var sens := MOUSE_SENS * clampf(float(GameSettings.get_val("mouse_sens")), 0.2, 2.5)
		var inv := -1.0 if bool(GameSettings.get_val("invert_y")) else 1.0
		yaw -= mm.relative.x * sens
		pitch = clampf(pitch - mm.relative.y * sens * inv, -1.08, 0.58)
		piv.rotation.y = yaw
		piv.rotation.x = pitch
	elif event is InputEventMouseButton and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = clampf(zoom - 0.45, 2.0, 7.5)
			spring.spring_length = zoom
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = clampf(zoom + 0.45, 2.0, 7.5)
			spring.spring_length = zoom


func _read_move_input() -> Vector2:
	var v := Vector2.ZERO
	if touch_input.length() > 0.12:
		v = touch_input
	else:
		v = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if v.length() > 1.0:
		v = v.normalized()
	return v


func _physics_process(delta: float) -> void:
	if _hurt_cd > 0.0:
		_hurt_cd -= delta
	elif hp < max_hp:
		hp = minf(max_hp, hp + 2.2 * delta)
	if not active:
		return
	if controlled_vehicle != null:
		return
	if seated_on != null:
		_physics_seated(delta)
		return
	# камера от правого стика геймпада
	var look := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if look.length() > 0.16:
		yaw -= look.x * PAD_SENS * delta
		pitch = clampf(pitch - look.y * PAD_SENS * delta * 0.8, -1.08, 0.58)
		piv.rotation.y = yaw
		piv.rotation.x = pitch

	var input_dir := _read_move_input()
	var moving := input_dir.length() > 0.15
	if rig.emotion_active and (moving or not is_on_floor()):
		rig.cancel_emotion()

	# эмоции с клавиш 1–9
	if not hud_owns_input():
		for i in CharacterRig.EMOTION_ORDER.size():
			if Input.is_action_just_pressed("emote_%d" % (i + 1)):
				rig.play_emotion(CharacterRig.EMOTION_ORDER[i])
		if Input.is_action_just_pressed("emote_menu"):
			radial_requested.emit()
		if Input.is_action_just_pressed("dance_menu"):
			dance_menu_requested.emit()
		if Input.is_action_just_pressed("attack"):
			start_attack()
	_update_combat(delta)

	var cam_basis := Basis(Vector3.UP, yaw)
	var wish := cam_basis * Vector3(input_dir.x, 0.0, input_dir.y)
	if wish.length() > 1.0:
		wish = wish.normalized()
	var running := Input.is_action_pressed("run") and input_dir.length() > 0.5 and not attack_active
	var target_speed := RUN_SPEED if running else WALK_SPEED
	if attack_active:
		wish *= ATTACK_GAIN
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	if wish.length() > 0.05:
		var target := wish * target_speed
		var accel := ACCEL if is_on_floor() else AIR_ACCEL
		hv = hv.move_toward(target, accel * delta)
		var target_yaw := atan2(-wish.x, -wish.z)
		if not attack_active:
			rig.rotation.y = lerp_angle(rig.rotation.y, target_yaw, clampf(delta * 13.0, 0.0, 1.0))
	else:
		var fr := FRICTION if is_on_floor() else AIR_ACCEL * 0.4
		hv = hv.move_toward(Vector3.ZERO, fr * delta)

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
		_air_time += delta
		_fall_speed = velocity.y
	elif Input.is_action_just_pressed("jump") and not hud_owns_input():
		_cancel_attack()
		velocity.y = JUMP_VELOCITY
		rig.on_jump()
		_air_time = 0.0
	velocity.x = hv.x
	velocity.z = hv.z
	move_and_slide()
	if global_position.y < -5.0:
		global_position = _spawn + Vector3(0.0, 0.5, 0.0)
		velocity = Vector3.ZERO

	var on_floor := is_on_floor()
	if on_floor and not _was_on_floor and _air_time > 0.12 and _fall_speed < -2.0:
		rig.on_land()
		_play_step(1.15, -3.0)
	_was_on_floor = on_floor
	if on_floor:
		_air_time = 0.0

	var plane_speed := Vector2(velocity.x, velocity.z).length()
	rig.set_locomotion(plane_speed, on_floor, velocity.y)

	# шаги
	if on_floor and plane_speed > 0.6:
		_step_accum += plane_speed * delta
		var stride := 1.95 if running else 1.45
		if _step_accum >= stride:
			_step_accum = 0.0
			_play_step(1.0 + (0.12 if running else 0.0), -6.0 if running else -9.0)

	_update_interact(delta)


func hud_owns_input() -> bool:
	if is_inside_tree():
		var n := get_tree().get_first_node_in_group("hud")
		if n != null and n.has_method("is_modal_open"):
			return bool(n.call("is_modal_open"))
	return false


func _play_step(pitch_mul: float = 1.0, vol: float = -8.0) -> void:
	if world == null:
		return
	var surf := world.surface_at(global_position)
	if surf == "":
		surf = "grass"
	var sname := "step_%s_%d" % [surf, randi() % 4]
	if not ResourceLoader.exists("res://assets/audio/%s.wav" % sname):
		sname = "step_grass_%d" % (randi() % 4)
	Sfx.play_3d(self, sname, Vector3(0.0, 0.1, 0.0), vol, pitch_mul * randf_range(0.92, 1.08), 22.0)


func _update_interact(delta: float) -> void:
	_prompt_timer -= delta
	if _prompt_timer <= 0.0:
		_prompt_timer = 0.10
		_near_door = null
		_near_vehicle = null
		_near_ring = null
		var origin := global_position
		# ближайшая дверь
		var best_d := 2.35
		for n in get_tree().get_nodes_in_group("doors"):
			var d := n as HouseDoor
			if d == null:
				continue
			var p := d.get_interact_point()
			var dist := Vector2(p.x - origin.x, p.z - origin.z).length() + absf(p.y - (origin.y + 1.0)) * 0.35
			if dist < best_d:
				best_d = dist
				_near_door = d
		# ближайший доступный автомобиль
		var best_v := 3.4
		var online_scan := net != null and net.is_online()
		for n in vehicles:
			if not is_instance_valid(n):
				continue
			if not bool(n.get("accessible")):
				continue
			if online_scan:
				if not bool(n.call("has_free_seat")):
					continue
			elif n.get("driver") != null:
				continue
			var vp: Vector3 = n.global_position
			var dist := Vector2(vp.x - origin.x, vp.z - origin.z).length()
			if dist < best_v:
				best_v = dist
				_near_vehicle = n
		# ближайшее свободное кольцо-качели
		var best_r := 2.2
		for n in get_tree().get_nodes_in_group("ring_seats"):
			var rn := n as Node3D
			if rn == null or bool(rn.get("occupied")):
				continue
			var rp := rn.global_position
			var dist_r := Vector2(rp.x - origin.x, rp.z - origin.z).length()
			if dist_r < best_r:
				best_r = dist_r
				_near_ring = rn
		var parts: Array = []
		if _near_door != null:
			parts.append("[E] " + _near_door.get_prompt())
		if _near_ring != null:
			parts.append("[E] Сесть в кольцо-качели")
		if _near_vehicle != null:
			var vname: String = str(_near_vehicle.get("title"))
			if online_scan:
				var vs: Array = _near_vehicle.get("seats") if _near_vehicle.get("seats") != null else []
				var drv_free := vs.size() > 0 and int(vs[0]) == -1
				if drv_free:
					parts.append("[F] Сесть за руль: " + vname)
				else:
					var fc := int(_near_vehicle.call("free_seat_count"))
					parts.append("[F] Сесть пассажиром: %s (свободно мест: %d)" % [vname, fc])
			else:
				parts.append("[F] Сесть в автомобиль: " + vname)
		if _near_attack_target() != null:
			parts.append("[ЛКМ] Удар кулаком")
		prompt_text = "\n".join(parts)

	var online := net != null and net.is_online()
	if _near_door != null and is_instance_valid(_near_door) and Input.is_action_just_pressed("interact") and not hud_owns_input():
		_toggle_door_sync(_near_door)
	elif _near_ring != null and is_instance_valid(_near_ring) and Input.is_action_just_pressed("interact") and not hud_owns_input():
		_sit_on_ring(_near_ring)
	if _near_vehicle != null and is_instance_valid(_near_vehicle) and Input.is_action_just_pressed("enter_vehicle") and not hud_owns_input():
		if online:
			net.request_vehicle_enter(int(_near_vehicle.get("net_id")))
		else:
			enter_vehicle(_near_vehicle)


func _toggle_door_sync(d: HouseDoor) -> void:
	if d == null:
		return
	d.toggle()
	if net != null and net.is_online():
		var idx := get_tree().get_nodes_in_group("doors").find(d)
		if idx >= 0:
			net.send_door_state(idx, d.is_open)


func _sit_on_ring(ring: Node3D) -> void:
	if controlled_vehicle != null or ring == null or seated_on != null:
		return
	var rs := ring as RingSwing
	if rs == null:
		return
	seated_on = rs
	_cancel_attack()
	rig.cancel_emotion()
	rig.set_seated(true)
	collision.disabled = true
	velocity = Vector3.ZERO
	_stand_cd = 0.35
	rs.occupied = true
	rs.swing_kick(0.34)
	yaw = rs.seat_yaw()
	piv.rotation.y = yaw
	rig.rotation.y = yaw
	global_position = rs.seat_origin(rig.visual.scale.y)
	prompt_text = "[E] Встать с кольца-качелей"


func _physics_seated(delta: float) -> void:
	if seated_on == null:
		return
	velocity = Vector3.ZERO
	_stand_cd -= delta
	global_position = seated_on.seat_origin(rig.visual.scale.y)
	rig.rotation.y = seated_on.seat_yaw()
	prompt_text = "[E] Встать с кольца-качелей"
	if _stand_cd > 0.0:
		return
	var want_up := Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump")
	if not want_up and _read_move_input().length() > 0.6:
		want_up = true
	if want_up:
		_stand_from_ring()


func _stand_from_ring() -> void:
	if seated_on == null:
		return
	var rs := seated_on
	seated_on = null
	rs.occupied = false
	collision.disabled = false
	rig.set_seated(false)
	var fwd := rs.global_transform.basis.z
	var base := rs.global_position
	global_position = Vector3(base.x + fwd.x * 1.15, 0.08, base.z + fwd.z * 1.15)
	velocity = Vector3.ZERO
	prompt_text = ""


func enter_vehicle(v: Node) -> void:
	if controlled_vehicle != null or v == null:
		return
	if seated_on != null:
		_stand_from_ring()
	_cancel_attack()
	rig.cancel_emotion()
	controlled_vehicle = v
	v.call("set_driver", self)
	set_active(false)
	camera.current = false
	entered_vehicle.emit(v)


func on_vehicle_exit(v: Node, exit_pos: Vector3) -> void:
	controlled_vehicle = null
	global_position = exit_pos
	velocity = Vector3.ZERO
	yaw = v.global_rotation.y
	piv.rotation.y = yaw
	set_active(true)
	camera.current = true
	exited_vehicle.emit(v)


func start_attack() -> bool:
	if not active or controlled_vehicle != null or seated_on != null:
		return false
	if attack_active and attack_timer > 0.16:
		_attack_queued = true
		return false
	if _combo_reset <= 0.0:
		combo_index = 0
	var idx := combo_index % COMBO_KINDS.size()
	var kind: String = COMBO_KINDS[idx]
	if not rig.play_attack(kind):
		return false
	combo_index = (idx + 1) % COMBO_KINDS.size()
	attack_active = true
	attack_kind = kind
	attack_total = float(CharacterRig.ATTACK_LEN[kind])
	attack_timer = attack_total
	_combo_reset = attack_total + COMBO_WINDOW
	_attack_hit_done = false
	_attack_queued = false
	# лицо к ближайшему прохожему, иначе — по направлению камеры
	var face_yaw := yaw
	var tgt := _nearest_attack_target(ATTACK_SNAP_RANGE, yaw, deg_to_rad(150.0))
	if tgt != null:
		var tp: Vector3 = (tgt as Node3D).global_position
		face_yaw = atan2(-(tp.x - global_position.x), -(tp.z - global_position.z))
	rig.rotation.y = face_yaw
	return true


func _cancel_attack() -> void:
	attack_active = false
	attack_kind = ""
	attack_timer = 0.0
	_attack_hit_done = false
	_attack_queued = false
	if rig != null and rig.attack_active:
		rig._cancel_attack()


func _update_combat(delta: float) -> void:
	if _combo_reset > 0.0:
		_combo_reset -= delta
		if _combo_reset <= 0.0:
			combo_index = 0
	if not attack_active:
		return
	attack_timer -= delta
	var elapsed: float = attack_total - attack_timer
	if not _attack_hit_done and elapsed >= attack_total * ATTACK_HIT_FRAC:
		_attack_hit_done = true
		_do_hit()
	if attack_timer <= 0.0:
		attack_active = false
		attack_kind = ""
		if _attack_queued and not rig.ko_active:
			_attack_queued = false
			start_attack()


func _nearest_attack_target(max_range: float, facing_yaw: float, arc_rad: float) -> Node:
	var best: Node = null
	var best_d := max_range
	var origin := global_position
	var fdir := Vector3(-sin(facing_yaw), 0.0, -cos(facing_yaw))
	for n in get_tree().get_nodes_in_group("npc_walkers"):
		var nd := n as Node3D
		if nd == null or not is_instance_valid(nd) or not nd.has_method("take_hit"):
			continue
		if bool(nd.get("ko_active")):
			continue
		var tp := nd.global_position
		var to := Vector3(tp.x - origin.x, 0.0, tp.z - origin.z)
		var d := to.length()
		if d > max_range or absf(tp.y - origin.y) > 1.8:
			continue
		if d > 0.75 and fdir.angle_to(to / d) > arc_rad:
			continue
		if d < best_d:
			best_d = d
			best = nd
	return best


func _near_attack_target() -> Node:
	return _nearest_attack_target(ATTACK_REACH + 0.35, rig.rotation.y if rig != null else yaw, deg_to_rad(80.0))


func _do_hit() -> void:
	var kind := attack_kind
	var facing := rig.rotation.y
	var arc_deg := 92.0 if kind == "punch_hook" else ATTACK_ARC_DEG
	var reach := ATTACK_REACH + (0.15 if kind == "punch_hook" else 0.0)
	var tgt := _nearest_attack_target(reach, facing, deg_to_rad(arc_deg))
	if tgt == null:
		Sfx.play_3d(self, "punch_whoosh", Vector3(0.0, 1.25, 0.0), -9.0, randf_range(0.92, 1.12), 16.0)
		return
	var tp: Vector3 = (tgt as Node3D).global_position
	var dir := Vector3(tp.x - global_position.x, 0.0, tp.z - global_position.z)
	if dir.length() < 0.05:
		dir = Vector3(-sin(facing), 0.0, -cos(facing))
	dir = dir.normalized()
	var dmg: float = float(COMBO_DAMAGE.get(kind, 15.0))
	var landed: bool = bool(tgt.call("take_hit", dmg, dir, kind, global_position))
	if landed:
		hits_landed += 1
		last_hit_target = tgt
		var pitch := randf_range(0.93, 1.08) * (0.95 if kind == "punch_hook" else 1.0)
		Sfx.play_3d(self, "punch_hit", Vector3(0.0, 1.3, 0.0), -1.5, pitch, 26.0)
		if net != null and net.is_online():
			var main_node := get_tree().get_first_node_in_group("main")
			if main_node != null:
				var arr: Array = main_node.get("npcs")
				if arr != null:
					var ni := arr.find(tgt)
					if ni >= 0:
						net.send_npc_hit(ni, dmg, dir, kind, global_position)
