extends SceneTree

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("GAME TEST start")
	var t0 := Time.get_ticks_msec()
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	print("SELECT visible=", main.select_ui != null, " buttons=", main.select_ui.hero_buttons.size() if main.select_ui != null else 0)
	main._on_start_requested("igor")
	while not main.game_started and Time.get_ticks_msec() - t0 < 150000:
		await process_frame
	print("STARTED=", main.game_started, " ms=", Time.get_ticks_msec() - t0, " player=", main.player != null, " npcs=", main.npcs.size(), " crowd=", main.crowd.total_count if main.crowd != null else -1, " vehicles=", main.vehicles.size(), " animals=", main.animals.size(), " nav_spots=", main.nav_spots.size(), " nav_polys=", main.nav_region.navigation_mesh.get_polygon_count() if main.nav_region != null else -1)
	if not main.game_started:
		quit()
		return
	var p = main.player
	print("PLAYER pos=", p.global_position, " floor=", p.is_on_floor(), " rig=", p.rig.is_ready_rig, " cam=", p.camera.current)
	# несколько кадров
	for i in 30:
		await physics_frame
	print("PLAYER after30 pos=", p.global_position, " floor=", p.is_on_floor(), " state=", p.rig.state)
	# NPC стартуют?
	var n0 = main.npcs[0] if main.npcs.size() > 0 else null
	if n0 != null:
		var start_pos: Vector3 = n0.global_position
		for i in 240:
			await physics_frame
		print("NPC0 ", n0.rig.data.character_id, " state=", n0.state, " moved=", snappedf(start_pos.distance_to(n0.global_position), 0.01), " pos=", n0.global_position, " target=", n0.agent.target_position, " reachable=", n0.agent.is_target_reachable(), " finished=", n0.agent.is_navigation_finished(), " anim=", n0.rig.state)
	else:
		for i in 120:
			await physics_frame
	# вход в машину и поездка
	if main.accessible_vehicles.size() > 0:
		var v = main.accessible_vehicles[0]
		var vstart: Vector3 = v.global_position
		var before = v.global_position
		p.global_position = v.global_position + Vector3(1.5, 0.2, 0.0)
		p.enter_vehicle(v)
		for i in 10:
			await physics_frame
		print("VEHICLE entered driver=", v.driver != null, " cam=", v.cam.current if v.cam != null else false, " active=", main.active_vehicle != null, " frozen=", v.freeze)
		Input.action_press("move_forward")
		for i in 240:
			await physics_frame
		Input.action_release("move_forward")
		await physics_frame
		var spd = v.get_speed_kmh()
		print("VEHICLE drive speed_kmh=", snappedf(spd, 0.1), " moved=", snappedf(before.distance_to(v.global_position), 0.1), " pos=", v.global_position, " engine=", v.engine_force, " brake=", v.brake)
		Input.action_press("move_back")
		for i in 120:
			await physics_frame
		Input.action_release("move_back")
		print("VEHICLE brake speed_kmh=", snappedf(v.get_speed_kmh(), 0.1))
		Input.action_press("lights")
		await physics_frame
		Input.action_release("lights")
		print("VEHICLE lights=", v.lights_on)
		v.exit_vehicle()
		for i in 5:
			await physics_frame
		print("VEHICLE exited driver=", v.driver == null, " player_active=", p.active, " player_cam=", p.camera.current, " player_pos=", p.global_position)
	# двери
	var doors = get_nodes_in_group("doors")
	print("DOORS count=", doors.size())
	if doors.size() > 0:
		var d = doors[0]
		d.toggle()
		await physics_frame
		print("DOOR toggled open=", d.is_open, " title=", d.title)
	# эмоции
	var ok_em: bool = p.play_emotion("joy")
	await process_frame
	print("EMOTE joy started=", ok_em, " active=", p.rig.emotion_active, " state=", p.rig.state, " bubble=", p.rig.bubble.visible)
	# время и дождь
	main.env.set_time(19.4)
	main.env.toggle_rain()
	await process_frame
	print("ENV time=", main.env.get_clock_text(), " elev=", snappedf(main.env._elev, 0.01), " lampf=", snappedf(main.env._lamp_factor, 0.01), " rain=", main.env.raining, " lamp0=", snappedf(float(main.world.lamps[0]["light"].light_energy), 0.01) if main.world.lamps.size() > 0 else -1)
	# HUD
	main.hud.toggle_big_map()
	await process_frame
	main.hud.toggle_big_map()
	main.hud.open_radial()
	await process_frame
	print("HUD radial=", main.hud.radial.is_open, " modal=", main.hud.is_modal_open(), " touch_joystick_visible=", main.hud.joystick.visible)
	main.hud.radial._choose(0)
	await process_frame
	print("HUD radial closed=", not main.hud.radial.is_open)
	# животные
	if main.animals.size() > 0:
		print("ANIMAL0 kind=", main.animals[0].kind, " pos=", main.animals[0].global_position, " state=", main.animals[0].state)
	# ещё кадров на ошибки
	for i in 60:
		await process_frame
	print("GAME TEST done ms=", Time.get_ticks_msec() - t0)
	quit()
