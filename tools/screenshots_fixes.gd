extends SceneTree
## Окно: проверка правок — деревья в парке, ночное освещение по Отрадной, обрезка воды Урупа по рамке мира.
## Снимки: 45-park-trees.png, 46-night-city.png, 47-night-street.png, 48-river-bounds.png
## Запуск: --path ... --script res://tools/screenshots_fixes.gd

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
	print("FIXSHOT ", file_name, " ", img.get_width(), "x", img.get_height())


func _place(file_name: String, pos: Vector3, target: Vector3, fov: float = 60.0, settle: float = 1.0) -> void:
	_main.world.update_streaming(pos, false)
	_cam.fov = fov
	_cam.look_at_from_position(pos, target, Vector3.UP)
	_cam.current = true
	await create_timer(settle).timeout
	await _shot(file_name)


func _count_trees(node: Node) -> int:
	var c := 0
	if node is MultiMeshInstance3D:
		var mn: String = node.name
		if mn.begins_with("Trees_"):
			var mm: MultiMesh = (node as MultiMeshInstance3D).multimesh
			if mm != null:
				c += mm.instance_count
	for ch in node.get_children():
		c += _count_trees(ch)
	return c


func _run() -> void:
	print("FIXSHOT start")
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
		print("FIXSHOT failed: game not started")
		quit()
		return
	await create_timer(1.4).timeout
	if main.env.raining:
		main.env.toggle_rain()
	main.env.set_time(12.5)
	main.hud.visible = false
	_cam = Camera3D.new()
	_cam.name = "FixCamera"
	_cam.near = 0.08
	_cam.far = 2200.0
	root.add_child(_cam)

	var ws: Node = main.find_child("WaterSurface", true, false)
	var ws_mesh: ArrayMesh = (ws.get("mesh") as ArrayMesh) if ws else null
	print("FIXSHOT waterNode=", ws != null, " aabb=", (ws_mesh.get_aabb() if ws_mesh != null else AABB()))
	print("FIXSHOT lamps=", main.world.lamps.size(), " street_light_count=", main.world.landmarks.get("street_light_count", -1))
	print("FIXSHOT trees=", _count_trees(main.world))

	# 1. Парк с деревьями (вид с высоты над парком)
	await _place("45-park-trees", Vector3(18.0, 16.0, 268.0), Vector3(62.0, 2.0, 225.0), 62.0, 1.2)

	# 2. Ночная Отрадная с высоты (общий вид огней)
	main.env.set_time(22.0)
	await create_timer(1.2).timeout
	await _place("46-night-city", Vector3(-40.0, 120.0, 640.0), Vector3(-40.0, 0.0, 240.0), 62.0, 1.2)

	# 3. Ночная улица (фонари вдоль дороги)
	await _place("47-night-street", Vector3(-60.0, 3.2, 390.0), Vector3(-170.0, 2.0, 330.0), 64.0, 1.2)

	# 4. Вода у границы мира (должна обрезаться по рамке)
	await _place("48-river-bounds", Vector3(800.0, 70.0, 1010.0), Vector3(830.0, 0.0, 900.0), 66.0, 1.2)

	quit()