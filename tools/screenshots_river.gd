extends SceneTree
## Окно: визуальная проверка воды в реке Уруп (свободная камера, HUD скрыт).
## Снимки: 42-river-bank.png (берег, вода в кадре), 43-river-mid.png (средняя часть русла сверху).
## Запуск: --path ... --script res://tools/screenshots_river.gd (нужно окно, Forward+)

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
	print("RIVSHOT ", file_name, " ", img.get_width(), "x", img.get_height())


func _place(file_name: String, pos: Vector3, target: Vector3, fov: float = 60.0, settle: float = 1.1) -> void:
	_main.world.update_streaming(pos, false)
	_cam.fov = fov
	_cam.look_at_from_position(pos, target, Vector3.UP)
	_cam.current = true
	await create_timer(settle).timeout
	await _shot(file_name)


func _run() -> void:
	print("RIVSHOT start")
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
		print("RIVSHOT failed: game not started")
		quit()
		return
	await create_timer(1.4).timeout
	if main.env.raining:
		main.env.toggle_rain()
	main.env.set_time(12.5)
	main.hud.visible = false
	_cam = Camera3D.new()
	_cam.name = "RiverCamera"
	_cam.near = 0.08
	_cam.far = 1800.0
	root.add_child(_cam)

	var ws: Node = main.find_child("WaterSurface", true, false)
	var ws_mesh: ArrayMesh = (ws.get("mesh") as ArrayMesh) if ws else null
	print("RIVSHOT waterNode=", ws != null,
		" visible=", (ws.visible if ws != null else false),
		" pos=", (ws.global_position if ws != null else Vector3.ZERO),
		" aabb=", (ws_mesh.get_aabb() if ws_mesh != null else AABB()))
	var banks: Node = main.find_child("RiverBanks", true, false)
	print("RIVSHOT banksNode=", banks != null, " visible=", (banks.visible if banks != null else false))

	# берег: вода на переднем плане (полигон Урупа на z=300 начинается x~740)
	await _place("42-river-bank", Vector3(690.0, 2.6, 300.0), Vector3(790.0, 0.2, 300.0), 62.0, 1.2)

	# средняя часть русла: камера над водой смотрит вдоль реки (на юг)
	await _place("43-river-mid", Vector3(790.0, 4.5, 450.0), Vector3(790.0, 0.3, 340.0), 62.0, 1.2)

	# строго сверху: если под камерой трава — земля не вырезана, если вода — ок
	await _place("44-river-top", Vector3(800.0, 5.2, 300.0), Vector3(800.0, 0.4, 300.0), 72.0, 1.0)

	quit()