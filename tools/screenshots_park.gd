extends SceneTree
## Скриншоты парковой зоны (кольца, площадки, ёлка, эстрада, Вечный огонь) и проверка посадки в кольцо.
## Запуск: --path ... --script res://tools/screenshots_park.gd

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
	print("PARKSHOT ", file_name, " ", img.get_width(), "x", img.get_height())


func _place(file_name: String, pos: Vector3, target: Vector3, fov: float = 60.0, settle: float = 1.0) -> void:
	_main.world.update_streaming(pos, false)
	_cam.fov = fov
	_cam.look_at_from_position(pos, target, Vector3.UP)
	_cam.current = true
	await create_timer(settle).timeout
	await _shot(file_name)


func _yaw_to(from_pos: Vector3, to_pos: Vector3) -> float:
	var dx := to_pos.x - from_pos.x
	var dz := to_pos.z - from_pos.z
	return rad_to_deg(atan2(-dx, -dz))


func _run() -> void:
	print("PARK start")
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
		print("PARK failed: game not started")
		quit()
		return
	await create_timer(1.4).timeout
	if main.env.raining:
		main.env.toggle_rain()
	main.env.set_time(11.8)
	main.env.speed_idx = 3
	main.hud.visible = false
	_cam = Camera3D.new()
	_cam.name = "ParkCamera"
	_cam.near = 0.08
	_cam.far = 1800.0
	root.add_child(_cam)

	await _place("23-rings", Vector3(103.5, 3.0, 302.5), Vector3(111.2, 2.2, 291.6), 64.0, 1.2)
	await _place("24-yellow-yard", Vector3(106.8, 3.3, 316.6), Vector3(116.0, 1.35, 303.6), 62.0, 1.1)
	await _place("25-green-yard", Vector3(145.0, 3.5, 317.2), Vector3(132.3, 1.45, 303.6), 62.0, 1.1)
	await _place("26-new-year-tree", Vector3(8.4, 3.6, 236.2), Vector3(19.0, 4.5, 231.0), 66.0, 1.2)
	await _place("27-pavilion", Vector3(-135.2, 4.1, 314.6), Vector3(-150.5, 2.9, 327.5), 62.0, 1.2)
	var wm: Dictionary = main.world.landmarks.get("war_memorial", {"x": 176.7, "z": 295.4})
	var wx := float(wm["x"])
	var wz := float(wm["z"])
	await _place("28-war-memorial", Vector3(wx - 8.2, 4.4, wz - 15.2), Vector3(wx + 0.2, 3.6, wz + 0.6), 62.0, 1.2)
	await _place("29-green-yard-2", Vector3(122.0, 2.6, 295.5), Vector3(132.8, 1.5, 304.8), 64.0, 1.1)

	# ---------- проверка посадки в кольцо-качели ----------
	_cam.current = false
	main.hud.visible = true
	var rings: Array = main.get_tree().get_nodes_in_group("ring_seats")
	print("RINGS count=", rings.size())
	if rings.is_empty():
		print("RING TEST failed: no rings")
		quit()
		return
	var ring = rings[0]
	var rp: Vector3 = ring.global_position
	var p = main.player
	var stand_pos := Vector3(rp.x + 0.95, 0.08, rp.z + 0.25)
	p.global_position = stand_pos
	p.velocity = Vector3.ZERO
	p.yaw = deg_to_rad(_yaw_to(stand_pos, Vector3(rp.x, 1.0, rp.z)))
	p.pitch = -0.12
	p.piv.rotation.y = p.yaw
	p.piv.rotation.x = p.pitch
	p.rig.rotation.y = p.yaw
	p.camera.current = true
	main.world.update_streaming(stand_pos, false)
	await create_timer(0.7).timeout
	print("RING prompt_before=", p.prompt_text.replace("\n", " | "))
	Input.action_press("interact")
	await physics_frame
	await physics_frame
	Input.action_release("interact")
	await create_timer(0.6).timeout
	var seated_ok: bool = p.seated_on != null
	print("RING seated=", seated_ok, " pos=", p.global_position, " ring=", rp, " prompt=", p.prompt_text)
	# ракурс: чуть повернуть камеру вбок
	p.yaw += 0.62
	p.piv.rotation.y = p.yaw
	await create_timer(0.35).timeout
	await _shot("30-rings-seated")
	# встаём
	Input.action_press("interact")
	await physics_frame
	await physics_frame
	Input.action_release("interact")
	await create_timer(0.4).timeout
	print("RING stood_up=", p.seated_on == null, " pos=", p.global_position, " floor=", p.is_on_floor())

	print("PARK done ms=", Time.get_ticks_msec() - t0)
	quit()
