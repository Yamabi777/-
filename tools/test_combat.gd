extends SceneTree

var fails: int = 0


func _check(title: String, ok: bool, info: String = "") -> void:
	print(("OK " if ok else "FAIL ") + title + (" " + info if info != "" else ""))
	if not ok:
		fails += 1


func _init() -> void:
	call_deferred("_run")


func _wait(seconds: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(seconds * 1000.0):
		await physics_frame


func _press_attack() -> void:
	Input.action_press("attack")
	await physics_frame
	Input.action_release("attack")
	await physics_frame


func _wait_attack_end(p: Player) -> void:
	var t0 := Time.get_ticks_msec()
	while p.attack_active and Time.get_ticks_msec() - t0 < 3000:
		await physics_frame


func _fix_npc(npc: NpcWalker, pos: Vector3) -> void:
	npc.global_position = pos
	npc.velocity = Vector3.ZERO
	npc._knock_vel = Vector3.ZERO
	npc._flinch_timer = 0.0
	npc.state = "idle"
	npc.idle_timer = 999.0


func _run() -> void:
	print("COMBAT TEST start")
	_check("action attack exists", InputMap.has_action("attack"))
	var has_lmb := false
	for ev in InputMap.action_get_events("attack"):
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			has_lmb = true
	_check("attack bound to LMB", has_lmb)
	_check("sound punch_hit", Sfx.stream("punch_hit") != null)
	_check("sound punch_whoosh", Sfx.stream("punch_whoosh") != null)

	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var fcs := CollisionShape3D.new()
	var fbox := BoxShape3D.new()
	fbox.size = Vector3(40, 1, 40)
	fcs.shape = fbox
	floor_body.add_child(fcs)
	floor_body.position = Vector3(0, -0.5, 0)
	root.add_child(floor_body)

	var p := Player.new()
	root.add_child(p)
	var igor: CharacterData = load("res://resources/characters/igor.tres")
	p.setup(null, igor)
	p.set_spawn(Vector3(0, 0.05, 0), 0.0)
	await _wait(0.4)
	_check("player on floor", p.is_on_floor(), "pos=" + str(p.global_position))

	var npc := NpcWalker.new()
	root.add_child(npc)
	var dima: CharacterData = load("res://resources/characters/dima.tres")
	npc.setup(null, dima, [Vector3(-40, 0, -40)], Vector3(-40, 0.05, -40), 3.0, 1.2, 7)
	await _wait(0.3)
	_check("npc in group npc_walkers", npc.is_in_group("npc_walkers"))
	_check("npc hp=" + str(npc.hp), is_equal_approx(npc.hp, 100.0))
	_fix_npc(npc, Vector3(0, 0.05, -1.5))
	p.global_position = Vector3(0, 0.05, 0)
	p.velocity = Vector3.ZERO
	await _wait(0.25)
	_check("player in place", p.global_position.distance_to(Vector3(0, 0.01, 0)) < 0.1, "pos=" + str(p.global_position))
	_check("npc in front", npc.global_position.distance_to(Vector3(0, 0.0, -1.5)) < 0.15, "pos=" + str(npc.global_position))
	_check("prompt near npc", p.prompt_text.contains("Удар"), "prompt=" + p.prompt_text.replace("\n", " | "))

	# удар 1: джеб по ЛКМ
	await _press_attack()
	_check("LMB starts jab", p.attack_active and p.attack_kind == "punch_jab", "kind=" + p.attack_kind + " state=" + p.rig.state)
	_check("rig attack state", p.rig.state == "punch_jab" and p.rig.attack_active)
	_check("emotion blocked in attack", not p.rig.play_emotion("joy"))
	await _wait(0.28)
	_check("jab hit", p.hits_landed == 1 and is_equal_approx(npc.hp, 86.0) and npc.hits_taken == 1, "hp=" + str(npc.hp) + " state=" + npc.rig.state + " flinch=" + str(snappedf(npc._flinch_timer, 0.01)))
	_check("npc flinch anim", npc.rig.hit_active and npc.rig.state == "hit_react")
	await _wait_attack_end(p)
	_check("rig back to idle after attack", not p.attack_active and not p.rig.attack_active and p.rig.state == "idle", "state=" + p.rig.state)

	# комбо: кросс, затем хук
	_fix_npc(npc, Vector3(0, 0.05, -1.5))
	await _press_attack()
	var k2 := p.attack_kind
	_check("combo 2 = cross", k2 == "punch_cross", "kind=" + k2)
	await _wait(0.32)
	_check("cross hit", p.hits_landed == 2 and is_equal_approx(npc.hp, 68.0), "hp=" + str(npc.hp) + " state=" + npc.rig.state)
	_check("cross flinch head", npc.rig.state == "hit_head")
	await _wait_attack_end(p)

	_fix_npc(npc, Vector3(0, 0.05, -1.5))
	await _press_attack()
	var k3 := p.attack_kind
	_check("combo 3 = hook", k3 == "punch_hook", "kind=" + k3)
	await _wait(0.3)
	_check("hook hit", p.hits_landed == 3 and is_equal_approx(npc.hp, 42.0), "hp=" + str(npc.hp))
	await _wait_attack_end(p)

	# очередь удара: нажать второй ЛКМ во время первого
	_fix_npc(npc, Vector3(0, 0.05, -1.5))
	var hits_q := p.hits_landed
	var hp_q := npc.hp
	await _press_attack()
	await _wait(0.2)
	await _press_attack()
	_check("attack queued", p._attack_queued, "timer=" + str(snappedf(p.attack_timer, 0.01)))
	var saw_followup := false
	var tq := Time.get_ticks_msec()
	while Time.get_ticks_msec() - tq < 2500:
		await physics_frame
		if p.attack_active and p.attack_kind == "punch_cross":
			saw_followup = true
		if saw_followup and not p.attack_active:
			break
	_check("queued attack fired", saw_followup, "kind=" + p.attack_kind)
	_check("queued combo damage", p.hits_landed == hits_q + 2 and is_equal_approx(npc.hp, hp_q - 14.0 - 18.0), "hits=" + str(p.hits_landed) + " hp=" + str(npc.hp))

	# добивание до нокдауна
	var guard := 0
	while not npc.ko_active and guard < 8:
		guard += 1
		if not p.attack_active:
			_fix_npc(npc, Vector3(0, 0.05, -1.5))
			await _press_attack()
		await _wait(0.34)
		await _wait_attack_end(p)
		await _wait(0.08)
	_check("npc knocked out", npc.ko_active and is_zero_approx(npc.hp) and npc.rig.ko_active and npc.rig.state == "ko", "hp=" + str(npc.hp) + " state=" + npc.rig.state + " attacks=" + str(guard))
	_check("ko timer running", npc._ko_timer > 8.0, "timer=" + str(snappedf(npc._ko_timer, 0.01)))
	var hits_before := p.hits_landed
	var ko_hit: bool = npc.take_hit(25.0, Vector3(0, 0, -1), "punch_hook")
	_check("ko npc ignores hits", not ko_hit and is_zero_approx(npc.hp))

	# удар по лежачему не засчитывается
	_fix_npc(npc, Vector3(0, 0.05, -1.5))
	npc.state = "ko"
	await _press_attack()
	await _wait(0.3)
	await _wait_attack_end(p)
	_check("no hit on downed npc", p.hits_landed == hits_before, "hits=" + str(p.hits_landed) + " before=" + str(hits_before))

	# подъём после таймера
	npc._ko_timer = 0.25
	await _wait(0.5)
	_check("npc revived", not npc.ko_active and is_equal_approx(npc.hp, npc.max_hp) and not npc.rig.ko_active and npc.rig.state == "idle", "hp=" + str(npc.hp) + " state=" + npc.rig.state)

	# промах: NPC за спиной
	_fix_npc(npc, Vector3(0, 0.05, 5.0))
	await _wait(0.1)
	var misses_before := p.hits_landed
	p.combo_index = 0
	p._combo_reset = 0.0
	await _press_attack()
	await _wait(0.3)
	await _wait_attack_end(p)
	_check("punch misses behind", p.hits_landed == misses_before, "hits=" + str(p.hits_landed))

	# прыжок сбрасывает удар
	_fix_npc(npc, Vector3(0, 0.05, -1.5))
	await _press_attack()
	_check("attack before jump", p.attack_active)
	Input.action_press("jump")
	await physics_frame
	Input.action_release("jump")
	await _wait(0.1)
	_check("jump cancels attack", not p.attack_active and not p.rig.attack_active, "rig_state=" + p.rig.state)

	for i in 20:
		await process_frame
	print("COMBAT TEST done fails=", fails)
	quit(1 if fails > 0 else 0)
