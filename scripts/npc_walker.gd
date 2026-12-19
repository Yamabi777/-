class_name NpcWalker
extends CharacterBody3D
## Прохожий или герой-горожанин: ходит по навигационной сетке через NavigationAgent3D.

var rig: CharacterRig
var agent: NavigationAgent3D
var spots: Array = []
var home: Vector3 = Vector3.ZERO
var radius: float = 40.0
var walk_speed: float = 1.35
var rng: RandomNumberGenerator
var state: String = "idle"
var idle_timer: float = 0.5
var emote_pool: Array = ["greet", "joy", "laugh", "dance", "bow", "surprise"]
var can_emote: bool = true
var _stuck_timer: float = 0.0
var _last_pos: Vector3 = Vector3.ZERO
var _retarget_cd: float = 0.0
var _anim_speed: float = 0.0
const KO_TIME := 9.0
var max_hp: float = 100.0
var hp: float = 100.0
var ko_active: bool = false
var hits_taken: int = 0
var _ko_timer: float = 0.0
var _flinch_timer: float = 0.0
var _knock_vel: Vector3 = Vector3.ZERO
var is_secret_npc: bool = false
var _hp_bar_bg: MeshInstance3D = null
var _hp_bar_fill: MeshInstance3D = null
var _hp_mat: StandardMaterial3D = null
var _hostile_target: Node3D = null
var _hostile_timer: float = 0.0
var _attack_cd: float = 0.0
var _car_hit_cd: float = 0.0


func setup(world: WorldBuilder, character: CharacterData, nav_spots: Array, home_pos: Vector3, walk_radius: float = 45.0, speed: float = 1.35, seed_val: int = 1) -> void:
	name = "Walker_" + character.character_id
	add_to_group("npc_walkers")
	hp = max_hp
	spots = nav_spots
	home = home_pos
	radius = walk_radius
	walk_speed = speed
	rng = RandomNumberGenerator.new()
	rng.seed = seed_val * 7919 + 13
	collision_layer = 8
	collision_mask = 1
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.3
	var cs := CollisionShape3D.new()
	cs.name = "BodyShape"
	var cap := CapsuleShape3D.new()
	cap.radius = 0.30
	cap.height = 1.70
	cs.shape = cap
	cs.position = Vector3(0.0, 0.85, 0.0)
	add_child(cs)

	rig = CharacterRig.new()
	add_child(rig)
	rig.setup(character, true)
	rig.rotation.y = rng.randf_range(-PI, PI)

	agent = NavigationAgent3D.new()
	agent.name = "NavigationAgent3D"
	agent.path_desired_distance = 0.9
	agent.target_desired_distance = 1.3
	agent.radius = 0.45
	agent.height = 1.8
	agent.avoidance_enabled = false
	agent.max_speed = maxf(2.0, speed * 1.4)
	add_child(agent)

	global_position = home_pos
	idle_timer = rng.randf_range(0.2, 2.0)
	state = "idle"
	_last_pos = global_position
	_build_hp_bar()
	set_physics_process(true)


func _build_hp_bar() -> void:
	_hp_bar_bg = MeshInstance3D.new()
	var q_bg := QuadMesh.new()
	q_bg.size = Vector2(0.72, 0.085)
	_hp_bar_bg.mesh = q_bg
	var bgm := StandardMaterial3D.new()
	bgm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bgm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bgm.albedo_color = Color(0.08, 0.09, 0.11, 0.85)
	bgm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bgm.no_depth_test = true
	_hp_bar_bg.material_override = bgm
	_hp_bar_bg.position = Vector3(0.0, 2.08, 0.0)
	_hp_bar_bg.visible = false
	add_child(_hp_bar_bg)

	_hp_bar_fill = MeshInstance3D.new()
	var q_f := QuadMesh.new()
	q_f.size = Vector2(0.66, 0.055)
	_hp_bar_fill.mesh = q_f
	_hp_mat = StandardMaterial3D.new()
	_hp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hp_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_hp_mat.albedo_color = Color(0.24, 0.86, 0.36)
	_hp_mat.no_depth_test = true
	_hp_bar_fill.material_override = _hp_mat
	_hp_bar_fill.position = Vector3(0.0, 2.08, 0.005)
	_hp_bar_fill.visible = false
	add_child(_hp_bar_fill)


func _update_hp_bar() -> void:
	if _hp_bar_bg == null or _hp_bar_fill == null:
		return
	var show := hp < max_hp - 0.5 and not ko_active
	_hp_bar_bg.visible = show
	_hp_bar_fill.visible = show
	if not show:
		return
	var ratio := clampf(hp / maxf(1.0, max_hp), 0.02, 1.0)
	_hp_bar_fill.scale.x = ratio
	if _hp_mat != null:
		_hp_mat.albedo_color = Color(0.92, 0.24, 0.20).lerp(Color(0.24, 0.86, 0.36), ratio)


func play_emotion(emotion: String) -> void:
	if rig != null and not ko_active and _flinch_timer <= 0.0:
		rig.play_emotion(emotion)


func take_hit(amount: float, dir: Vector3, kind: String = "punch_jab", from: Vector3 = Vector3.ZERO) -> bool:
	if ko_active or rig == null:
		return false
	hp = maxf(0.0, hp - amount)
	hits_taken += 1
	var head := kind == "punch_cross" or kind == "punch_hook"
	var push := 1.3
	if kind == "punch_cross":
		push = 1.7
	elif kind == "punch_hook":
		push = 2.4
	_knock_vel = Vector3(dir.x, 0.0, dir.z)
	if _knock_vel.length() > 0.01:
		_knock_vel = _knock_vel.normalized() * push
	else:
		_knock_vel = Vector3.ZERO
	if from != Vector3.ZERO:
		var to_p := Vector3(from.x - global_position.x, 0.0, from.z - global_position.z)
		if to_p.length() > 0.1:
			rig.rotation.y = atan2(-to_p.x, -to_p.z)
	if hp <= 0.0:
		ko_active = true
		_ko_timer = KO_TIME
		_flinch_timer = 0.0
		_hostile_target = null
		state = "ko"
		rig.play_ko()
		_knock_vel *= 1.4
		_update_hp_bar()
		return true
	_flinch_timer = 0.43 if head else 0.33
	rig.play_hit(head)
	_update_hp_bar()
	# Прохожий даёт сдачи игроку (кроме секретного дружелюбного NPC)
	if not is_secret_npc and is_inside_tree():
		var p := get_tree().root.find_child("Player", true, false) as Node3D
		if p != null and Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length() < 8.5:
			_hostile_target = p
			_hostile_timer = 18.0
	return true


func hit_by_vehicle(impact_vel: Vector3, speed_kmh: float) -> bool:
	if ko_active or _car_hit_cd > 0.0 or rig == null:
		return false
	_car_hit_cd = 1.2
	var dmg := clampf(speed_kmh * 2.1 + 18.0, 28.0, 120.0)
	hp = maxf(0.0, hp - dmg)
	hits_taken += 1
	var dir := Vector3(impact_vel.x, 0.0, impact_vel.z)
	if dir.length_squared() < 0.01:
		dir = Vector3(1, 0, 0)
	else:
		dir = dir.normalized()
	_knock_vel = dir * clampf(speed_kmh * 0.22 + 3.2, 4.0, 12.0)
	velocity.y = clampf(speed_kmh * 0.11 + 2.2, 2.2, 6.2)
	Sfx.play_3d(self, "punch_hit", Vector3(0, 1.0, 0), -1.0, 0.78, 35.0)
	if speed_kmh >= 22.0 or hp <= 0.0:
		ko_active = true
		_ko_timer = KO_TIME
		_flinch_timer = 0.0
		_hostile_target = null
		state = "ko"
		rig.play_ko()
	else:
		_flinch_timer = 0.55
		rig.play_hit(true)
	_update_hp_bar()
	return true


func _revive() -> void:
	ko_active = false
	_ko_timer = 0.0
	hp = max_hp
	_knock_vel = Vector3.ZERO
	_hostile_target = null
	_hostile_timer = 0.0
	velocity = Vector3.ZERO
	rig.revive()
	state = "idle"
	idle_timer = rng.randf_range(1.0, 2.0)
	_update_hp_bar()


func _physics_flinch(delta: float) -> void:
	_flinch_timer = maxf(0.0, _flinch_timer - delta)
	_knock_vel = _knock_vel.move_toward(Vector3.ZERO, 16.0 * delta)
	velocity.x = _knock_vel.x
	velocity.z = _knock_vel.z
	if not is_on_floor():
		velocity.y -= 20.0 * delta
	else:
		velocity.y = 0.0
	move_and_slide()
	rig.set_locomotion(0.0, is_on_floor(), velocity.y)
	if _flinch_timer <= 0.0 and _knock_vel.length_squared() <= 0.0225:
		_knock_vel = Vector3.ZERO
		state = "idle"
		idle_timer = rng.randf_range(1.0, 2.2)


func _physics_ko(delta: float) -> void:
	_ko_timer -= delta
	_knock_vel = _knock_vel.move_toward(Vector3.ZERO, 11.0 * delta)
	velocity.x = _knock_vel.x
	velocity.z = _knock_vel.z
	if not is_on_floor():
		velocity.y -= 20.0 * delta
	else:
		velocity.y = 0.0
	move_and_slide()
	rig.set_locomotion(0.0, is_on_floor(), velocity.y)
	if _ko_timer <= 0.0:
		_revive()


func _pick_target() -> void:
	if spots.is_empty():
		return
	var p := NavBuilder.nearest_spot(spots, home, radius, rng)
	# ищем точку подальше и реально достижимую по навмешу (бывают отрезанные карманы площади)
	for k in 12:
		var far_enough := Vector2(p.x - global_position.x, p.z - global_position.z).length() > 9.0
		if far_enough and _is_reachable(p):
			break
		p = NavBuilder.nearest_spot(spots, home, radius, rng)
	agent.target_position = p
	state = "walk"
	_retarget_cd = 14.0
	_stuck_timer = 0.0


func _is_reachable(p: Vector3) -> bool:
	if agent == null or not is_inside_tree():
		return true
	var map: RID = agent.get_navigation_map()
	if not map.is_valid():
		return true
	var path: PackedVector3Array = NavigationServer3D.map_get_path(map, global_position, p, true)
	if path.is_empty():
		return false
	return path[path.size() - 1].distance_to(p) < 2.5


func _physics_process(delta: float) -> void:
	if _car_hit_cd > 0.0:
		_car_hit_cd -= delta
	if _attack_cd > 0.0:
		_attack_cd -= delta
	if spots.is_empty() or agent == null:
		return
	if ko_active:
		_physics_ko(delta)
		return
	if _flinch_timer > 0.0 or _knock_vel.length_squared() > 0.0225:
		_physics_flinch(delta)
		return
	# --- режим сдачи (бой с игроком) ---
	if _hostile_target != null and is_instance_valid(_hostile_target):
		_hostile_timer -= delta
		var to_t := _hostile_target.global_position - global_position
		to_t.y = 0.0
		var dist_t := to_t.length()
		if _hostile_timer <= 0.0 or dist_t > 22.0:
			_hostile_target = null
			state = "idle"
			idle_timer = 1.0
		else:
			var d_n := to_t / maxf(0.01, dist_t)
			rig.rotation.y = lerp_angle(rig.rotation.y, atan2(-d_n.x, -d_n.z), clampf(delta * 10.0, 0.0, 1.0))
			if dist_t > 1.55:
				velocity.x = move_toward(velocity.x, d_n.x * 2.95, 14.0 * delta)
				velocity.z = move_toward(velocity.z, d_n.z * 2.95, 14.0 * delta)
			else:
				velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
				velocity.z = move_toward(velocity.z, 0.0, 18.0 * delta)
				if _attack_cd <= 0.0:
					_attack_cd = 1.35
					rig.play_attack("punch_jab")
					if _hostile_target.has_method("take_damage"):
						_hostile_target.call("take_damage", 9.0, global_position)
			if not is_on_floor():
				velocity.y -= 20.0 * delta
			else:
				velocity.y = 0.0
			move_and_slide()
			rig.set_locomotion(Vector2(velocity.x, velocity.z).length(), is_on_floor(), velocity.y)
			return
	_retarget_cd -= delta
	if state == "idle":
		idle_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)
		if not is_on_floor():
			velocity.y -= 20.0 * delta
		else:
			velocity.y = 0.0
		move_and_slide()
		rig.set_locomotion(0.0, is_on_floor(), velocity.y)
		if idle_timer <= 0.0 and not rig.emotion_active:
			_pick_target()
		return

	if rig.emotion_active:
		rig.cancel_emotion()
	if agent.is_navigation_finished() or _retarget_cd <= 0.0:
		state = "idle"
		idle_timer = rng.randf_range(1.6, 4.8)
		if can_emote and rng.randf() < 0.45:
			var em: String = emote_pool[rng.randi_range(0, emote_pool.size() - 1)]
			rig.play_emotion(em)
		return

	var next_p := agent.get_next_path_position()
	var d := next_p - global_position
	d.y = 0.0
	var dist := d.length()
	if dist > 0.05:
		var dir := d / dist
		# обход мелких препятствий, которых нет на навмеше (поднимаем капсулу на 0.25 м, чтобы не цеплять бордюры)
		var probe_xf := global_transform
		probe_xf.origin.y += 0.25
		if test_move(probe_xf, dir * 1.05):
			var steered := false
			for ang in [0.85, -0.85, 1.45, -1.45, 2.1, -2.1]:
				var alt: Vector3 = dir.rotated(Vector3.UP, float(ang))
				if not test_move(probe_xf, alt * 1.05):
					dir = alt
					steered = true
					break
			if not steered:
				state = "idle"
				idle_timer = 0.5
				velocity.x = 0.0
				velocity.z = 0.0
				return
		var spd := walk_speed * (0.85 + 0.25 * clampf(dist / 8.0, 0.0, 1.0))
		velocity.x = move_toward(velocity.x, dir.x * spd, 8.0 * delta)
		velocity.z = move_toward(velocity.z, dir.z * spd, 8.0 * delta)
		var target_yaw := atan2(-dir.x, -dir.z)
		rig.rotation.y = lerp_angle(rig.rotation.y, target_yaw, clampf(delta * 7.0, 0.0, 1.0))
	else:
		velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
	if not is_on_floor():
		velocity.y -= 20.0 * delta
	else:
		velocity.y = 0.0
	move_and_slide()

	_anim_speed = Vector2(velocity.x, velocity.z).length()
	rig.set_locomotion(_anim_speed, is_on_floor(), velocity.y)

	# контроль застревания
	_stuck_timer += delta
	if _stuck_timer >= 1.5:
		var moved := Vector2(global_position.x - _last_pos.x, global_position.z - _last_pos.z).length()
		_last_pos = global_position
		_stuck_timer = 0.0
		if moved < 0.45 and state == "walk":
			state = "idle"
			idle_timer = 0.8
