extends SceneTree
## Окно: парк Японской софоры по фото 1–18 — план сверху и все новые объекты (кадры 60–72).
## Запуск: --path ... --script res://tools/screenshots_park_real.gd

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
	print("PARKS ", file_name, " ", img.get_width(), "x", img.get_height())


func _view(file_name: String, pos: Vector3, target: Vector3, fov: float = 55.0) -> void:
	_cam.fov = fov
	_cam.look_at_from_position(pos, target, Vector3.UP)
	_cam.current = true
	await create_timer(0.5).timeout
	await _shot(file_name)


func _run() -> void:
	print("PARKS start")
	var main = load("res://scenes/main.tscn").instantiate()
	_main = main
	root.add_child(main)
	await process_frame
	await process_frame
	await create_timer(0.8).timeout
	main._on_start_requested("igor")
	var t0 := Time.get_ticks_msec()
	while not main.game_started and Time.get_ticks_msec() - t0 < 170000:
		await process_frame
	if not main.game_started:
		print("PARKS failed: game not started")
		quit()
		return
	await create_timer(1.2).timeout
	if main.env.raining:
		main.env.toggle_rain()
	main.env.set_time(12.4)
	main.hud.visible = false
	main.set_process(false)
	main.world.update_streaming(main.player.global_position, true)
	_cam = Camera3D.new()
	_cam.name = "ParkRealCamera"
	_cam.near = 0.08
	_cam.far = 2400.0
	root.add_child(_cam)
	await _view("60-park-plan", Vector3(12.0, 235.0, 272.0), Vector3(11.0, 0.0, 266.0), 55.0)
	await _view("61-cinema-red-roof", Vector3(-58.0, 17.0, 300.0), Vector3(1.0, 4.0, 265.8), 52.0)
	await _view("62-tank-monument", Vector3(147.0, 4.2, 284.0), Vector3(166.0, 2.3, 295.5), 52.0)
	await _view("63-eternal-flame", Vector3(146.0, 6.0, 283.0), Vector3(148.0, 3.2, 260.0), 55.0)
	await _view("64-rings", Vector3(128.0, 4.0, 277.0), Vector3(142.0, 2.0, 286.0), 58.0)
	await _view("65-cafe-sofora", Vector3(-121.0, 5.0, 357.0), Vector3(-105.5, 3.0, 354.3), 55.0)
	await _view("66-stage-park", Vector3(40.0, 6.5, 242.0), Vector3(62.7, 2.4, 224.8), 55.0)
	await _view("67-sports", Vector3(34.0, 6.5, 299.0), Vector3(56.9, 1.4, 310.7), 55.0)
	await _view("68-rotunda", Vector3(-18.0, 4.5, 294.0), Vector3(-40.7, 2.4, 305.9), 55.0)
	await _view("69-canopy", Vector3(-8.0, 4.0, 262.0), Vector3(-29.9, 1.6, 269.2), 55.0)
	await _view("70-kids-train", Vector3(-40.0, 4.5, 280.0), Vector3(-20.9, 1.0, 294.8), 55.0)
	await _view("71-yellow-green-yards", Vector3(98.0, 11.0, 289.0), Vector3(124.0, 0.6, 302.0), 55.0)
	var a0 := WorldParkZone.puv(14.0, 105.0)
	var a1 := WorldParkZone.puv(120.0, 107.0)
	await _view("72-park-alley", Vector3(a0.x, 2.3, a0.y), Vector3(a1.x, 2.0, a1.y), 58.0)
	print("PARKS done")
	quit()
