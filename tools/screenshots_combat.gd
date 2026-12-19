extends SceneTree
## Скриншоты боевой системы: комбо кулаками (джеб, кросс, хук) и нокдаун прохожего.
## Запуск: --path ... --script res://tools/screenshots_combat.gd

var _main = null
var _cam: Camera3D


func _init() -> void:
	call_deferred("_run")


func _shot(file_name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var dir := ProjectSettings.globalize_path("res://docs/screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	img.save_png(dir.path_join(file_name + ".png"))
	print("COMBATSHOT ", file_name, " ", img.get_width(), "x", img.get_height())


func _wait_elapsed(p: Player, frac: float) -> void:
	var t0 := Time.get_ticks_msec()
	while p.attack_active and (p.attack_total - p.attack_timer) < p.attack_total * frac and Time.get_ticks_msec() - t0 < 3000:
		await physics_frame


func _wait_end(p: Player) -> void:
	var t0 := Time.get_ticks_msec()
	while p.attack_active and Time.get_ticks_msec() - t0 < 3000:
		await physics_frame


func _reset_npc(npc: NpcWalker, pos: Vector3) -> void:
	npc.global_position = pos
	npc.velocity = Vector3.ZERO
	npc._knock_vel = Vector3.ZERO
	npc._flinch_timer = 0.0
	npc.state = "idle"
	npc.idle_timer = 999.0
	npc.rig.rotation.y = PI


func _run() -> void:
	print("COMBATSHOT start")
	var main = load("res://scenes/main.tscn").instantiate()
	_main = main
	root.add_child(main)
	await process_frame
	await process_frame
	await create_timer(0.8).timeout
	main._on_start_requested("igor")
	var t0 := Time.get_ticks_msec()
	while not main.game_started and Time.get_ticks_msec() - t0 < 160000:
		await process_frame
	if not main.game_started:
		print("COMBATSHOT failed: game not started")
		quit()
		return
	await create_timer(1.3).timeout
	if main.env.raining:
		main.env.toggle_rain()
	main.env.set_time(11.8)
	main.env.speed_idx = 3
	main.hud.visible = false
	var p: Player = main.player
	var base := Vector3(-72.0, 0.05, 355.0)
	p.global_position = base
	p.velocity = Vector3.ZERO
	p.yaw = 0.0
	p.piv.rotation.y = 0.0
	p.rig.rotation.y = 0.0
	var npc: NpcWalker = null
	for n in main.npcs:
		if n is NpcWalker and (n as NpcWalker).rig != null and (n as NpcWalker).rig.data != null and (n as NpcWalker).rig.data.character_id == "dima":
			npc = n
			break
	if npc == null and main.npcs.size() > 0:
		npc = main.npcs[0]
	_reset_npc(npc, base + Vector3(0.0, 0.0, -1.45))
	_cam = Camera3D.new()
	_cam.name = "CombatCamera"
	_cam.near = 0.08
	_cam.far = 1800.0
	_cam.fov = 42.0
	root.add_child(_cam)
	_cam.look_at_from_position(base + Vector3(2.35, 1.25, 1.55), base + Vector3(0.0, 1.05, -0.72), Vector3.UP)
	_cam.current = true
	await create_timer(0.6).timeout
	await _shot("33-fight-ready")

	# джеб
	p.start_attack()
	await _wait_elapsed(p, 0.40)
	await _shot("34-punch-jab")
	await _wait_end(p)

	# кросс
	_reset_npc(npc, base + Vector3(0.0, 0.0, -1.45))
	p.start_attack()
	await _wait_elapsed(p, 0.40)
	await _shot("35-punch-cross")
	await _wait_end(p)

	# хук
	_reset_npc(npc, base + Vector3(0.0, 0.0, -1.45))
	p.start_attack()
	await _wait_elapsed(p, 0.38)
	await _shot("36-punch-hook")
	await _wait_end(p)
	print("COMBATSHOT after combo hits=", p.hits_landed, " npc_hp=", npc.hp, " npc_state=", npc.rig.state)

	# нокдаун
	await create_timer(0.9).timeout
	npc.hp = 10.0
	_reset_npc(npc, base + Vector3(0.0, 0.0, -1.45))
	p._combo_reset = 0.0
	p.start_attack()
	await _wait_end(p)
	await create_timer(0.95).timeout
	print("COMBATSHOT ko=", npc.ko_active, " state=", npc.rig.state, " rig_ko=", npc.rig.ko_active, " hits=", p.hits_landed)
	await _shot("37-punch-ko")
	await create_timer(0.3).timeout
	quit()
