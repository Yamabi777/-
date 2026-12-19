extends SceneTree

func _init() -> void:
	call_deferred("_run")


func _shot(file_name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var dir := ProjectSettings.globalize_path("res://docs/screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	var full := dir.path_join(file_name + ".png")
	img.save_png(full)
	print("SHOT ", file_name, " ", img.get_width(), "x", img.get_height())


func _yaw_to(from_pos: Vector3, to_pos: Vector3) -> float:
	var dx := to_pos.x - from_pos.x
	var dz := to_pos.z - from_pos.z
	return rad_to_deg(atan2(-dx, -dz))


func _interior_view(main, id: int, depth_in: float) -> Array:
	var root_node: Node3D = main.world.enterable_nodes.get(id)
	var bd: Dictionary = main.world.building_by_id[int(id)]
	var front := String(bd["front"])
	var out_l := Vector3(0, 0, 1)
	match front:
		"nz": out_l = Vector3(0, 0, -1)
		"pz": out_l = Vector3(0, 0, 1)
		"nx": out_l = Vector3(-1, 0, 0)
		_: out_l = Vector3(1, 0, 0)
	var wall_dist := float(bd["d"]) * 0.5 if front in ["nz", "pz"] else float(bd["w"]) * 0.5
	var local := out_l * (wall_dist - 0.30 - depth_in) + Vector3(0.0, 0.12, 0.0)
	var pos: Vector3 = root_node.global_transform * local
	var dir: Vector3 = root_node.global_transform.basis * (-out_l)
	return [pos, rad_to_deg(atan2(-dir.x, -dir.z))]


func _teleport(main, pos: Vector3, yaw_deg: float, pitch_rad: float = -0.20) -> void:
	var p = main.player
	p.global_position = pos
	p.velocity = Vector3.ZERO
	p.yaw = deg_to_rad(yaw_deg)
	p.pitch = pitch_rad
	p.piv.rotation.y = p.yaw
	p.piv.rotation.x = p.pitch
	p.rig.rotation.y = p.yaw
	main.world.update_streaming(pos, false)


func _run() -> void:
	print("SHOTS start")
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	await create_timer(1.1).timeout
	await _shot("01-select")

	var t0 := Time.get_ticks_msec()
	main._on_start_requested("igor")
	while not main.game_started and Time.get_ticks_msec() - t0 < 160000:
		await process_frame
	if not main.game_started:
		print("SHOTS failed: game not started")
		quit()
		return
	await create_timer(1.4).timeout
	await _shot("02-start")

	main.env.set_time(11.2)
	var sq_pos := Vector3(-160.0, 0.15, 318.0)
	var sq_target := Vector3(-169.54, 0.5, 299.32)
	_teleport(main, sq_pos, _yaw_to(sq_pos, sq_target), -0.16)
	await create_timer(1.0).timeout
	await _shot("03-square")

	var ch: Dictionary = main.world.landmarks.get("church", {"x": 0.0, "z": 970.0})
	_teleport(main, Vector3(float(ch["x"]), 0.15, float(ch["z"]) + 54.0), 0.0)
	await create_timer(1.2).timeout
	await _shot("04-church")

	var mk: Dictionary = main.world.landmarks.get("market", {"x": -865.0, "z": 477.0})
	_teleport(main, Vector3(float(mk["x"]) + 6.0, 0.15, float(mk["z"]) + 46.0), 0.0)
	await create_timer(1.1).timeout
	await _shot("05-market")

	# интерьер магазина
	main.env.set_time(12.0)
	if main.world.enterable_nodes.has(854251642):
		var iv: Array = _interior_view(main, 854251642, 3.6)
		_teleport(main, iv[0], float(iv[1]), -0.10)
		await create_timer(0.9).timeout
		await _shot("06-store-interior")

	# интерьер жилого дома
	if main.world.enterable_nodes.has(736433652):
		var hv: Array = _interior_view(main, 736433652, 3.5)
		_teleport(main, hv[0], float(hv[1]), -0.10)
		await create_timer(0.9).timeout
		await _shot("07-house-interior")

	# автомобиль
	_teleport(main, Vector3(-72.0, 0.15, 355.0), 0.0)
	await create_timer(0.4).timeout
	if main.accessible_vehicles.size() > 0:
		var v = main.accessible_vehicles[0]
		main.player.global_position = v.global_position + Vector3(1.5, 0.2, 0.0)
		await physics_frame
		main.player.enter_vehicle(v)
		for i in 8:
			await physics_frame
		Input.action_press("move_forward")
		for i in 70:
			await physics_frame
		Input.action_release("move_forward")
		await process_frame
		await _shot("08-car")
		Input.action_press("move_back")
		for i in 80:
			await physics_frame
		Input.action_release("move_back")
		for i in 10:
			await physics_frame
		v.exit_vehicle()
		for i in 6:
			await physics_frame

	# вечер
	main.env.set_time(17.95)
	_teleport(main, Vector3(-74.0, 0.15, 136.0), 8.0)
	await create_timer(1.0).timeout
	await _shot("09-evening")

	# ночной дождь
	main.env.set_time(22.6)
	main.env.toggle_rain()
	await create_timer(1.0).timeout
	await _shot("10-night-rain")
	main.env.toggle_rain()

	# карта
	main.env.set_time(15.6)
	main.hud.toggle_big_map()
	await process_frame
	await process_frame
	await _shot("11-map")
	main.hud.toggle_big_map()

	# эмоция крупным планом: камера разворачивается к лицу героя
	_teleport(main, Vector3(-72.0, 0.15, 350.0), 0.0)
	await create_timer(0.8).timeout
	main.player.yaw = PI
	main.player.piv.rotation.y = PI
	await create_timer(0.45).timeout
	main.player.play_emotion("joy")
	await create_timer(0.65).timeout
	await _shot("12-emotion")

	# толпа у центральной площади и оживлённые дома
	main.env.set_time(12.4)
	_teleport(main, Vector3(-150.0, 0.15, 330.0), 28.0, -0.07)
	await create_timer(1.2).timeout
	await _shot("13-crowd-square")
	_teleport(main, Vector3(-74.0, 0.15, 352.0), 186.0, -0.05)
	await create_timer(1.2).timeout
	await _shot("14-homes-street")
	_teleport(main, Vector3(-95.0, 0.15, 342.0), 240.0, -0.08)
	await create_timer(1.2).timeout
	await _shot("15-homes-yard")

	print("SHOTS done ms=", Time.get_ticks_msec() - t0)
	quit()
