extends SceneTree
## Кадры ориентиров со свободной камеры (HUD скрыт): беседка-ротонда, памятник казакам,
## фонтан, стела, воинский мемориал, сцена, храм. Запуск: --path ... --script res://tools/screenshots_places.gd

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
	print("PLACE ", file_name, " ", img.get_width(), "x", img.get_height())


func _place(file_name: String, pos: Vector3, target: Vector3, fov: float = 55.0, settle: float = 1.0) -> void:
	_main.world.update_streaming(pos, false)
	_cam.fov = fov
	_cam.look_at_from_position(pos, target, Vector3.UP)
	_cam.current = true
	await create_timer(settle).timeout
	await _shot(file_name)


func _run() -> void:
	print("PLACES start")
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
		print("PLACES failed: game not started")
		quit()
		return
	await create_timer(1.4).timeout
	if main.env.raining:
		main.env.toggle_rain()
	main.env.set_time(11.6)
	main.env.speed_idx = 3
	main.hud.visible = false
	_cam = Camera3D.new()
	_cam.name = "PlacesCamera"
	_cam.near = 0.08
	_cam.far = 1800.0
	root.add_child(_cam)
	print("player=", main.player.global_position, " square=", main.world.landmarks.get("square", {}))

	# 1. Беседка-ротонда на центральной площади (−188, 314.5), вход с севера; юго-восточнее стоит дом
	await _place("16-bandstand", Vector3(-178.5, 3.4, 300.8), Vector3(-188.0, 2.6, 314.5), 56.0, 1.2)

	# 2. Памятник казакам-основателям станицы (−222, 307) — вид с юго-запада (с востока мешает дом)
	await _place("17-monument", Vector3(-229.5, 3.6, 322.5), Vector3(-222.0, 4.0, 307.0), 58.0, 1.1)

	# 3. Фонтан на площади
	var ft: Dictionary = main.world.landmarks.get("fountain", {"x": -169.54, "z": 299.32})
	var fx := float(ft["x"])
	var fz := float(ft["z"])
	await _place("18-fountain", Vector3(fx + 10.0, 2.7, fz + 9.2), Vector3(fx, 1.8, fz), 55.0, 1.1)

	# 4. Стела «100-летие станицы» (−154.46, 203.43), золотая табличка смотрит на восток
	var st: Dictionary = main.world.landmarks.get("stele", {"x": -154.46, "z": 203.43})
	var sx := float(st["x"])
	var sz := float(st["z"])
	await _place("19-stele", Vector3(sx + 13.5, 2.8, sz + 2.4), Vector3(sx + 0.5, 2.5, sz), 55.0, 1.1)

	# 5. Воинский мемориал в парке (стела с золотой звездой и вечный огонь)
	var wm: Dictionary = main.world.landmarks.get("war_memorial", {"x": 176.7, "z": 295.4})
	var wx := float(wm["x"])
	var wz := float(wm["z"])
	await _place("20-war-memorial", Vector3(wx - 5.2, 2.8, wz - 7.6), Vector3(wx, 3.2, wz + 0.2), 64.0, 1.2)

	# 6. Сцена-пандус у РДК на площади
	await _place("21-stage", Vector3(-149.0, 3.2, 342.0), Vector3(-150.0, 1.6, 326.0), 58.0, 1.0)

	# 7. Храм с куполами
	var ch: Dictionary = main.world.landmarks.get("church", {"x": 0.0, "z": 970.0})
	await _place("22-church", Vector3(float(ch["x"]) + 8.0, 6.0, float(ch["z"]) + 62.0), Vector3(float(ch["x"]), 11.0, float(ch["z"]) + 8.0), 62.0, 1.3)

	print("PLACES done ms=", Time.get_ticks_msec() - t0)
	quit()
